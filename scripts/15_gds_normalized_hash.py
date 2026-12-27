#!/usr/bin/env python3

import hashlib
import struct
import sys
from pathlib import Path


def normalized_hash(filename):
    data = Path(filename).read_bytes()
    digest = hashlib.sha256()

    pos = 0
    records = 0
    timestamps = 0

    while pos < len(data):
        if len(data) - pos < 4:
            raise ValueError("Incomplete GDS record header")

        length, rtype, dtype = struct.unpack_from(
            ">HBB", data, pos
        )

        if length < 4 or length % 2 or pos + length > len(data):
            raise ValueError(f"Invalid GDS record at {pos}")

        record = data[pos:pos + length]

        # BGNLIB and BGNSTR timestamp records.
        if rtype in (0x01, 0x05):
            if length != 28 or dtype != 0x02:
                raise ValueError("Unexpected timestamp record")

            record = record[:4] + bytes(24)
            timestamps += 1

        digest.update(record)
        records += 1
        pos += length

    result = digest.hexdigest()

    print("File:", filename)
    print("Records:", records)
    print("Timestamp records:", timestamps)
    print("Normalized SHA256:", result)

    return result


if len(sys.argv) not in (2, 3):
    sys.exit("Usage: 15_gds_normalized_hash.py GDS [REFERENCE_GDS]")

a = normalized_hash(sys.argv[1])

if len(sys.argv) == 3:
    b = normalized_hash(sys.argv[2])

    if a != b:
        sys.exit("FAIL: Normalized GDSII files differ")

    print("PASS: Normalized GDSII files are identical")
