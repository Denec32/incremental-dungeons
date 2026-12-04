"""Generate the cave's 32 px tiles (the game shows them at 2x) and a 7x7 preview."""

import random
import struct
import zlib
from pathlib import Path

try:
    from PIL import Image
except ImportError:
    Image = None


SIZE = 32
PERIOD = SIZE - 1  # Both end pixels use the same phase at a tile join.
SEED = 859196786375
ROOT = Path(__file__).resolve().parents[1]
TILE_DIR = ROOT / "assets" / "tiles" / "cave"
REQUESTED_PREVIEW = Path(
    "C:/Users/denec/AppData/Local/Temp/claude/s/859196786375/scratchpad/cave_preview.png"
)
LOCAL_PREVIEW = ROOT / "tools" / "cave_preview.png"

PALETTE = (
    (0, 0, 0),
    (9, 12, 17),
    (16, 20, 27),
    (24, 29, 37),
    (33, 39, 48),
    (42, 48, 57),
    (48, 54, 63),
    (53, 59, 68),
    (57, 63, 72),
    (61, 67, 76),
    (66, 72, 81),
    (75, 81, 90),
    (87, 93, 102),
)

# Profiles sampled at each pixel along the ledge. Wrap between the two ends.
LIP = {
    "top": (8, 8, 9, 10, 10, 9, 8, 8, 7, 7, 8, 9, 9, 10, 10, 9,
            8, 8, 7, 6, 6, 7, 8, 9, 9, 8, 7, 7, 7, 8, 8),
    "left": (8, 8, 7, 6, 6, 7, 8, 9, 9, 10, 9, 8, 8, 7, 7, 7,
             8, 9, 10, 10, 9, 8, 8, 7, 6, 7, 8, 9, 9, 8, 8),
    "right": (7, 8, 9, 9, 10, 9, 8, 7, 7, 6, 7, 8, 8, 9, 9, 8,
              7, 7, 6, 7, 8, 9, 10, 10, 9, 8, 7, 7, 8, 8, 7),
    "bottom": (8, 8, 7, 7, 6, 6, 7, 8, 9, 9, 10, 9, 8, 8, 7, 7,
               8, 9, 9, 8, 7, 6, 6, 7, 8, 9, 10, 10, 9, 8, 8),
}


