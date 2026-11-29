#!/usr/bin/env python3
"""Deterministic 'Atomic Bubble-Steel' 3D .obj mesh sculptor & UV trim-sheet painter (CC BY 4.0)."""

from __future__ import annotations

import math
import os
import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MESH_DIR = ROOT / "game" / "assets" / "meshes"
TEX_DIR = ROOT / "game" / "assets" / "textures"

FONT = {
    "A": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
    "B": ["11110", "10001", "10001", "11110", "10001", "10001", "11110"],
    "C": ["01111", "10000", "10000", "10000", "10000", "10000", "01111"],
    "D": ["11110", "10001", "10001", "10001", "10001", "10001", "11110"],
    "E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"],
    "F": ["11111", "10000", "10000", "11110", "10000", "10000", "10000"],
    "G": ["01111", "10000", "10000", "10111", "10001", "10001", "01110"],
    "H": ["10001", "10001", "10001", "11111", "10001", "10001", "10001"],
    "I": ["11111", "00100", "00100", "00100", "00100", "00100", "11111"],
    "J": ["00111", "00010", "00010", "00010", "10010", "10010", "01100"],
    "K": ["10001", "10010", "10100", "11000", "10100", "10010", "10001"],
    "L": ["10000", "10000", "10000", "10000", "10000", "10000", "11111"],
    "M": ["10001", "11011", "10101", "10101", "10001", "10001", "10001"],
    "N": ["10001", "11001", "10101", "10011", "10001", "10001", "10001"],
    "O": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
    "P": ["11110", "10001", "10001", "11110", "10000", "10000", "10000"],
    "R": ["11110", "10001", "10001", "11110", "10100", "10010", "10001"],
    "S": ["01111", "10000", "10000", "01110", "00001", "00001", "11110"],
    "T": ["11111", "00100", "00100", "00100", "00100", "00100", "00100"],
    "U": ["10001", "10001", "10001", "10001", "10001", "10001", "01110"],
    "V": ["10001", "10001", "10001", "10001", "10001", "01010", "00100"],
    "W": ["10001", "10001", "10001", "10101", "10101", "11011", "10001"],
    "X": ["10001", "10001", "01010", "00100", "01010", "10001", "10001"],
    "Y": ["10001", "10001", "01010", "00100", "00100", "00100", "00100"],
    "0": ["01110", "10011", "10101", "10101", "11001", "10001", "01110"],
    "4": ["00110", "01010", "10010", "10010", "11111", "00010", "00010"],
    "6": ["01110", "10000", "10000", "11110", "10001", "10001", "01110"],
    "8": ["01110", "10001", "10001", "01110", "10001", "10001", "01110"],
    "9": ["01110", "10001", "10001", "01111", "00001", "00001", "01110"],
    "-": ["00000", "00000", "00000", "11111", "00000", "00000", "00000"],
    ".": ["00000", "00000", "00000", "00000", "00000", "01100", "01100"],
    "!": ["00100", "00100", "00100", "00100", "00100", "00000", "00100"],
    " ": ["00000", "00000", "00000", "00000", "00000", "00000", "00000"],
}


def v_add(a, b):
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def v_sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def v_mul(a, s):
    return (a[0] * s, a[1] * s, a[2] * s)


def v_dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def v_cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def v_norm(a):
    l = math.sqrt(max(1e-12, v_dot(a, a)))
    return (a[0] / l, a[1] / l, a[2] / l)


def spow(val: float, exp: float) -> float:
    return math.copysign(abs(val) ** exp, val)


def rot_xyz(p, rx_deg=0.0, ry_deg=0.0, rz_deg=0.0):
    x, y, z = p
    if rx_deg:
        r = math.radians(rx_deg)
        c, s = math.cos(r), math.sin(r)
        y, z = y * c - z * s, y * s + z * c
    if ry_deg:
        r = math.radians(ry_deg)
        c, s = math.cos(r), math.sin(r)
        x, z = x * c + z * s, -x * s + z * c
    if rz_deg:
        r = math.radians(rz_deg)
        c, s = math.cos(r), math.sin(r)
        x, y = x * c - y * s, x * s + y * c
    return (x, y, z)


