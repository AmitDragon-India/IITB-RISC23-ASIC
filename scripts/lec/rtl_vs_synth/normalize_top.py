import json
import sys
from pathlib import Path

source = Path(sys.argv[1])
output = Path(sys.argv[2])

data = json.loads(source.read_text())
modules = data["modules"]
top = modules["risc23_soc"]

references = [
    (name, cell["type"])
    for name, cell in top["cells"].items()
    if cell["type"] in modules
    or not cell["type"].startswith("$")
]

assert not references, (
    f"Unexpected module references: {references[:10]}"
)

print("Input:", source.name)
print("Top-level cells:", len(top["cells"]))
print("Verification ports:", len(top["ports"]))

print(
    "Unreachable modules removed:",
    sorted(set(modules) - {"risc23_soc"})
)

data["modules"] = {"risc23_soc": top}

output.write_text(json.dumps(data, indent=2))

print("Output:", output)
print("NORMALIZATION PASSED")
