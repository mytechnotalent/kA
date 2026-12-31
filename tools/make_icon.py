#!/usr/bin/env python3
# MIT License
#
# Copyright (c) 2026 Kevin Thomas
#
# Permission is hereby granted, free of charge, to any person obtaining a copy
# of this software and associated documentation files (the "Software"), to deal
# in the Software without restriction, including without limitation the rights
# to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
# copies of the Software, and to permit persons to whom the Software is
# furnished to do so, subject to the following conditions:
#
# The above copyright notice and this permission notice shall be included in all
# copies or substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
# IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
# FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
# AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
# LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
# OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
# SOFTWARE.
#
# Author:  Kevin Thomas
# Email:   kevin@mytechnotalent.com
# GitHub:  https://github.com/mytechnotalent
# File:    make_icon.py
# Desc:    Draw the kA logo.
# Created: 2026
r"""Draw the kA logo as kA.png and the app icon as kA-icon.png.

Every pixel is computed by this program, so the logo is original work and needs
no picture library: a lower case k and a capital A, cut by two slices that have
jumped aside, over a terminal cursor, on a clear background.

    python3 -I tools/make_icon.py
"""

from __future__ import annotations

import struct
import zlib
from pathlib import Path

#: Size of the drawing in pixels. All places below are in this size.
SIZE: int = 1024
#: Where the picture is written.
OUT: Path = Path(__file__).resolve().parent.parent / "kA.png"
#: Where the app icon is written.
ICON: Path = OUT.with_name("kA-icon.png")
#: Margin and corner radius of the icon tile, as macOS draws its icons.
MARGIN: int = 100
RADIUS: int = 185
#: How much the logo shrinks to sit inside the tile.
SHRINK: float = 0.76
#: Colors of the tile at its top and bottom.
TOP: tuple[int, int, int] = (24, 38, 34)
BOTTOM: tuple[int, int, int] = (6, 11, 10)
#: The letters k and A as filled outlines; the hole in the A is its own.
SHAPES: tuple[tuple[tuple[int, int], ...], ...] = (
    ((110, 200), (240, 200), (240, 505), (352, 370), (500, 370), (328, 560), (505, 790), (355, 790), (240, 628),
     (240, 790), (110, 790)),
    ((690, 235), (815, 235), (974, 790), (836, 790), (806, 680), (699, 680), (669, 790), (531, 790)),
)
#: The hole inside the A.
HOLE: tuple[tuple[int, int], ...] = ((752, 410), (786, 570), (718, 570))
#: Slices that jump aside: top, height, way.
SLICES: tuple[tuple[int, int, int], ...] = ((390, 46, 44), (640, 60, -52))
#: Side of one cell of the halo, and how many cells it spreads.
CELL: int = 8
SPREAD: int = 4
#: Colors: the shadow edge, the letters and the cursor.
SHADE: tuple[int, int, int] = (28, 143, 82)
LIGHT: tuple[int, int, int] = (234, 255, 243)
GREEN: tuple[int, int, int] = (61, 255, 139)


def crossings(shape: tuple[tuple[int, int], ...], y: float) -> list[float]:
    """Find where a row of pixels crosses the edges of a shape.

    Args:
        shape: Corners of the shape.
        y: The row.

    Returns:
        The X of every crossing, in order.
    """
    edges = zip(shape, shape[1:] + shape[:1])
    return sorted(ax + (y - ay) * (bx - ax) / (by - ay) for (ax, ay), (bx, by) in edges if (ay <= y) != (by <= y))


def row_spans(y: int) -> list[tuple[int, int]]:
    """List the runs of one row that lie inside the letters.

    Args:
        y: The row.

    Returns:
        Start and end of each run; the hole of the A is left out.
    """
    cuts = [x for shape in SHAPES for x in crossings(shape, y + 0.5)] + crossings(HOLE, y + 0.5)
    cuts.sort()
    return [(round(a), round(b)) for a, b in zip(cuts[::2], cuts[1::2])]


def jump(y: int) -> int:
    """Give how far the slice holding a row has jumped.

    Args:
        y: The row.

    Returns:
        Pixels to the right.
    """
    return next((way for top, height, way in SLICES if top <= y < top + height), 0)


def paint(picture: bytearray, y: int, start: int, end: int, color: tuple[int, int, int]) -> None:
    """Fill one run of a row with a solid color.

    Args:
        picture: RGBA bytes.
        y: The row.
        start: First pixel.
        end: Pixel after the last.
        color: Red, green and blue.

    Returns:
        None.
    """
    picture[(y * SIZE + start) * 4 : (y * SIZE + end) * 4] = bytes((*color, 255)) * (end - start)


def covered(picture: bytearray, cx: int, cy: int) -> float:
    """Say how much of one cell is painted.

    Args:
        picture: RGBA bytes.
        cx: Cell column.
        cy: Cell row.

    Returns:
        The share of painted pixels, 0 to 1.
    """
    rows = (((cy * CELL + j) * SIZE + cx * CELL) * 4 + 3 for j in range(CELL))
    return sum(picture[at + i * 4] for at in rows for i in range(CELL)) / (255 * CELL * CELL)


def blur(grid: list[list[float]]) -> list[list[float]]:
    """Average every cell with its neighbours along one axis, then turn it.

    Args:
        grid: Rows of values.

    Returns:
        The blurred grid with rows and columns swapped.
    """
    wide = 2 * SPREAD + 1
    rows = [[sum(r[max(0, i - SPREAD) : i + SPREAD + 1]) / wide for i in range(len(r))] for r in grid]
    return [list(column) for column in zip(*rows)]


