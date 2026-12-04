"""Generate the upright and diagonal sword cursor sprites."""

import struct
import zlib
from math import sqrt
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SIZE = 32
TRANSPARENT = (0, 0, 0, 0)
PNG_SIGNATURE = b"\x89PNG\r\n\x1a\n"

PALETTE = {
    key: (*bytes.fromhex(color), 255)
    for key, color in {
        "o": "202326",
        "b": "f0f6fa",
        "m": "a9b6c2",
        "d": "56626e",
        "g": "7d8896",
        "h": "4a3a2e",
        "p": "2b2622",
    }.items()
}

# Each row is centered on the blade's spine, from tip to pommel.
BLADE_TOP = 2
SPINE_X = 15
SWORD_ROWS = (
    "o",
    "ooo",
    "ooo",
    *("obmdo",) * 15,
    "ooooooo",
    "ogggggggo",
    "ooooooo",
    *("oho",) * 4,
    "opo",
    "opppo",
    "ooo",
)


def make_upright():
    return {
        (x, y): PALETTE[key]
        for y, row in enumerate(SWORD_ROWS, BLADE_TOP)
        for x, key in enumerate(row, SPINE_X - len(row) // 2)
    }


def make_diagonal(upright):
    # Sample the original sword after a 45-degree rotation about its midpoint.
    # Inverse sampling keeps the silhouette connected without partial alpha.
    midpoint_y = BLADE_TOP + (len(SWORD_ROWS) - 1) / 2
    center = (SIZE - 1) / 2
    cos_45 = sqrt(0.5)
    diagonal = {}
    for y in range(SIZE):
        for x in range(SIZE):
            source_x = round(SPINE_X + (x - y) * cos_45)
            source_y = round(midpoint_y + (x + y - 2 * center) * cos_45)
            source = (source_x, source_y)
            if source in upright:
                diagonal[x, y] = upright[source]
    return diagonal


def png_chunk(kind, data):
    return (struct.pack(">I", len(data)) + kind + data
            + struct.pack(">I", zlib.crc32(kind + data)))


def encode_png(rows, scale=1):
    header = struct.pack(">IIBBBBB", len(rows[0]) * scale, len(rows) * scale,
                         8, 6, 0, 0, 0)
    scanlines = b"".join(
        (b"\x00" + b"".join(bytes(pixel) * scale for pixel in row)) * scale
        for row in rows
    )
    return (PNG_SIGNATURE + png_chunk(b"IHDR", header)
            + png_chunk(b"IDAT", zlib.compress(scanlines, 9)) + png_chunk(b"IEND", b""))


def save_generated(path, data):
    if path.exists() and path.read_bytes() == data:
        return
    path.write_bytes(data)


def main():
    upright = make_upright()
    diagonal = make_diagonal(upright)
    output = ROOT / "assets" / "cursor"
    output.mkdir(parents=True, exist_ok=True)
    for name, frame in (("upright", upright), ("diagonal", diagonal)):
        rows = [[frame.get((x, y), TRANSPARENT) for x in range(SIZE)] for y in range(SIZE)]
        save_generated(output / f"sword_{name}.png", encode_png(rows))


if __name__ == "__main__":
    main()