class ObjBuilder:
    """Compact .obj builder guaranteeing <4096 verts/UVs/normals & outward CCW faces."""

    def __init__(self):
        self.verts: list[tuple[float, float, float]] = []
        self.uvs: list[tuple[float, float]] = []
        self.norms: list[tuple[float, float, float]] = []
        self.faces: list[tuple[tuple[int, int, int], ...]] = []

    def add_v(self, p, uv, n) -> tuple[int, int, int]:
        self.verts.append(p)
        self.uvs.append(uv)
        self.norms.append(v_norm(n))
        idx = len(self.verts)
        return (idx, idx, idx)

    def add_tri(self, a, b, c, out_hint=None):
        pa, pb, pc = self.verts[a[0] - 1], self.verts[b[0] - 1], self.verts[c[0] - 1]
        fn = v_cross(v_sub(pb, pa), v_sub(pc, pa))
        if v_dot(fn, fn) < 1e-11:
            return
        hint = out_hint if out_hint is not None else v_add(v_add(self.norms[a[2] - 1], self.norms[b[2] - 1]), self.norms[c[2] - 1])
        if v_dot(fn, hint) < 0.0:
            b, c = c, b
        self.faces.append((a, b, c))

    def add_quad(self, a, b, c, d, out_hint=None):
        self.add_tri(a, b, c, out_hint)
        self.add_tri(a, c, d, out_hint)

    @staticmethod
    def band_v(band: int, t: float) -> float:
        return band * 0.25 + 0.03 + 0.19 * max(0.0, min(1.0, t))

    def add_superellipsoid(
        self,
        center=(0.0, 0.0, 0.0),
        radii=(1.0, 1.0, 1.0),
        n1=0.75,
        n2=0.75,
        rings=10,
        sectors=16,
        band=2,
        rot=(0.0, 0.0, 0.0),
        taper_y=0.0,
        front_callsign=False,
    ):
        rx, ry, rz = radii
        grid = []
        for i in range(rings + 1):
            v_frac = i / rings
            phi = -math.pi * 0.5 + v_frac * math.pi
            cp, sp = math.cos(phi), math.sin(phi)
            row = []
            for j in range(sectors + 1):
                u_frac = j / sectors
                theta = -math.pi + u_frac * 2.0 * math.pi
                ct, st = math.cos(theta), math.sin(theta)
                ly = ry * spow(sp, n1)
                t_scale = 1.0 - taper_y * (ly / max(0.01, ry))
                lx = rx * spow(cp, n1) * spow(ct, n2) * t_scale
                lz = rz * spow(cp, n1) * spow(st, n2) * t_scale
                nx = spow(cp, 2.0 - n1) * spow(ct, 2.0 - n2) / max(0.05, rx)
                ny = spow(sp, 2.0 - n1) / max(0.05, ry)
                nz = spow(cp, 2.0 - n1) * spow(st, 2.0 - n2) / max(0.05, rz)
                if abs(cp) < 1e-4:
                    nx, ny, nz = 0.0, (1.0 if sp > 0 else -1.0), 0.0
                lp = rot_xyz((lx, ly, lz), rot[0], rot[1], rot[2])
                ln = rot_xyz((nx, ny, nz), rot[0], rot[1], rot[2])
                wp = v_add(center, lp)
                uv = (u_frac * 2.0, self.band_v(band, v_frac))
                row.append((wp, uv, ln, (lx, ly, lz)))
            grid.append(row)

        for i in range(rings):
            for j in range(sectors):
                p00, uv00, n00, l00 = grid[i][j]
                p10, uv10, n10, l10 = grid[i][j + 1]
                p11, uv11, n11, l11 = grid[i + 1][j + 1]
                p01, uv01, n01, l01 = grid[i + 1][j]
                # Map front-chest patch (-Z forward!) cleanly onto Band 3 Callsign Stencil!
                if front_callsign:
                    cx = 0.25 * (l00[0] + l10[0] + l11[0] + l01[0])
                    cy = 0.25 * (l00[1] + l10[1] + l11[1] + l01[1])
                    cz = 0.25 * (l00[2] + l10[2] + l11[2] + l01[2])
                    if cz < -0.35 * rz and abs(cx) < 0.62 * rx and abs(cy) < 0.36 * ry:
                        def cs_uv(loc):
                            cu = 0.5 - (loc[0] / (1.24 * rx)) * 0.72
                            cv = self.band_v(3, 0.5 + (loc[1] / (0.72 * ry)) * 0.82)
                            return (max(0.04, min(0.96, cu)), cv)
                        uv00, uv10, uv11, uv01 = cs_uv(l00), cs_uv(l10), cs_uv(l11), cs_uv(l01)
                a = self.add_v(p00, uv00, n00)
                b = self.add_v(p10, uv10, n10)
                c = self.add_v(p11, uv11, n11)
                d = self.add_v(p01, uv01, n01)
                self.add_quad(a, b, c, d, v_add(n00, n11))

    def add_lathe(self, center, profile_ry: list[tuple[float, float]], slices=14, band=1, rot=(0.0, 0.0, 0.0)):
        """Lathe (radius, y) profile around local +Y, rotated by rot and offset by center."""
        rings = []
        n_prof = len(profile_ry)
        for i, (rad, py) in enumerate(profile_ry):
            r_prev, y_prev = profile_ry[max(0, i - 1)]
            r_next, y_next = profile_ry[min(n_prof - 1, i + 1)]
            dr = r_next - r_prev
            dy = y_next - y_prev
            row = []
            t_v = i / max(1, n_prof - 1)
            for s in range(slices + 1):
                u = s / slices
                ang = u * 2.0 * math.pi
                ca, sa = math.cos(ang), math.sin(ang)
                lp = (rad * ca, py, rad * sa)
                if abs(dr) + abs(dy) < 1e-6:
                    ln = (0.0, 1.0 if i > 0 else -1.0, 0.0)
                else:
                    ln = v_norm((dy * ca, -dr, dy * sa))
                wp = v_add(center, rot_xyz(lp, rot[0], rot[1], rot[2]))
                wn = rot_xyz(ln, rot[0], rot[1], rot[2])
                row.append(self.add_v(wp, (u * 2.0, self.band_v(band, t_v)), wn))
            rings.append(row)
        for i in range(n_prof - 1):
            if profile_ry[i][0] < 1e-4 and profile_ry[i + 1][0] < 1e-4:
                continue
            for s in range(slices):
                a, b = rings[i][s], rings[i][s + 1]
                c, d = rings[i + 1][s + 1], rings[i + 1][s]
                self.add_quad(a, b, c, d)

    def add_tube(self, pts: list[tuple[float, float, float]], radii: list[float] | float, sides=10, band=0, cap=True):
        if isinstance(radii, (int, float)):
            radii = [float(radii)] * len(pts)
        rings = []
        up_ref = (0.0, 1.0, 0.0)
        for i, p in enumerate(pts):
            if i == 0:
                tang = v_norm(v_sub(pts[1], pts[0]))
            elif i == len(pts) - 1:
                tang = v_norm(v_sub(pts[-1], pts[-2]))
            else:
                tang = v_norm(v_sub(pts[i + 1], pts[i - 1]))
            if abs(v_dot(tang, up_ref)) > 0.92:
                up_ref = (1.0, 0.0, 0.0)
            side = v_norm(v_cross(tang, up_ref))
            bnrm = v_norm(v_cross(side, tang))
            rad = radii[i]
            tv = i / max(1, len(pts) - 1)
            row = []
            for s in range(sides + 1):
                u = s / sides
                ang = u * 2.0 * math.pi
                ca, sa = math.cos(ang), math.sin(ang)
                nrm = v_add(v_mul(side, ca), v_mul(bnrm, sa))
                wp = v_add(p, v_mul(nrm, rad))
                row.append(self.add_v(wp, (u, self.band_v(band, tv)), nrm))
            rings.append((p, tang, row, rad))

        for i in range(len(rings) - 1):
            r0, r1 = rings[i][2], rings[i + 1][2]
            for s in range(sides):
                self.add_quad(r0[s], r0[s + 1], r1[s + 1], r1[s])

        if cap and len(rings) >= 2:
            for end_idx, sign in ((0, -1.0), (-1, 1.0)):
                cp, tang, row, rad = rings[end_idx]
                if rad > 1e-3:
                    cn = v_mul(tang, sign)
                    c_v = self.add_v(cp, (0.5, self.band_v(band, 0.5)), cn)
                    for s in range(sides):
                        self.add_tri(c_v, row[s], row[s + 1], cn)

    def save(self, path: Path):
        assert len(self.verts) <= 4000, f"{path.name} exceeded 4000 verts ({len(self.verts)})"
        lines = [f"# Atomic Bubble-Steel CC BY 4.0 mesh: {path.name} ({len(self.verts)}v)"]
        for x, y, z in self.verts:
            lines.append(f"v {x:.4f} {y:.4f} {z:.4f}")
        for u, v in self.uvs:
            lines.append(f"vt {u:.4f} {v:.4f}")
        for nx, ny, nz in self.norms:
            lines.append(f"vn {nx:.4f} {ny:.4f} {nz:.4f}")
        for f in self.faces:
            toks = " ".join(f"{vi}/{ti}/{ni}" for (vi, ti, ni) in f)
            lines.append(f"f {toks}")
        path.write_text("\n".join(lines) + "\n", encoding="utf-8")


