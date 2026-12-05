#!/usr/bin/env python3
"""Draws the app icon (a house with a calendar window on a rounded tile) as
PNG in the sizes Sailfish OS wants, plus an SVG. Needs only the standard
library:  python3 tools/gen_icons.py
"""
import math
import os
import struct
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SIZES = [86, 108, 128, 172]
SS = 4  # supersampling per axis

TOP = (0x2B, 0xB6, 0x9E)
BOTTOM = (0x16, 0x6E, 0x8F)
WHITE = (255, 255, 255)
ACCENT = (0xFF, 0xB4, 0x3D)


def inside_round_rect(x, y, x0, y0, x1, y1, r):
    if x < x0 or x > x1 or y < y0 or y > y1:
        return False
    cx = min(max(x, x0 + r), x1 - r)
    cy = min(max(y, y0 + r), y1 - r)
    return (x - cx) ** 2 + (y - cy) ** 2 <= r * r


def inside_triangle(x, y, a, b, c):
    def sign(p1, p2, p3):
        return (p1[0] - p3[0]) * (p2[1] - p3[1]) - (p2[0] - p3[0]) * (p1[1] - p3[1])
    d1, d2, d3 = sign((x, y), a, b), sign((x, y), b, c), sign((x, y), c, a)
    neg = d1 < 0 or d2 < 0 or d3 < 0
    pos = d1 > 0 or d2 > 0 or d3 > 0
    return not (neg and pos)


def sample(u, v):
    """Colour (r, g, b, a) of the unit-square point (u, v)."""
    if not inside_round_rect(u, v, 0.02, 0.02, 0.98, 0.98, 0.22):
        return (0, 0, 0, 0)
    t = v
    col = tuple(int(TOP[i] * (1 - t) + BOTTOM[i] * t) for i in range(3))
    # Roof and house body.
    roof = inside_triangle(u, v, (0.18, 0.50), (0.50, 0.20), (0.82, 0.50))
    body = inside_round_rect(u, v, 0.26, 0.46, 0.74, 0.80, 0.03)
    if roof or body:
        col = WHITE
        # Calendar window: header bar and a 3x2 grid of dots.
        if inside_round_rect(u, v, 0.36, 0.52, 0.64, 0.74, 0.02):
            col = (0xE8, 0xF4, 0xF2)
            if 0.52 <= v <= 0.575:
                col = ACCENT
            for gx in range(3):
                for gy in range(2):
                    cx, cy = 0.41 + gx * 0.09, 0.62 + gy * 0.07
                    if (u - cx) ** 2 + (v - cy) ** 2 <= 0.022 ** 2:
                        col = BOTTOM
    # Heart above the door: a small accent dot on the roof.
    if (u - 0.5) ** 2 + (v - 0.38) ** 2 <= 0.035 ** 2:
        col = ACCENT
    return col + (255,)


def render(size):
    rows = []
    for y in range(size):
        row = bytearray([0])
        for x in range(size):
            acc = [0, 0, 0, 0]
            for sy in range(SS):
                for sx in range(SS):
                    r, g, b, a = sample((x + (sx + 0.5) / SS) / size, (y + (sy + 0.5) / SS) / size)
                    acc[0] += r * a
                    acc[1] += g * a
                    acc[2] += b * a
                    acc[3] += a
            n = SS * SS
            alpha = acc[3] / n
            if acc[3]:
                row += bytes([int(acc[0] / acc[3]), int(acc[1] / acc[3]), int(acc[2] / acc[3]), int(round(alpha))])
            else:
                row += bytes([0, 0, 0, 0])
        rows.append(bytes(row))
    raw = b"".join(rows)

    def chunk(tag, data):
        c = struct.pack(">I", len(data)) + tag + data
        return c + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    return (b"\x89PNG\r\n\x1a\n"
            + chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 6, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(raw, 9))
            + chunk(b"IEND", b""))


SVG = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">
  <defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0" stop-color="#2BB69E"/><stop offset="1" stop-color="#166E8F"/></linearGradient></defs>
  <rect x="2" y="2" width="96" height="96" rx="22" fill="url(#g)"/>
  <polygon points="18,50 50,20 82,50" fill="#fff"/>
  <rect x="26" y="46" width="48" height="34" rx="3" fill="#fff"/>
  <rect x="36" y="52" width="28" height="22" rx="2" fill="#E8F4F2"/>
  <rect x="36" y="52" width="28" height="5.5" fill="#FFB43D"/>
  <g fill="#166E8F"><circle cx="41" cy="62" r="2.2"/><circle cx="50" cy="62" r="2.2"/><circle cx="59" cy="62" r="2.2"/>
  <circle cx="41" cy="69" r="2.2"/><circle cx="50" cy="69" r="2.2"/><circle cx="59" cy="69" r="2.2"/></g>
  <circle cx="50" cy="38" r="3.5" fill="#FFB43D"/>
</svg>
"""

if __name__ == "__main__":
    for s in SIZES:
        d = os.path.join(ROOT, "icons", "%dx%d" % (s, s))
        os.makedirs(d, exist_ok=True)
        with open(os.path.join(d, "harbour-yuvofish.png"), "wb") as f:
            f.write(render(s))
    with open(os.path.join(ROOT, "icons", "harbour-yuvofish.svg"), "w") as f:
        f.write(SVG)
    print("icons written")