def stone_noise(x, y):
    """A repeating grain shared by the floor and the ledge's top surface."""
    x %= PERIOD
    y %= PERIOD
    return ((x * 73 + y * 151) ^ (x * y * 19) ^ (x // 3 * y // 2)) % 101


def inside_polygon(x, y, points):
    inside = False
    previous_x, previous_y = points[-1]
    for next_x, next_y in points:
        if (previous_y > y) != (next_y > y):
            crossing = next_x + (y - next_y) * (previous_x - next_x) / (previous_y - next_y)
            if x < crossing:
                inside = not inside
        previous_x, previous_y = next_x, next_y
    return inside


def paint_polygon(tile, points, shade, *, wrap=False):
    for y in range(max(0, min(p[1] for p in points)), min(len(tile), max(p[1] for p in points))):
        for x in range(min(p[0] for p in points), max(p[0] for p in points)):
            if inside_polygon(x + 0.5, y + 0.5, points):
                tile[y][x % PERIOD if wrap else x] = shade


def surface(x, y):
    grain = stone_noise(x, y)
    if grain < 7:
        return 7
    if grain > 96:
        return 9
    return 8


def floor_tile(rng):
    tile = [[surface(x, y) for x in range(SIZE)] for y in range(SIZE)]
    # Keep every variation's details off the shared border.
    for x, y in ((4, 5), (18, 3), (10, 17), (21, 21), (3, 24)):
        x += rng.randrange(-2, 3)
        y += rng.randrange(-2, 3)
        width = rng.randrange(4, 8)
        paint_polygon(tile, [(x, y + 2), (x + 2, y), (x + width - 2, y),
                             (x + width, y + 2), (x + width - 3, y + 4),
                             (x + 1, y + 4)], rng.choice((7, 9)))

    for x, y in ((rng.randrange(4, 12), rng.randrange(9, 15)),
                 (rng.randrange(17, 24), rng.randrange(13, 25))):
        direction = rng.choice((-1, 1))
        for dx, dy in ((0, 0), (1, 0), (2, 1), (3, 1), (4, 2)):
            tile[y + dy][x + dx * direction] = 6 if dx in (1, 2) else 7

    for _ in range(7):
        x, y = rng.randrange(2, 29), rng.randrange(2, 29)
        tile[y][x] = 7
        tile[y - 1][x] = 9
    return tile


def front_face():
    """Paint overlapping stone facets on a repeating strip below the lip."""
    face = [[0] * PERIOD for _ in range(SIZE)]
    polygons = (
        (1, ((-5, 11), (4, 9), (13, 11), (23, 9), (29, 11), (35, 10),
             (37, 17), (30, 20), (26, 19), (23, 23), (20, 21), (19, 17),
             (15, 20), (11, 19), (10, 21), (7, 18), (4, 19), (1, 17), (-5, 19))),
        (2, ((-3, 9), (6, 8), (9, 13), (7, 17), (5, 17), (4, 15), (0, 17), (-3, 15))),
        (2, ((9, 9), (17, 10), (18, 14), (15, 18), (12, 17), (11, 15), (8, 15))),
        (2, ((19, 9), (26, 9), (30, 12), (28, 17), (25, 16), (22, 20),
             (21, 17), (19, 16), (20, 13))),
        (3, ((-4, 4), (7, 4), (9, 7), (8, 12), (5, 14), (3, 12),
             (-1, 14), (-4, 12))),
        (4, ((-1, 4), (6, 4), (7, 8), (5, 12), (3, 10), (0, 11), (-2, 9))),
        (3, ((9, 3), (19, 4), (21, 8), (18, 10), (17, 14), (14, 14),
             (11, 16), (10, 12), (8, 10))),
        (4, ((10, 5), (18, 6), (19, 8), (16, 10), (16, 12), (12, 13), (11, 10), (9, 9))),
        (3, ((21, 4), (27, 3), (33, 5), (34, 9), (31, 12), (27, 12),
             (25, 15), (23, 13), (23, 10), (21, 9))),
        (4, ((22, 5), (27, 5), (31, 6), (31, 9), (27, 10), (25, 12), (24, 9), (22, 8))),
        (4, ((-3, 0), (7, 0), (8, 3), (7, 6), (5, 8), (2, 7), (0, 9), (-3, 7))),
        (6, ((-3, 0), (6, 0), (7, 2), (5, 5), (2, 4), (-1, 6), (-3, 5))),
        (4, ((7, 0), (17, 0), (17, 4), (15, 7), (12, 8), (10, 6), (8, 5))),
        (6, ((8, 0), (16, 0), (15, 4), (12, 6), (11, 4), (9, 4))),
        (4, ((17, 0), (29, 0), (29, 4), (27, 7), (24, 8), (22, 6), (19, 7), (17, 4))),
        (6, ((17, 0), (28, 0), (27, 3), (24, 5), (22, 4), (20, 5), (18, 3))),
        (5, ((-2, 2), (1, 1), (4, 2), (3, 4), (0, 3), (-2, 5))),
        (5, ((11, 2), (15, 1), (15, 3), (12, 5), (12, 3))),
        (5, ((20, 2), (24, 2), (26, 1), (25, 4), (23, 5), (22, 3), (20, 4))),
    )
    for shade, points in polygons:
        paint_polygon(face, points, shade, wrap=True)
    return face


def ledge_position(side, x, y):
    along = x if side in ("top", "bottom") else y
    outward = {"left": PERIOD - x, "right": x, "top": PERIOD - y, "bottom": y}[side]
    return along % PERIOD, outward - LIP[side][along % PERIOD]


def ledge_pixel(side, phase, depth, face):
    if side == "bottom":
        return face[depth][phase]
    # Short, chipped walls along the back and sides of the platform.
    offset = {"top": 4, "left": 11, "right": 22}[side]
    phase = (phase + offset) % PERIOD
    reach = (4 if side == "top" else 6) + (LIP[side][phase] - 8)
    if depth >= reach:
        return 0
    shade = face[depth * 2][phase]
    if depth == reach - 1:
        return min(shade, 1)
    return max(1, shade - 1)


def boundary_pixel(x, y, horizontal, vertical, face):
    h_phase, h_depth = ledge_position(horizontal, x, y) if horizontal else (0, -SIZE)
    v_phase, v_depth = ledge_position(vertical, x, y) if vertical else (0, -SIZE)
    depth = max(h_depth, v_depth, (h_depth + v_depth + 4) // 2)

    if depth < -2:
        return surface(x, y)
    if depth < 0:
        phase = h_phase if h_depth >= v_depth else v_phase
        if depth == -1:
            return (10, 11, 11, 12, 10, 9, 10)[phase % 7]
        return 9 if phase % 5 < 3 else 8

    if horizontal == "bottom" and h_depth >= -1:
        # The front face extends down beyond the shallow side wall at a corner.
        phase = h_phase
        face_depth = max(0, h_depth)
        shade = ledge_pixel(horizontal, phase, face_depth, face)
        side_limit = 3 + (face_depth // 4) + (LIP["bottom"][face_depth] - 8)
        if v_depth >= side_limit:
            return 0
        if v_depth >= 0:
            return max(0, shade - 1 - (v_depth == side_limit - 1))
        return shade

    if h_depth >= v_depth:
        return ledge_pixel(horizontal, h_phase, depth, face)
    return ledge_pixel(vertical, v_phase, depth, face)


def make_tiles(rng):
    tiles = {f"floor_{index}": floor_tile(rng) for index in range(1, 5)}
    face = front_face()
    for name, horizontal, vertical in (
        ("edge_top", "top", None), ("edge_bottom", "bottom", None),
        ("edge_left", None, "left"), ("edge_right", None, "right"),
        ("corner_top_left", "top", "left"), ("corner_top_right", "top", "right"),
        ("corner_bottom_left", "bottom", "left"), ("corner_bottom_right", "bottom", "right"),
    ):
        tiles[name] = [[boundary_pixel(x, y, horizontal, vertical, face) for x in range(SIZE)]
                       for y in range(SIZE)]
    return tiles


def check_seams(tiles):
    floors = [f"floor_{index}" for index in range(1, 5)]
    horizontal = [(left, right) for left in floors for right in floors]
    vertical = horizontal.copy()
    for floor in floors:
        horizontal.extend((("edge_left", floor), (floor, "edge_right")))
        vertical.extend((("edge_top", floor), (floor, "edge_bottom")))
    for side in ("top", "bottom"):
        horizontal.extend(((f"edge_{side}", f"edge_{side}"),
                           (f"corner_{side}_left", f"edge_{side}"),
                           (f"edge_{side}", f"corner_{side}_right")))
    for side in ("left", "right"):
        vertical.extend(((f"edge_{side}", f"edge_{side}"),
                         (f"corner_top_{side}", f"edge_{side}"),
                         (f"edge_{side}", f"corner_bottom_{side}")))
    for left, right in horizontal:
        if [row[-1] for row in tiles[left]] != [row[0] for row in tiles[right]]:
            raise ValueError(f"Horizontal seam mismatch between {left} and {right}")
    for above, below in vertical:
        if tiles[above][-1] != tiles[below][0]:
            raise ValueError(f"Vertical seam mismatch between {above} and {below}")
    return len(horizontal) + len(vertical)


def make_preview(tiles, rng):
    layout = [["corner_top_left", *["edge_top"] * 5, "corner_top_right"]]
    for _ in range(5):
        floors = [f"floor_{rng.randint(1, 4)}" for _ in range(5)]
        layout.append(["edge_left", *floors, "edge_right"])
    layout.append(["corner_bottom_left", *["edge_bottom"] * 5, "corner_bottom_right"])
    return [[shade for name in line for shade in tiles[name][y]]
            for line in layout for y in range(SIZE)]


def png_chunk(kind, data):
    checksum = zlib.crc32(kind + data)
    return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", checksum)


def encode_png(rows, scale):
    rgba = [bytes((*color, 255)) * scale for color in PALETTE]
    scanlines = [b"".join(rgba[shade] for shade in row) for row in rows]
    width, height = len(rows[0]) * scale, len(rows) * scale
    if Image is not None:
        from io import BytesIO

        output = BytesIO()
        pixels = b"".join(row * scale for row in scanlines)
        Image.frombytes("RGBA", (width, height), pixels).save(output, format="PNG")
        return output.getvalue()

    header = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    # PNG filter 0 leaves each scanline's RGBA bytes as written.
    pixels = b"".join((b"\x00" + row) * scale for row in scanlines)
    return (b"\x89PNG\r\n\x1a\n" + png_chunk(b"IHDR", header)
            + png_chunk(b"IDAT", zlib.compress(pixels, 9)) + png_chunk(b"IEND", b""))


def save_png(path, data):
    try:
        with path.open("xb") as output:
            output.write(data)
    except FileExistsError:
        if path.read_bytes() != data:
            raise


def main():
    rng = random.Random(SEED)
    tiles = make_tiles(rng)
    seam_count = check_seams(tiles)
    outputs = {TILE_DIR / f"{name}.png": encode_png(rows, 1) for name, rows in tiles.items()}
    for path, data in outputs.items():
        if path.exists() and path.read_bytes() != data:
            raise FileExistsError(f"An existing asset differs from the generated tile: {path}")
    TILE_DIR.mkdir(parents=True, exist_ok=True)
    for path, data in outputs.items():
        save_png(path, data)
    print(f"Generated {len(outputs)} tiles. Checked {seam_count} required joins.")

    preview = encode_png(make_preview(tiles, rng), 4)
    try:
        save_png(REQUESTED_PREVIEW, preview)
    except OSError as error:
        print(f"Could not save preview at {REQUESTED_PREVIEW}: {error}")
        save_png(LOCAL_PREVIEW, preview)
        print(f"Preview: {LOCAL_PREVIEW}")
    else:
        print(f"Preview: {REQUESTED_PREVIEW}")


if __name__ == "__main__":
    main()