# ---------------------------------------------------------------------------
# Texture Painting Helpers (OpenGL bottom-up row convention for clean V=0..1)
# ---------------------------------------------------------------------------
def write_png_gl(path: Path, w: int, h: int, rgba: bytearray):
    def chunk(tag: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    raw = bytearray()
    for y in range(h - 1, -1, -1):
        raw.append(0)
        row = y * w * 4
        raw.extend(rgba[row : row + w * 4])
    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b"")
    path.write_bytes(png)


def write_png_topdown(path: Path, w: int, h: int, rgba: bytearray):
    def chunk(tag: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    raw = bytearray()
    for y in range(h):
        raw.append(0)
        row = y * w * 4
        raw.extend(rgba[row : row + w * 4])
    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b"")
    path.write_bytes(png)


def clamp_u8(v: float) -> int:
    return max(0, min(255, int(v)))


def draw_bitmap_text(buf: bytearray, w: int, h: int, text: str, cx: int, cy: int, scale: int, fg, shadow=(10, 12, 16, 255), flip_y=False):
    cw = 6 * scale
    tw = len(text) * cw - scale
    th = 7 * scale
    ox = cx - tw // 2
    oy = cy - th // 2
    for ci, ch in enumerate(text):
        gly = FONT.get(ch, FONT[" "])
        for gy in range(7):
            row_idx = (6 - gy) if flip_y else gy
            for gx in range(5):
                if gly[row_idx][gx] == "1":
                    for sy in range(scale):
                        for sx in range(scale):
                            px = ox + ci * cw + gx * scale + sx
                            py = oy + gy * scale + sy
                            if 0 <= px < w and 0 <= py < h:
                                si = ((min(h - 1, py + 1)) * w + min(w - 1, px + 1)) * 4
                                buf[si : si + 4] = bytes(shadow)
                    for sy in range(scale):
                        for sx in range(scale):
                            px = ox + ci * cw + gx * scale + sx
                            py = oy + gy * scale + sy
                            if 0 <= px < w and 0 <= py < h:
                                i = (py * w + px) * 4
                                buf[i : i + 4] = bytes(fg)