def sample(grid: list[list[float]], x: int, y: int) -> float:
    """Read the grid smoothly at a pixel.

    Args:
        grid: Rows of values.
        x: Pixel column.
        y: Pixel row.

    Returns:
        The value between the four nearest cells.
    """
    last = len(grid) - 1
    fx, fy = (min(max(v / CELL - 0.5, 0.0), last) for v in (x, y))
    i, j = min(int(fx), last - 1), min(int(fy), last - 1)
    top, low = (grid[k][i] + (grid[k][i + 1] - grid[k][i]) * (fx - i) for k in (j, j + 1))
    return top + (low - top) * (fy - j)


def halo_grid(picture: bytearray) -> list[list[float]]:
    """Make the soft shadow of everything painted so far.

    Args:
        picture: RGBA bytes.

    Returns:
        Rows of shadow strength.
    """
    grid = [[covered(picture, x, y) for x in range(SIZE // CELL)] for y in range(SIZE // CELL)]
    return blur(blur(blur(blur(grid))))


def draw_halo(picture: bytearray) -> None:
    """Lay the shadow behind the picture, so it shows on a white page.

    Args:
        picture: RGBA bytes.

    Returns:
        None.
    """
    grid = halo_grid(picture)
    for at in range(3, len(picture), 4):
        if not picture[at]:
            picture[at] = round(min(sample(grid, at // 4 % SIZE, at // 4 // SIZE) * 1.3, 0.75) * 255)


def draw_letters(picture: bytearray) -> None:
    """Draw the sliced letters, their shadow first.

    Args:
        picture: RGBA bytes.

    Returns:
        None.
    """
    for shift, color in ((-12, SHADE), (0, LIGHT)):
        for y in range(SIZE):
            for a, b in row_spans(y):
                paint(picture, y, a + shift + jump(y), b + shift + jump(y), color)


def draw_cursor(picture: bytearray) -> None:
    """Draw the cursor below the k.

    Args:
        picture: RGBA bytes.

    Returns:
        None.
    """
    for y in range(850, 905):
        paint(picture, y, 110, 440, GREEN)


def in_tile(x: int, y: int) -> bool:
    """Say whether a pixel lies on the rounded tile of the icon.

    Args:
        x: Pixel column.
        y: Pixel row.

    Returns:
        True inside the tile.
    """
    dx, dy = (max(MARGIN + RADIUS - v, v - (SIZE - MARGIN - RADIUS), 0) for v in (x + 0.5, y + 0.5))
    return dx * dx + dy * dy <= RADIUS * RADIUS


def logo_at(picture: bytearray, x: float, y: float) -> bytes:
    """Read the logo at a place of the shrunk picture.

    Args:
        picture: RGBA bytes.
        x: Column in the icon.
        y: Row in the icon.

    Returns:
        Four bytes, clear outside the logo.
    """
    u, v = (int((p - SIZE / 2) / SHRINK + SIZE / 2) for p in (x, y))
    at = (v * SIZE + u) * 4
    return picture[at : at + 4] if 0 <= u < SIZE and 0 <= v < SIZE else bytes(4)


def blend(ground: tuple[float, ...], dots: list[bytes]) -> bytes:
    """Lay four samples of the logo over the color of the tile.

    Args:
        ground: Red, green and blue of the tile.
        dots: Four RGBA samples.

    Returns:
        One solid RGBA pixel.
    """
    mixed = (sum(d[i] * d[3] + ground[i] * (255 - d[3]) for d in dots) / (255 * len(dots)) for i in range(3))
    return bytes((*(round(c) for c in mixed), 255))


def icon_pixel(picture: bytearray, x: int, y: int) -> bytes:
    """Give one pixel of the app icon.

    Args:
        picture: RGBA bytes of the logo.
        x: Pixel column.
        y: Pixel row.

    Returns:
        Four bytes.
    """
    ground = tuple(a + (b - a) * y / SIZE for a, b in zip(TOP, BOTTOM))
    dots = [logo_at(picture, x + i, y + j) for i in (0.25, 0.75) for j in (0.25, 0.75)]
    return blend(ground, dots) if in_tile(x, y) else bytes(4)


def draw_icon(picture: bytearray) -> bytearray:
    """Put the logo on a rounded dark tile.

    Args:
        picture: RGBA bytes of the logo.

    Returns:
        RGBA bytes of the icon.
    """
    return bytearray(b"".join(icon_pixel(picture, x, y) for y in range(SIZE) for x in range(SIZE)))


def png_chunk(kind: bytes, body: bytes) -> bytes:
    """Wrap bytes as one PNG chunk.

    Args:
        kind: The four-letter chunk name.
        body: The bytes.

    Returns:
        The chunk with its length and checksum.
    """
    return struct.pack(">I", len(body)) + kind + body + struct.pack(">I", zlib.crc32(kind + body))


def png(picture: bytearray) -> bytes:
    """Encode RGBA bytes as a PNG.

    Args:
        picture: RGBA bytes.

    Returns:
        The file's bytes.
    """
    rows = b"".join(b"\0" + bytes(picture[y * SIZE * 4 : (y + 1) * SIZE * 4]) for y in range(SIZE))
    head = png_chunk(b"IHDR", struct.pack(">IIBBBBB", SIZE, SIZE, 8, 6, 0, 0, 0))
    return b"\x89PNG\r\n\x1a\n" + head + png_chunk(b"IDAT", zlib.compress(rows, 9)) + png_chunk(b"IEND", b"")


def main() -> None:
    """Draw the logo and write it.

    Returns:
        None.
    """
    picture = bytearray(SIZE * SIZE * 4)
    draw_letters(picture)
    draw_cursor(picture)
    draw_halo(picture)
    OUT.write_bytes(png(picture))
    ICON.write_bytes(png(draw_icon(picture)))
    print(f"Made: {OUT.name}, {ICON.name}")


if __name__ == "__main__":
    main()
