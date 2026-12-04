"""Generate the cave goblin sheets and, optionally, 8x floor previews."""

import argparse
import struct
import zlib
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SIZE = 32
SCALE = 8
TRANSPARENT = (0, 0, 0, 0)
PNG_SIGNATURE = b"\x89PNG\r\n\x1a\n"

# Outline, skin shades, hide, eyes, and rusted steel. The nose and brow
# face screen left, with the larger ear and shoulder on the near side.
PALETTE = {
    key: (*bytes.fromhex(color), 255)
    for key, color in {
        "o": "202326",
        "s": "485447",
        "g": "68785c",
        "l": "85916d",
        "h": "9ea680",
        "e": "d6ee72",
        "E": "f3ffb0",
        "d": "594738",
        "b": "886a50",
        "t": "ad8963",
        "r": "8e5643",
        "m": "b98366",
        "k": "d2ae90",
        "v": "863e41",
        "V": "bf5451",
    }.items()
}

# Each row gives the x coordinate of its first painted pixel.
BODY = (
    (13, "oooooo"),
    (11, "oollllloo"),
    (10, "olhllllllgo"),
    (6,  "oo.oglhlllllggsoo...oo"),
    (6,  "ogoogllllllllggsooooogo"),
    (7,  "ogsggllllllgggsssgggo"),
    (7,  "ossgoolggooogggsslo"),
    (8,  "osgoEgsgolEsoogso"),
    (9,  "olggllsgggssgso"),
    (8,  "oslhllsglgsgsgo"),
    (8,  "oollgsggllsgso"),
    (9,  "osssoooooogssoo"),
    (9,  "ogssgsssggsstgoo"),
    (8,  "ogsggggoosdtbbggo"),
    (8,  "olggosdttttbbdgllo"),
    (8,  "oggsodtbbbbbddogsgo"),
    (7,  "oggsodbbddddbdoggso"),
    (6,  "oogsoosdbttbbddossgo"),
    (5,  "orodsoodbtbbbtddogso"),
    (4,  "omkorgoobbbttbbdoosgo"),
    (4,  "omrmoo.odbdbbdbdoogso"),
    (3,  "okmro..odddobddo.osggo"),
    (3,  "okro....ooo..ooo.oosgo"),
    (3,  "oro...............ooo"),
    (3,  "oo"),
)

FEET = (
    (10, "osggo......osggo"),
    (9,  "osggso......osggso"),
    (8,  "olggsso......olggsso"),
    (8,  "ooooooo......ooooooo"),
)

FALLEN_LEGS = (
    (15, "ooossgooo"),
    (13, "oosggssggsoo"),
    (10, "oolggsoooggsgooo"),
    (9,  "olggso.....osgglso"),
    (8,  "olggsso......olggsso"),
    (8,  "ooooooo......ooooooo"),
)


def paint_rows(frame, top, rows):
    for y, (left, row) in enumerate(rows, top):
        for x, key in enumerate(row, left):
            if key != ".":
                frame[x, y] = PALETTE[key]


def standing_pose(bob):
    frame = {}
    paint_rows(frame, 24, ((11, "ossgo.....osgso"), (11, "osggo.....osgso")))
    paint_rows(frame, 26, FEET)
    paint_rows(frame, 3 - bob, BODY)
    return frame


def collapse_pose(pivot_x, pivot_y, xx, xy, yx, yy):
    # Sample the original torso and dagger through an affine transform.
    # Drawing from the destination avoids holes between source pixels.
    body = {}
    paint_rows(body, 3, BODY)
    frame = {}
    paint_rows(frame, 24, FALLEN_LEGS)
    determinant = xx * yy - xy * yx
    for y in range(SIZE):
        for x in range(SIZE):
            dx, dy = x - pivot_x, y - pivot_y
            source = (
                round(16 + (yy * dx - xy * dy) / determinant),
                round(23 + (xx * dy - yx * dx) / determinant),
            )
            if source in body:
                frame[x, y] = body[source]
    return frame


def blood(frame, clusters):
    for x, y, drops in clusters:
        for dx, dy, shade in drops:
            point = (x + dx, y + dy)
            if point not in frame:
                frame[point] = PALETTE[shade]


def make_frames():
    idle = [standing_pose(bob) for bob in (0, 1, 1, 0)]
    fall = collapse_pose(19, 25, 0.60, 0.52, -0.18, 0.50)
    landed = collapse_pose(20, 26, 0.35, 0.62, -0.19, 0.30)
    blood(fall, (
        (7, 15, ((0, 0, "V"), (-1, 1, "v"), (-3, -2, "V"))),
        (5, 21, ((0, 0, "V"), (1, 1, "v"), (-2, 2, "v"))),
        (6, 26, ((0, 0, "V"), (-2, 1, "v"))),
    ))
    blood(landed, (
        (5, 24, ((0, 0, "v"), (-2, 2, "v"))),
        (5, 28, ((0, 0, "v"), (1, -1, "V"), (1, 0, "V"),
                 (2, 0, "v"), (3, 0, "v"), (1, 1, "v"), (2, 1, "v"))),
    ))
    fade = [
        {point: (*pixel[:3], alpha) for point, pixel in landed.items()}
        for alpha in (168, 77, 9)
    ]
    return {"idle": idle, "death": [fall, landed, *fade]}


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


def paeth(left, above, diagonal):
    estimate = left + above - diagonal
    return min((left, above, diagonal), key=lambda value: abs(estimate - value))