def paint_mech_trim_sheet(path: Path, callsign: str, hull_rgb, accent_rgb, accent_mode: str, text_rgb=(250, 252, 255, 255)):
    """Paint 256x256 4-band Atomic Bubble-Steel UV trim sheet (Band 0=Joints, 1=Accent, 2=Armor+Rivets, 3=Callsign)."""
    w, h = 256, 256
    buf = bytearray(w * h * 4)
    # Note: write_png_gl flips vertically so y_gl=0 is bottom (Band 0) when we index y_gl = h - 1 - y_img!
    # Let's author in y_gl directly (0..255 = V 0..1) and write without extra flip!
    for y_gl in range(h):
        band = y_gl // 64
        ly = y_gl % 64
        for x in range(w):
            n = ((x * 17 + y_gl * 31) ^ (x * 7)) % 15 - 7
            if band == 0:
                # Band 0: Dark oiled hydraulic pistons & gunmetal grooves
                groove = -14 if (ly % 12 < 3) else (8 if (ly % 12 == 6) else 0)
                c = (clamp_u8(46 + groove + n // 2), clamp_u8(50 + groove + n // 2), clamp_u8(58 + groove + n // 2), 255)
            elif band == 1:
                # Band 1: Chassis-specific secondary trim
                if accent_mode == "checkers":
                    chk = ((x // 16) + (ly // 16)) % 2 == 0
                    base = (245, 196, 28) if chk else (26, 28, 32)
                elif accent_mode == "coils":
                    wave = int(28 * math.sin((ly / 64.0) * math.pi * 8.0))
                    base = (min(255, accent_rgb[0] + wave), max(40, accent_rgb[1] + wave // 2), accent_rgb[2])
                elif accent_mode == "chevrons":
                    stripe = ((x + ly) // 14) % 2 == 0
                    base = accent_rgb if stripe else (238, 246, 246)
                else:
                    hi = 16 if 24 <= ly <= 38 else 0
                    base = (accent_rgb[0] + hi, accent_rgb[1] + hi, accent_rgb[2] + hi)
                c = (clamp_u8(base[0] + n // 2), clamp_u8(base[1] + n // 2), clamp_u8(base[2] + n // 2), 255)
            elif band == 2:
                # Band 2: Curved cast-steel armor panels + AO seams + rivets + subtle edge wear
                seam = (x % 64 < 3) or (ly < 3) or (ly > 60)
                edge_wear = (x % 64 in (3, 4, 61)) or (ly in (3, 59))
                rivet = ((ly in (9, 54)) and (x % 16 in (7, 8)))
                if seam:
                    base = (hull_rgb[0] * 0.48, hull_rgb[1] * 0.48, hull_rgb[2] * 0.52)
                elif edge_wear:
                    base = (min(255, hull_rgb[0] * 1.28 + 24), min(255, hull_rgb[1] * 1.28 + 24), min(255, hull_rgb[2] * 1.28 + 24))
                elif rivet:
                    base = (min(255, hull_rgb[0] + 45), min(255, hull_rgb[1] + 45), min(255, hull_rgb[2] + 48))
                else:
                    grad = int(14 * math.sin((ly / 63.0) * math.pi))
                    base = (hull_rgb[0] + grad, hull_rgb[1] + grad, hull_rgb[2] + grad)
                c = (clamp_u8(base[0] + n), clamp_u8(base[1] + n), clamp_u8(base[2] + n), 255)
            else:
                # Band 3: Curved Nose-Art Callsign Plate with hazard top/bottom border
                if ly < 8 or ly >= 56:
                    hz = ((x + ly) // 10) % 2 == 0
                    base = (242, 192, 28) if hz else (24, 26, 30)
                else:
                    base = (22 + hull_rgb[0] * 0.16, 26 + hull_rgb[1] * 0.16, 32 + hull_rgb[2] * 0.18)
                c = (clamp_u8(base[0] + n // 2), clamp_u8(base[1] + n // 2), clamp_u8(base[2] + n // 2), 255)
            # stb_image loads PNG row 0 directly into V=0.0, so row y_gl maps 1:1 to OpenGL V=0..1!
            i = (y_gl * w + x) * 4
            buf[i : i + 4] = bytes(c)

    # Stamp crisp callsign centered in Band 3 (y_gl = 192..255, center = 224, flip_y=True so +Y up = +V)
    scale = 4 if len(callsign) <= 6 else 3
    draw_bitmap_text(buf, w, h, callsign, w // 2, 224, scale, text_rgb, flip_y=True)
    write_png_topdown(path, w, h, buf)


def paint_bar_trim_sheet(path: Path):
    """256x256 4-band Bar & Station trim sheet: 0=Ribbed Bulkhead, 1=Chrome/Brass, 2=Mahogany, 3=Tufted Red Vinyl."""
    w, h = 256, 256
    buf = bytearray(w * h * 4)
    for y_gl in range(h):
        band = y_gl // 64
        ly = y_gl % 64
        for x in range(w):
            n = ((x * 13 + y_gl * 29) % 13) - 6
            if band == 0:
                # Warm industrial ribbed bulkhead steel
                rib = -14 if (x % 32 < 3 or ly < 3) else (10 if (x % 32 == 4) else 0)
                riv = 28 if (ly in (8, 55) and (x % 16 == 8)) else 0
                c = (clamp_u8(84 + rib + riv + n), clamp_u8(78 + rib + riv + n), clamp_u8(74 + rib + riv + n), 255)
            elif band == 1:
                # Gleaming brushed chrome & warm brass band
                spec = int(38 * math.sin((ly / 63.0) * math.pi))
                is_brass = ly >= 36
                base = (196 + spec, 156 + spec, 78 + spec // 2) if is_brass else (182 + spec, 190 + spec, 202 + spec)
                c = (clamp_u8(base[0] + n // 2), clamp_u8(base[1] + n // 2), clamp_u8(base[2] + n // 2), 255)
            elif band == 2:
                # Rich polished mahogany wood grain
                grain = int(16 * math.sin(x * 0.09 + math.sin(ly * 0.25) * 2.5))
                sheen = 22 if 26 <= ly <= 36 else 0
                c = (clamp_u8(126 + grain + sheen + n // 2), clamp_u8(52 + grain // 2 + sheen // 2), clamp_u8(30 + grain // 3 + sheen // 3), 255)
            else:
                # Tufted crimson diner vinyl leather
                dx = (x % 32) - 16
                dy = (ly % 32) - 16
                d = math.sqrt(dx * dx + dy * dy)
                tuft = -36 if d < 3.2 else int(16 * min(1.0, d / 16.0))
                c = (clamp_u8(152 + tuft + n // 2), clamp_u8(28 + tuft // 3), clamp_u8(34 + tuft // 3), 255)
            i = (y_gl * w + x) * 4
            buf[i : i + 4] = bytes(c)
    write_png_topdown(path, w, h, buf)


def paint_cockpit_trim_sheet(path: Path):
    """256x256 Cockpit trim sheet: 0=Cast Iron Struts, 1=Brass Quadrant, 2=Nixie/CRT Dials, 3=J.E.N.S. Hazard Nuke."""
    w, h = 256, 256
    buf = bytearray(w * h * 4)
    for y_gl in range(h):
        band = y_gl // 64
        ly = y_gl % 64
        for x in range(w):
            n = ((x * 19 + y_gl * 11) % 11) - 5
            if band == 0:
                riv = 24 if (x % 24 == 12 and ly in (10, 52)) else 0
                c = (clamp_u8(42 + riv + n), clamp_u8(46 + riv + n), clamp_u8(54 + riv + n), 255)
            elif band == 1:
                tick = 45 if (ly % 12 == 6 and 96 < x < 160) else 0
                c = (clamp_u8(168 + tick + n), clamp_u8(128 + tick + n), clamp_u8(54 + tick // 2), 255)
            elif band == 2:
                # 3 glowing analog dials + CRT scope
                slot = x // 64
                dx, dy = (x % 64) - 32, ly - 32
                r = math.sqrt(dx * dx + dy * dy)
                if slot < 3:
                    if 24 <= r <= 28:
                        c = (150, 130, 80, 255)
                    elif r < 24:
                        needle = abs(dx * 0.7 + dy * 0.7) < 2.2 and dy < 4
                        col_d = (56, 242, 184, 255) if slot == 2 else (255, 176, 32, 255)
                        c = col_d if (needle or (19 < r < 22 and (x + ly) % 5 == 0)) else (14, 28, 24, 255)
                    else:
                        c = (32, 36, 42, 255)
                else:
                    grid = (x % 8 == 0) or (ly % 8 == 0)
                    c = (28, 128, 96, 255) if grid else (10, 32, 24, 255)
            else:
                hz = ((x + ly) // 12) % 2 == 0
                c = (242, 188, 24, 255) if hz else (26, 26, 30, 255)
            i = (y_gl * w + x) * 4
            buf[i : i + 4] = bytes(c)
    write_png_topdown(path, w, h, buf)


def paint_neon_sign(path: Path, text: str, subtext: str, tube_rgb, bg_rgb=(26, 20, 18)):
    w, h = 256, 96
    buf = bytearray(w * h * 4)
    for y in range(h):
        for x in range(w):
            border = x < 5 or x >= w - 5 or y < 5 or y >= h - 5
            brass = 5 <= x < 8 or w - 8 <= x < w - 5 or 5 <= y < 8 or h - 8 <= y < h - 5
            if border:
                c = (36, 30, 26, 255)
            elif brass:
                c = (186, 142, 68, 255)
            else:
                glow = max(0.0, 1.0 - math.hypot((x - w * 0.5) / (w * 0.48), (y - h * 0.5) / (h * 0.48)))
                c = (
                    clamp_u8(bg_rgb[0] + tube_rgb[0] * 0.25 * glow),
                    clamp_u8(bg_rgb[1] + tube_rgb[1] * 0.25 * glow),
                    clamp_u8(bg_rgb[2] + tube_rgb[2] * 0.25 * glow),
                    255,
                )
            i = (y * w + x) * 4
            buf[i : i + 4] = bytes(c)
    draw_bitmap_text(buf, w, h, text, w // 2, 36 if subtext else h // 2, 4, (255, 248, 230, 255), shadow=(tube_rgb[0], tube_rgb[1], tube_rgb[2], 255))
    if subtext:
        draw_bitmap_text(buf, w, h, subtext, w // 2, 72, 2, (tube_rgb[0], tube_rgb[1], tube_rgb[2], 255), shadow=(18, 12, 12, 255))
    # Flip rows for OpenGL box UVs
    flipped = bytearray(w * h * 4)
    for y in range(h):
        flipped[y * w * 4 : (y + 1) * w * 4] = buf[(h - 1 - y) * w * 4 : (h - y) * w * 4]
    write_png_topdown(path, w, h, flipped)


# ---------------------------------------------------------------------------
# Sculpted .OBJ Mesh Builders (Mechs, Bar, Ships, Cockpit, Warheads)
# ---------------------------------------------------------------------------
def build_shared_leg_meshes():
    # 1. Rounded Knight / Command Leg (XRAY, FOENX)
    pelvis = ObjBuilder()
    pelvis.add_superellipsoid((0.0, 0.0, 0.0), (1.75, 0.68, 1.25), 0.75, 0.75, 8, 14, band=0)
    pelvis.add_superellipsoid((0.0, -0.15, -0.85), (0.65, 0.72, 0.55), 0.7, 0.7, 8, 12, band=1)
    pelvis.save(MESH_DIR / "mech_pelvis_round.obj")

    thigh = ObjBuilder()
    thigh.add_superellipsoid((0.0, 0.0, 0.0), (0.62, 0.55, 0.62), 0.95, 0.95, 8, 12, band=0)  # Hip ball joint
    thigh.add_superellipsoid((0.0, -1.30, 0.0), (0.68, 1.35, 0.76), 0.72, 0.80, 10, 14, band=2, taper_y=0.15)
    thigh.save(MESH_DIR / "leg_knight_thigh.obj")

    shin = ObjBuilder()
    shin.add_superellipsoid((0.0, 0.0, 0.1), (0.60, 0.56, 0.68), 0.85, 0.85, 8, 12, band=1)  # Knee guard dome
    shin.add_lathe((0.0, -2.25, 0.0), [(0.42, 2.15), (0.72, 1.35), (0.82, 0.45), (0.58, 0.0)], slices=14, band=2)
    shin.add_superellipsoid((0.0, -2.35, -0.32), (0.88, 0.42, 1.28), 0.68, 0.78, 8, 14, band=1)  # Rounded boot
    shin.save(MESH_DIR / "leg_knight_shin.obj")

    # 2. Bulbous Elephantine Siege Leg (C6P, BLOODMAKER, Dreadnought)
    s_thigh = ObjBuilder()
    s_thigh.add_superellipsoid((0.0, -1.20, 0.0), (0.86, 1.35, 0.92), 0.85, 0.88, 10, 14, band=2)
    s_thigh.save(MESH_DIR / "leg_siege_thigh.obj")

    s_shin = ObjBuilder()
    s_shin.add_lathe((0.0, -2.30, 0.0), [(0.65, 2.2), (1.02, 1.25), (1.12, 0.35), (0.95, 0.0)], slices=14, band=2)
    s_shin.add_superellipsoid((0.0, -2.38, -0.25), (1.12, 0.46, 1.42), 0.65, 0.75, 8, 14, band=0)
    s_shin.save(MESH_DIR / "leg_siege_shin.obj")

    # 3. Reverse-Jointed Digitigrade ("Chicken-Walker") Sprinter Leg (DRDOOM, Enemy Saucer)
    d_thigh = ObjBuilder()
    d_thigh.add_tube([(0.0, 0.0, 0.0), (0.0, -1.05, -0.55), (0.0, -2.05, 0.65)], [0.56, 0.64, 0.46], sides=12, band=2)
    d_thigh.add_superellipsoid((0.0, -2.05, 0.65), (0.52, 0.52, 0.52), 0.95, 0.95, 8, 12, band=0)
    d_thigh.save(MESH_DIR / "leg_digit_thigh.obj")

    d_shin = ObjBuilder()
    d_shin.add_tube([(0.0, 0.0, 0.65), (0.0, -1.35, 0.05), (0.0, -2.35, -0.25)], [0.44, 0.36, 0.32], sides=12, band=0)
    # Three-talon stabilizer foot
    d_shin.add_superellipsoid((-0.42, -2.42, -0.55), (0.24, 0.22, 0.72), 0.7, 0.8, 6, 10, band=1, rot=(0, 14, 0))
    d_shin.add_superellipsoid((0.42, -2.42, -0.55), (0.24, 0.22, 0.72), 0.7, 0.8, 6, 10, band=1, rot=(0, -14, 0))
    d_shin.add_superellipsoid((0.0, -2.42, 0.35), (0.24, 0.22, 0.55), 0.7, 0.8, 6, 10, band=1)
    d_shin.save(MESH_DIR / "leg_digit_shin.obj")


def build_five_coreunit_torsos_and_arms():
    # 1. XRAY — Heroic Curved Command Knight Torso + Samurai Dome + Arched Pauldrons
    xray = ObjBuilder()
    xray.add_lathe((0.0, -2.1, 0.0), [(1.15, 0.0), (1.35, 0.65), (1.55, 1.15)], slices=14, band=0)  # Ribbed waist
    xray.add_superellipsoid((0.0, 0.25, 0.0), (2.25, 1.85, 1.72), 0.76, 0.82, 12, 18, band=2, taper_y=-0.12, front_callsign=True)
    # Arched Knight Pauldrons (left & right)
    for sx in (-1.0, 1.0):
        xray.add_superellipsoid((sx * 2.45, 0.95, 0.0), (0.98, 1.05, 1.32), 0.75, 0.85, 9, 14, band=2, rot=(0, 0, sx * -18))
        xray.add_superellipsoid((sx * 2.48, 0.88, 0.0), (1.04, 0.24, 1.38), 0.7, 0.8, 6, 12, band=1, rot=(0, 0, sx * -18))
    # Rounded Samurai Dome Head + Brass V-Crest
    xray.add_superellipsoid((0.0, 2.55, -0.15), (1.05, 0.88, 1.08), 0.88, 0.90, 10, 16, band=2)
    xray.add_tube([(-0.95, 3.35, -0.55), (0.0, 2.85, -0.95), (0.95, 3.35, -0.55)], [0.08, 0.16, 0.08], sides=8, band=1)
    xray.save(MESH_DIR / "torso_xray.obj")

    # 2. C6P — Bulbous Ma.K Walking Siege Egg + Twin Checkered Dorsal Nuke Warheads!
    c6p = ObjBuilder()
    c6p.add_superellipsoid((0.0, 0.55, 0.0), (2.55, 2.85, 2.28), 0.92, 0.94, 14, 20, band=2, taper_y=0.14, front_callsign=True)
    c6p.add_lathe((0.0, 1.55, -1.65), [(0.0, 0.0), (1.05, 0.05), (1.12, 0.35), (0.88, 0.55)], slices=16, band=0, rot=(90, 0, 0))
    # Twin Fat Finned Dorsal Atomic Warheads (Band 1 = Yellow-Black Checkers!)
    for sx in (-1.35, 1.35):
        c6p.add_lathe((sx, 2.35, 0.85), [(0.0, 2.55), (0.48, 2.15), (0.68, 1.35), (0.62, 0.35), (0.42, 0.0), (0.0, 0.0)], slices=14, band=1, rot=(-16, 0, sx * -8))
    c6p.save(MESH_DIR / "torso_c6p.obj")

    # 3. DRDOOM — Sleek Helicopter/Fighter Teardrop Fuselage + Twin Dorsal Jump-Jet Nacelles
    drd = ObjBuilder()
    drd.add_lathe((0.0, -2.0, 0.0), [(0.88, 0.0), (1.02, 0.8), (1.15, 1.35)], slices=12, band=0)
    drd.add_superellipsoid((0.0, 0.45, -0.25), (1.85, 1.72, 2.75), 0.88, 0.90, 12, 18, band=2, taper_y=0.18, front_callsign=True)
    for sx in (-1.35, 1.35):
        drd.add_lathe((sx, -0.15, 1.05), [(0.52, 0.0), (0.68, 0.65), (0.64, 2.65), (0.32, 3.15), (0.0, 3.25)], slices=12, band=1, rot=(12, 0, 0))
    drd.save(MESH_DIR / "torso_drdoom.obj")

    # 4. BLOODMAKER — Hunched Foundry Boiler Hull + Roll-Cage + 4 Helical Copper Cryo-Coils!
    bld = ObjBuilder()
    bld.add_superellipsoid((0.0, 0.35, 0.05), (2.52, 2.25, 2.10), 0.78, 0.84, 12, 18, band=2, front_callsign=True)
    # Overhead Tubular Roll-Cage Bars
    bld.add_tube([(-1.15, 1.65, -1.1), (-1.05, 2.85, -0.6), (1.05, 2.85, -0.6), (1.15, 1.65, -1.1)], 0.13, sides=8, band=0)
    bld.add_tube([(-1.15, 1.65, 0.8), (-1.05, 2.85, 0.5), (1.05, 2.85, 0.5), (1.15, 1.65, 0.8)], 0.13, sides=8, band=0)
    # 4 Glowing Copper Radiator Stacks on Hunchback (Band 1 = Glowing Copper Coils!)
    for ix, sx in enumerate((-1.35, -0.46, 0.46, 1.35)):
        bld.add_lathe((sx, 2.05, 0.85), [(0.34, 0.0), (0.42, 0.4), (0.38, 1.55), (0.44, 1.75), (0.0, 1.82)], slices=12, band=1, rot=(-18, 0, (ix - 1.5) * -6))
    bld.save(MESH_DIR / "torso_bloodmaker.obj")

    # 5. FOENX — Smooth Ceramic Capsule Rescue Torso + Spherical Pauldrons
    fnx = ObjBuilder()
    fnx.add_superellipsoid((0.0, 0.55, 0.0), (1.92, 2.55, 1.82), 0.92, 0.92, 12, 18, band=2, front_callsign=True)
    for sx in (-1.0, 1.0):
        fnx.add_superellipsoid((sx * 2.15, 1.15, 0.0), (0.78, 0.82, 0.85), 0.95, 0.95, 8, 12, band=1)
    fnx.add_superellipsoid((0.0, 0.65, 1.55), (1.25, 1.65, 0.72), 0.80, 0.80, 8, 12, band=1)  # Medpack backpack
    fnx.save(MESH_DIR / "torso_foenx.obj")

    # 6. Hostile Corporate Saucer-Pod & Twin-Dome Dreadnought Torsos
    saucer = ObjBuilder()
    saucer.add_lathe((0.0, -0.35, 0.0), [(0.0, 0.0), (1.45, 0.25), (2.75, 0.95), (2.55, 1.55), (1.35, 2.15), (0.0, 2.35)], slices=18, band=2)
    saucer.add_superellipsoid((-1.55, 0.75, 1.45), (0.55, 0.95, 0.65), 0.85, 0.85, 8, 10, band=0)
    saucer.add_superellipsoid((1.55, 0.75, 1.45), (0.55, 0.95, 0.65), 0.85, 0.85, 8, 10, band=0)
    saucer.save(MESH_DIR / "torso_enemy_saucer.obj")

    dread = ObjBuilder()
    dread.add_superellipsoid((0.0, 0.45, 0.0), (2.65, 2.15, 2.15), 0.80, 0.82, 12, 16, band=2, front_callsign=True)
    for sx in (-1.95, 1.95):
        dread.add_superellipsoid((sx, 2.15, 0.15), (0.95, 0.95, 1.45), 0.82, 0.82, 8, 12, band=1)
    dread.save(MESH_DIR / "torso_enemy_dread.obj")

    # Weapon Arm Variants (Rotary Gatling, Articulated Claw, Slag-Saw, Plasma Flamer, Nano-Welder)
    rot = ObjBuilder()
    rot.add_superellipsoid((0.0, 0.15, 0.45), (0.68, 0.72, 1.05), 0.82, 0.82, 8, 12, band=2)
    rot.add_superellipsoid((0.0, -0.58, 0.35), (0.55, 0.55, 0.65), 0.90, 0.90, 8, 12, band=1)  # Ammo drum
    for b in range(6):
        ang = b * (2.0 * math.pi / 6.0)
        bx, by = math.cos(ang) * 0.28, math.sin(ang) * 0.28
        rot.add_tube([(bx, by, -0.35), (bx, by, -2.55)], 0.09, sides=6, band=0)
    rot.add_lathe((0.0, 0.0, -1.95), [(0.42, 0.0), (0.42, 0.25)], slices=12, band=1, rot=(90, 0, 0))
    rot.save(MESH_DIR / "arm_rotary_gatling.obj")

    claw = ObjBuilder()
    claw.add_superellipsoid((0.0, 0.05, 0.15), (0.66, 0.68, 1.35), 0.80, 0.82, 8, 12, band=2)
    claw.add_tube([(0.0, 0.22, -1.0), (0.0, 0.34, -1.85), (0.0, 0.08, -2.35)], [0.22, 0.18, 0.08], sides=8, band=1)
    claw.add_tube([(-0.24, -0.22, -1.0), (-0.26, -0.32, -1.85), (-0.12, -0.08, -2.30)], [0.18, 0.15, 0.07], sides=8, band=1)
    claw.add_tube([(0.24, -0.22, -1.0), (0.26, -0.32, -1.85), (0.12, -0.08, -2.30)], [0.18, 0.15, 0.07], sides=8, band=1)
    claw.save(MESH_DIR / "arm_claw_pod.obj")

    saw = ObjBuilder()
    saw.add_superellipsoid((0.0, 0.05, 0.20), (0.72, 0.72, 1.25), 0.80, 0.80, 8, 12, band=2)
    # Circular industrial buzz-saw disc in YZ plane
    saw.add_lathe((0.0, 0.0, -1.65), [(0.0, -0.10), (1.05, -0.08), (1.12, 0.0), (1.05, 0.08), (0.0, 0.10)], slices=18, band=1, rot=(0, 0, 90))
    saw.save(MESH_DIR / "arm_slag_saw.obj")

    weld = ObjBuilder()
    weld.add_superellipsoid((0.0, 0.05, 0.20), (0.58, 0.62, 1.15), 0.88, 0.88, 8, 12, band=2)
    weld.add_lathe((0.0, 0.0, -0.75), [(0.42, 0.0), (0.22, 0.95), (0.34, 1.15), (0.12, 1.85), (0.0, 1.95)], slices=12, band=1, rot=(-90, 0, 0))
    weld.save(MESH_DIR / "arm_nano_welder.obj")

    # Finned Ballistic J.E.N.S. Atomic Mini-Nuke Warhead!
    nuke = ObjBuilder()
    nuke.add_lathe((0.0, 0.0, 0.0), [(0.0, -1.15), (0.38, -0.85), (0.52, -0.15), (0.44, 0.65), (0.24, 1.05), (0.0, 1.10)], slices=14, band=1, rot=(90, 0, 0))
    for k in range(4):
        ang = k * 90.0
        nuke.add_superellipsoid(rot_xyz((0.55, 0.0, 0.82), 0, 0, ang), rot_xyz((0.36, 0.06, 0.35), 0, 0, ang) if k % 2 == 0 else (0.06, 0.36, 0.35), 0.65, 0.65, 4, 8, band=0)
    nuke.save(MESH_DIR / "proj_mini_nuke.obj")


def build_rusty_reactor_bar_and_cockpit_meshes():
    # 1. Curved Ribbed Octagonal Space Station Bulkhead Arch + Brass Overhead Pipes
    arch = ObjBuilder()
    pts = []
    for i in range(11):
        ang = math.pi * (i / 10.0)
        pts.append((-math.cos(ang) * 10.4, math.sin(ang) * 3.2 + 2.8, 0.0))
    arch.add_tube([( -10.4, 0.0, 0.0)] + pts + [(10.4, 0.0, 0.0)], 0.48, sides=8, band=0, cap=False)
    for px in (-2.4, -1.6, 1.6, 2.4):
        arch.add_tube([(px, 5.55, -2.8), (px, 5.55, 2.8)], 0.14, sides=8, band=1, cap=False)
    arch.save(MESH_DIR / "station_rib_arch.obj")

    # 2. Sweeping L-Curved Mahogany & Chrome Bar Counter
    bar = ObjBuilder()
    path = [(-8.5, 0.0, -2.5), (-4.2, 0.0, -2.5), (-2.4, 0.0, -3.1), (-1.8, 0.0, -4.9), (-1.8, 0.0, -9.2)]
    # Curved front base body (Band 0 steel + Band 2 mahogany top + Band 1 chrome bullnose & footrail)
    bar.add_tube([(x, 0.52, z) for (x, _, z) in path], 0.62, sides=10, band=0)
    bar.add_tube([(x, 1.06, z) for (x, _, z) in path], 0.74, sides=10, band=2)
    bar.add_tube([(x + 0.55, 1.08, z + 0.45) for (x, _, z) in path], 0.11, sides=8, band=1)
    bar.add_tube([(x + 0.62, 0.20, z + 0.52) for (x, _, z) in path], 0.06, sides=8, band=1)
    # Twin chrome beer / reactor-coolant draft tower
    bar.add_lathe((-2.5, 1.12, -3.6), [(0.18, 0.0), (0.16, 0.52), (0.24, 0.60), (0.0, 0.64)], slices=12, band=1)
    bar.save(MESH_DIR / "bar_counter_curved.obj")

    # 3. Round Tufted Red-Vinyl Swivel Barstool on Chrome Pedestal
    stool = ObjBuilder()
    stool.add_lathe((0.0, 0.0, 0.0), [(0.34, 0.0), (0.30, 0.06), (0.08, 0.14), (0.07, 0.66), (0.32, 0.70)], slices=14, band=1)
    stool.add_tube([(math.cos(a * math.pi / 6) * 0.24, 0.28, math.sin(a * math.pi / 6) * 0.24) for a in range(13)], 0.03, sides=6, band=1, cap=False)
    stool.add_lathe((0.0, 0.68, 0.0), [(0.36, 0.0), (0.40, 0.08), (0.37, 0.18), (0.0, 0.21)], slices=16, band=3)
    stool.save(MESH_DIR / "barstool_round.obj")

    # 4. Cozy Curved Padded Diner Booth + Rounded Pedestal Table
    booth = ObjBuilder()
    for sz in (-1.15, 1.15):
        booth.add_superellipsoid((0.0, 0.26, sz), (1.35, 0.26, 0.42), 0.65, 0.65, 6, 12, band=3)
        booth.add_superellipsoid((0.0, 0.68, sz + (0.28 if sz > 0 else -0.28)), (1.35, 0.48, 0.18), 0.70, 0.70, 6, 12, band=3)
    booth.add_lathe((0.0, 0.0, 0.0), [(0.32, 0.0), (0.09, 0.10), (0.09, 0.72)], slices=10, band=1)
    booth.add_superellipsoid((0.0, 0.76, 0.0), (1.15, 0.07, 0.68), 0.72, 0.72, 6, 14, band=2)
    booth.save(MESH_DIR / "diner_booth.obj")

    # 5. Sculpted Glass Bottle Trio (for backlit emerald/ruby/amber shelves!)
    btl = ObjBuilder()
    for ox, h_s in ((-0.28, 1.0), (0.0, 1.18), (0.28, 0.92)):
        btl.add_lathe((ox, 0.0, 0.0), [(0.0, 0.0), (0.11, 0.0), (0.12, 0.34 * h_s), (0.05, 0.46 * h_s), (0.05, 0.62 * h_s), (0.06, 0.65 * h_s), (0.0, 0.65 * h_s)], slices=10, band=1)
    btl.save(MESH_DIR / "bottle_trio.obj")

    # 6. Industrial 4-Blade Ceiling Vent Fan
    fan = ObjBuilder()
    fan.add_lathe((0.0, 0.0, 0.0), [(0.0, -0.12), (0.32, -0.10), (0.35, 0.10), (0.0, 0.12)], slices=12, band=0)
    for k in range(4):
        ang = k * 90.0
        fan.add_superellipsoid(rot_xyz((1.05, 0.0, 0.0), 0, ang, 0), rot_xyz((0.88, 0.04, 0.24), 16, ang, 0), 0.7, 0.7, 4, 8, band=1)
    fan.save(MESH_DIR / "ceiling_fan.obj")

    # 7. Round Hazard-Striped Iris Airlock Frame
    iris = ObjBuilder()
    ring_pts = [(0.0, 1.85 + math.sin(a * math.pi / 8) * 1.75, math.cos(a * math.pi / 8) * 1.75) for a in range(17)]
    iris.add_tube(ring_pts, 0.34, sides=8, band=3, cap=False)  # Band 3 on cockpit_trim = Yellow-Black Hazard Stripes!
    iris.add_lathe((0.0, 1.85, 0.0), [(0.0, -0.12), (1.52, -0.10), (1.52, 0.10), (0.0, 0.12)], slices=16, band=0, rot=(0, 0, 90))
    iris.save(MESH_DIR / "iris_airlock.obj")

    # 8. Sculpted 1st-Person Mech Cockpit Canopy Struts, Curved Dash, Brass Throttle & Hinged Nuke Cover!
    cp = ObjBuilder()
    # Curved left, right & overhead arched steel canopy roll-bars
    cp.add_tube([(-1.75, 0.55, -0.85), (-1.52, 1.65, -1.82), (-0.75, 2.68, -1.88), (0.75, 2.68, -1.88), (1.52, 1.65, -1.82), (1.75, 0.55, -0.85)], 0.11, sides=8, band=0)
    cp.add_tube([(-0.62, 0.95, -1.78), (-0.42, 2.66, -1.86)], 0.07, sides=6, band=0)
    cp.add_tube([(0.62, 0.95, -1.78), (0.42, 2.66, -1.86)], 0.07, sides=6, band=0)
    # Curved wrap-around instrument dashboard cowling + glowing gauge panel (Band 2 = Dials + CRT!)
    cp.add_superellipsoid((0.0, 0.62, -1.58), (1.85, 0.46, 0.52), 0.72, 0.78, 8, 16, band=0)
    cp.add_superellipsoid((0.0, 0.96, -1.48), (0.92, 0.28, 0.24), 0.70, 0.70, 6, 12, band=2)
    # Left Brass Throttle Quadrant Drum + Right Guarded Nuke Box Base
    cp.add_lathe((-1.22, 0.85, -1.32), [(0.26, -0.18), (0.28, 0.18)], slices=14, band=1, rot=(0, 0, 90))
    cp.add_superellipsoid((1.22, 0.86, -1.32), (0.34, 0.18, 0.34), 0.65, 0.65, 6, 10, band=3)
    cp.save(MESH_DIR / "cockpit_shell.obj")

    lever = ObjBuilder()
    lever.add_tube([(0.0, 0.0, 0.0), (0.0, 0.42, -0.06)], 0.045, sides=8, band=1)
    lever.add_superellipsoid((0.0, 0.44, -0.06), (0.16, 0.08, 0.08), 0.85, 0.85, 6, 10, band=1)
    lever.save(MESH_DIR / "cockpit_throttle_lever.obj")

    # 9. Aerodynamic Orbital Shuttle & Spheroid Union Dropship
    shuttle = ObjBuilder()
    shuttle.add_superellipsoid((0.0, 0.2, 0.0), (2.35, 1.45, 4.45), 0.85, 0.88, 12, 18, band=2, taper_y=0.18)
    for sx in (-1.0, 1.0):
        shuttle.add_superellipsoid((sx * 2.85, -0.15, 0.65), (1.45, 0.18, 1.65), 0.70, 0.75, 6, 10, band=1, rot=(0, 0, sx * -10))
        shuttle.add_lathe((sx * 1.45, 0.15, 4.15), [(0.55, 0.0), (0.68, 0.65), (0.42, 0.95)], slices=12, band=0, rot=(90, 0, 0))
    shuttle.save(MESH_DIR / "shuttle_sleek.obj")

    dropship = ObjBuilder()
    dropship.add_lathe((0.0, 0.0, 0.0), [(0.0, 0.2), (6.8, 0.6), (8.6, 4.2), (8.2, 8.8), (5.4, 12.2), (2.2, 13.6), (0.0, 13.8)], slices=20, band=2)
    for k in range(4):
        ang = 45.0 + k * 90.0
        dropship.add_superellipsoid(rot_xyz((7.6, 1.6, 0.0), 0, ang, 0), rot_xyz((1.4, 2.2, 1.2), 0, ang, -18), 0.75, 0.75, 6, 10, band=0)
    dropship.save(MESH_DIR / "dropship_union.obj")

    orrery = ObjBuilder()
    orrery.add_tube([(math.cos(a * math.pi / 12) * 3.2, math.sin(a * math.pi / 12) * 0.9, math.sin(a * math.pi / 12) * 3.0) for a in range(25)], 0.07, sides=6, band=1, cap=False)
    orrery.add_tube([(math.cos(a * math.pi / 12) * 2.2, -math.sin(a * math.pi / 12) * 0.8, math.sin(a * math.pi / 12) * 2.2) for a in range(25)], 0.06, sides=6, band=1, cap=False)
    orrery.save(MESH_DIR / "orrery_rings.obj")


def main():
    MESH_DIR.mkdir(parents=True, exist_ok=True)
    TEX_DIR.mkdir(parents=True, exist_ok=True)

    # 1. Paint UV Trim Sheets & Neon Signs
    paint_mech_trim_sheet(TEX_DIR / "hull_xray.png",       "XRAY",       (46, 86, 156),  (228, 178, 52), "solid")
    paint_mech_trim_sheet(TEX_DIR / "hull_c6p.png",        "C6P",        (164, 72, 44),  (242, 194, 28), "checkers", (255, 236, 120, 255))
    paint_mech_trim_sheet(TEX_DIR / "hull_drdoom.png",     "DRDOOM",     (48, 114, 66),  (74, 88, 96),   "solid",    (185, 255, 205, 255))
    paint_mech_trim_sheet(TEX_DIR / "hull_bloodmaker.png", "BLOODMAKER", (158, 38, 44),  (238, 126, 42), "coils")
    paint_mech_trim_sheet(TEX_DIR / "hull_foenx.png",      "FOENX",      (226, 234, 236),(42, 168, 162), "chevrons", (245, 255, 252, 255))
    paint_mech_trim_sheet(TEX_DIR / "hull_corp.png",       "CORP-SEC",   (86, 92, 104),  (212, 54, 48),  "solid",    (255, 195, 185, 255))
    paint_bar_trim_sheet(TEX_DIR / "bar_trim.png")
    paint_cockpit_trim_sheet(TEX_DIR / "cockpit_trim.png")
    paint_neon_sign(TEX_DIR / "neon_jens.png", "J.E.N.S.", "COLD FUSION ON TAP", (255, 168, 36))
    paint_neon_sign(TEX_DIR / "neon_nonukes.png", "NO NUKES", "INDOORS!", (255, 68, 56))

    # 2. Build All Sculpted .OBJ Meshes
    build_shared_leg_meshes()
    build_five_coreunit_torsos_and_arms()
    build_rusty_reactor_bar_and_cockpit_meshes()

    objs = sorted(MESH_DIR.glob("*.obj"))
    texs = sorted(TEX_DIR.glob("*.png"))
    print(f"Built {len(objs)} sculpted .obj meshes and {len(texs)} PNG textures in game/assets/.")
    for p in objs:
        vc = sum(1 for ln in p.read_text(encoding="utf-8").splitlines() if ln.startswith("v "))
        print(f"  - {p.name:<28s} {vc:4d} verts")


if __name__ == "__main__":
    main()
