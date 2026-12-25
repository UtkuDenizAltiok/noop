"""Audit the retired display-only stage reconstruction on BIDSleep 1.0.1 expert labels.

Run with Python 3.12 and a local copy of SHA256SUMS.txt and the 253 */*/labels.mat files.
No wrist signal or NOOP database is read. Cite the source and ODC-By licence with results.
https://physionet.org/content/bidsleep-dataset/1.0.1/
"""
from collections import Counter, defaultdict
from hashlib import sha256
from pathlib import Path
import re
from statistics import median
import struct
import sys
import zlib


def expert(path, digest):
    """Only this release's compressed MAT v5 row of unsigned bytes. Reject other layouts."""
    if path.stat().st_size > 1000000:
        raise ValueError("unexpected file size")
    data = path.read_bytes()
    if sha256(data).hexdigest() != digest or data[126:128] != b"IM":
        raise ValueError("checksum or byte order")
    offset = 128
    while offset + 8 <= len(data):
        tag, size = struct.unpack_from("<II", data, offset)
        offset += 8
        if tag != 15 or size > len(data) - offset:
            raise ValueError("compressed element expected")
        decoder = zlib.decompressobj()
        block = decoder.decompress(data[offset:offset+size], 65536)
        offset += size
        if not decoder.eof or decoder.unused_data or len(block) < 48:
            raise ValueError("unexpected compressed matrix")
        if block[48:60] != b"expert_label":
            continue
        header = struct.unpack_from("<12I", block)
        rows, n = header[8:10]
        if (header != (14, len(block)-8, 6, 8, 6, 0, 5, 8, 1, n, 1, 12)
                or rows != 1 or n == 0 or struct.unpack_from("<II", block, 64) != (2, n)
                or len(block) != 72 + 8 * ((n + 7) // 8)):
            raise ValueError("unexpected expert label encoding")
        codes = block[72:72+n]
        if not set(codes).issubset(range(6)):
            raise ValueError("undocumented sleep code")
        return codes
    raise ValueError("expert labels missing")


def score(codes):
    # N1 and N2 are light sleep. Drop unknown epochs on BOTH sides before constructing the
    # illustration. This tests sequence alone, even granting perfect amounts of all four stages.
    order = [1 if c == 2 else c for c in codes if c != 5]
    if not order:
        raise ValueError("no known stages")
    counts = Counter(order)
    light, deep, rem, wake = (counts[k] for k in (1, 3, 4, 0))
    # Retired Night.intervals (3b7baf774), in tenths of a 30-second epoch. Half-open boundaries.
    blocks = [(1, 4*light), (3, 10*deep), (1, 3*light), (4, 10*rem), (1, 3*light), (0, 10*wake)]
    cursor = matched = 0
    for stage, width in blocks:
        end = cursor + width
        matched += sum(stage == order[i] for i in range((cursor+4)//10, (end+4)//10))
        cursor = end
    if cursor != 10*len(order):
        raise ValueError("inconsistent time budget")
    return len(order), len(order)-matched


def check():
    # Identical totals, different order. Exact order, full reversal, unknowns, N1/N2, and
    # a fractional light-sleep split around a midpoint.
    sample = [1]*4 + [3]*2 + [2]*3 + [4]*2 + [1]*3 + [0]*2
    assert score(sample) == (16, 0)
    assert score([5] + sample) == (16, 0)
    assert score([0, 4, 3]) == (3, 2)
    assert score([1, 3, 4]) == (3, 2)
    assert score([1, 2, 1, 5]) == (3, 0)


def main(root):
    check()
    rows = (line.split() for line in (root/"SHA256SUMS.txt").read_text().splitlines())
    inputs = {f: h for h, f in rows if re.fullmatch(r"Bidslab[0-9]{2}/[0-9]{1,2}/labels.mat", f)}
    if len(inputs) != 253:
        raise ValueError("expected the complete release")
    people = defaultdict(list)
    total = wrong = unknown = clean = 0
    for name, digest in inputs.items():
        labels = expert(root/name, digest)
        count, errors = score(labels)
        people[name.split("/")[0]].append(100*errors/count)
        total += count
        wrong += errors
        unknown += labels.count(5)
        clean += errors == 0
    if len(people) != 47:
        raise ValueError("wrong number of participants")
    rates = [median(nights) for nights in people.values()]
    print("people", len(people), "nights", len(inputs), "perfect sequences", clean)
    print("known epochs", total, "wrong", wrong, "unknown excluded", unknown)
    print("pooled % wrong", round(100*wrong/total, 2), "median of person medians", round(median(rates), 2))


if __name__ == "__main__":
    main(Path(sys.argv[1]))
