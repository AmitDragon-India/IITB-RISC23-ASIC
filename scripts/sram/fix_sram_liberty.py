import re
import sys
from pathlib import Path

source = Path(sys.argv[1])
target = Path(sys.argv[2])

assert source.resolve() != target.resolve()

code = source.read_text()

# Correct bus ordering
bus_types = {
    "data": 31,
    "addr": 7,
    "wmask": 3
}

for name, msb in bus_types.items():

    pattern = rf"type\s*\(\s*{name}\s*\)\s*\{{[^{{}}]*\}}"

    match = re.search(pattern, code)
    assert match is not None, name

    block = match.group()

    assert re.search(r"bit_from\s*:\s*0\s*;", block)
    assert re.search(rf"bit_to\s*:\s*{msb}\s*;", block)

    corrected = re.sub(
        r"bit_from\s*:\s*0\s*;",
        f"bit_from : {msb};",
        block
    )

    corrected = re.sub(
        rf"bit_to\s*:\s*{msb}\s*;",
        "bit_to : 0;",
        corrected
    )

    code = code[:match.start()] + corrected + code[match.end():]

    print(f"Corrected {name}: [{msb}:0]")


# Remove nonexistent Port 1 write-mask bus
match = re.search(
    r"(?m)^[ \t]*bus\s*\(\s*wmask1\s*\)\s*\{",
    code
)

assert match is not None

start = match.start()
brace_start = code.index("{", start)

depth = 0

for i in range(brace_start, len(code)):

    if code[i] == "{":
        depth += 1

    elif code[i] == "}":
        depth -= 1

        if depth == 0:
            end = i + 1
            break
else:
    raise RuntimeError("Unbalanced wmask1 block")

code = code[:start] + code[end:]

assert not re.search(r"\bwmask1\b", code)

print("Removed nonexistent wmask1 bus")

target.parent.mkdir(parents=True, exist_ok=True)
target.write_text(code)

print("Created:", target)