def read_floor(path):
    """Decode the project's opaque 8-bit RGB or RGBA floor tile."""
    data = path.read_bytes()
    if not data.startswith(PNG_SIGNATURE):
        raise ValueError(f"Invalid floor PNG: {path}")
    compressed = bytearray()
    offset = len(PNG_SIGNATURE)
    while offset < len(data):
        length, kind = struct.unpack_from(">I4s", data, offset)
        payload = data[offset + 8:offset + 8 + length]
        offset += length + 12
        if kind == b"IHDR":
            width, height, depth, mode, compression, filtering, interlace = (
                struct.unpack(">IIBBBBB", payload)
            )
            if (depth, compression, filtering, interlace) != (8, 0, 0, 0) or mode not in (2, 6):
                raise ValueError(f"Unsupported floor PNG format: {path}")
            channels = {2: 3, 6: 4}[mode]
        elif kind == b"IDAT":
            compressed.extend(payload)
        elif kind == b"IEND":
            break
    pixels = zlib.decompress(compressed)
    stride = width * channels
    previous = bytearray(stride)
    rows = []
    for offset in range(0, len(pixels), stride + 1):
        method = pixels[offset]
        row = bytearray(pixels[offset + 1:offset + stride + 1])
        for x, value in enumerate(row):
            left = row[x - channels] if x >= channels else 0
            diagonal = previous[x - channels] if x >= channels else 0
            above = previous[x]
            predictor = paeth(left, above, diagonal) if method == 4 else (
                0, left, above, (left + above) // 2
            )[method]
            row[x] = (value + predictor) % 256
        rows.append([tuple(row[x:x + 3]) for x in range(0, stride, channels)])
        previous = row
    if len(rows) != height:
        raise ValueError(f"Floor PNG scanline count differs from its header: {path}")
    return rows


def make_sheet(frames):
    return [[frame.get((x, y), TRANSPARENT) for frame in frames for x in range(SIZE)]
            for y in range(SIZE)]


def composite(frame, floor):
    rows = []
    for y, row in enumerate(make_sheet([frame])):
        background = floor[y % len(floor)]
        blended = []
        for x, pixel in enumerate(row):
            alpha = pixel[3]
            tile = background[x % len(background)]
            rgb = tuple((fg * alpha + bg * (255 - alpha) + 127) // 255
                        for fg, bg in zip(pixel[:3], tile))
            blended.append((*rgb, 255))
        rows.append(blended)
    return rows


def gif_image_data(indices):
    # Write literal LZW codes and reset before the dictionary needs a tenth bit.
    codes = []
    for x in range(0, len(indices), 254):
        codes.append(256)
        codes.extend(indices[x:x + 254])
    codes.append(257)

    packed = bytearray()
    pending = bits = 0
    for code in codes:
        pending |= code << bits
        bits += 9
        while bits >= 8:
            packed.append(pending & 255)
            pending >>= 8
            bits -= 8
    if bits:
        packed.append(pending)
    blocks = [packed[x:x + 255] for x in range(0, len(packed), 255)]
    return b"\x08" + b"".join(bytes((len(block),)) + block for block in blocks) + b"\x00"


def encode_gif(frames, delays, *, loop):
    side = SIZE * SCALE
    gif = bytearray(b"GIF89a" + struct.pack("<HHBBB", side, side, 0x70, 0, 0))
    if loop:
        gif.extend(b"\x21\xff\x0bNETSCAPE2.0\x03\x01\x00\x00\x00")
    for rows, delay in zip(frames, delays):
        palette = list(dict.fromkeys(pixel[:3] for row in rows for pixel in row))
        if len(palette) > 256:
            raise ValueError("GIF frame requires more than 256 colors")
        lookup = {color: index for index, color in enumerate(palette)}
        indices = b"".join(
            b"".join(bytes((lookup[pixel[:3]],)) * SCALE for pixel in row) * SCALE
            for row in rows
        )
        gif.extend(b"\x21\xf9\x04" + struct.pack("<BHBB", 4, delay, 0, 0))
        gif.extend(b"\x2c" + struct.pack("<HHHHB", 0, 0, side, side, 0x87))
        gif.extend(b"".join(bytes(color) for color in palette).ljust(256 * 3, b"\x00"))
        gif.extend(gif_image_data(indices))
    return bytes(gif) + b"\x3b"


def save_generated(path, data):
    if path.exists() and path.read_bytes() == data:
        return
    path.write_bytes(data)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("preview_directory", nargs="?", type=Path)
    args = parser.parse_args()
    animations = make_frames()
    output = ROOT / "assets" / "goblin"
    output.mkdir(parents=True, exist_ok=True)
    for name, frames in animations.items():
        save_generated(output / f"{name}.png", encode_png(make_sheet(frames)))

    if args.preview_directory is None:
        return
    floor = read_floor(ROOT / "assets" / "tiles" / "cave" / "floor_1.png")
    args.preview_directory.mkdir(parents=True, exist_ok=True)
    for name, frames in animations.items():
        composed = [composite(frame, floor) for frame in frames]
        strip = [[pixel for frame in composed for pixel in frame[y]] for y in range(SIZE)]
        save_generated(args.preview_directory / f"{name}_preview.png", encode_png(strip, SCALE))
        idle = name == "idle"
        delays = (22, 22, 22, 22) if idle else (11, 11, 11, 11, 11)
        save_generated(args.preview_directory / f"{name}.gif",
                       encode_gif(composed, delays, loop=idle))


if __name__ == "__main__":
    main()
