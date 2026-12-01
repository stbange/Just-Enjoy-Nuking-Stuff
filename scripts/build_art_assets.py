#!/usr/bin/env python3
"""Deterministic Heavy Metal Hard-Surface 3D .obj sculptor & 256x256 albedo/normal painter (CC BY 4.0)."""

from __future__ import annotations

import math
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
    """Compact .obj builder guaranteeing <4000 verts & crisp flat/hard-surface + curved geometry."""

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

    def add_flat_tri(self, p0, p1, p2, band=2, uvs=None, out_hint=None):
        fn = v_cross(v_sub(p1, p0), v_sub(p2, p0))
        if v_dot(fn, fn) < 1e-11:
            return
        fn = v_norm(fn)
        if out_hint is not None and v_dot(fn, out_hint) < 0.0:
            p1, p2 = p2, p1
            fn = v_mul(fn, -1.0)
            if uvs:
                uvs = (uvs[0], uvs[2], uvs[1])
        u = uvs or ((0.1, self.band_v(band, 0.1)), (0.9, self.band_v(band, 0.1)), (0.5, self.band_v(band, 0.9)))
        a = self.add_v(p0, u[0], fn)
        b = self.add_v(p1, u[1], fn)
        c = self.add_v(p2, u[2], fn)
        self.faces.append((a, b, c))

    def add_flat_quad(self, p0, p1, p2, p3, band=2, uvs=None, out_hint=None):
        fn = v_cross(v_sub(p1, p0), v_sub(p2, p0))
        if v_dot(fn, fn) < 1e-11:
            fn = v_cross(v_sub(p2, p0), v_sub(p3, p0))
        if v_dot(fn, fn) < 1e-11:
            return
        fn = v_norm(fn)
        if out_hint is not None and v_dot(fn, out_hint) < 0.0:
            p1, p3 = p3, p1
            fn = v_mul(fn, -1.0)
            if uvs:
                uvs = (uvs[0], uvs[3], uvs[2], uvs[1])
        v0, v1 = self.band_v(band, 0.05), self.band_v(band, 0.95)
        u = uvs or ((0.06, v0), (0.94, v0), (0.94, v1), (0.06, v1))
        a = self.add_v(p0, u[0], fn)
        b = self.add_v(p1, u[1], fn)
        c = self.add_v(p2, u[2], fn)
        d = self.add_v(p3, u[3], fn)
        self.faces.append((a, b, c))
        self.faces.append((a, c, d))

    def add_slab(
        self,
        center=(0.0, 0.0, 0.0),
        half=(1.0, 1.0, 1.0),
        band=2,
        rot=(0.0, 0.0, 0.0),
        top_scale=(1.0, 1.0),
        bot_scale=(1.0, 1.0),
        top_shift=(0.0, 0.0),
        front_band=None,
        back_band=None,
        bevel=0.0,
    ):
        """Hard-surface flat-shaded tapered armor slab / sloped glacis / wedge with crisp edges."""
        hx, hy, hz = half
        if bevel > 0.0:
            # Build 3-tier chamfered armor slab (bottom bevel, mid wall, top bevel)
            b = min(bevel, hx * 0.4, hy * 0.4, hz * 0.4)
            tiers = [
                (-hy, (hx - b) * bot_scale[0], (hz - b) * bot_scale[1], (0.0, 0.0)),
                (-hy + b, hx * bot_scale[0], hz * bot_scale[1], (top_shift[0] * 0.15, top_shift[1] * 0.15)),
                (hy - b, hx * top_scale[0], hz * top_scale[1], (top_shift[0] * 0.85, top_shift[1] * 0.85)),
                (hy, (hx - b) * top_scale[0], (hz - b) * top_scale[1], top_shift),
            ]
        else:
            tiers = [
                (-hy, hx * bot_scale[0], hz * bot_scale[1], (0.0, 0.0)),
                (hy, hx * top_scale[0], hz * top_scale[1], top_shift),
            ]

        def xform(pt):
            return v_add(center, rot_xyz(pt, rot[0], rot[1], rot[2]))

        rings = []
        for ty, rx, rz, (sx, sz) in tiers:
            # CCW looking down from +Y: (-x,-z), (x,-z), (x,z), (-x,z)
            rings.append([
                xform((-rx + sx, ty, -rz + sz)),
                xform((rx + sx, ty, -rz + sz)),
                xform((rx + sx, ty, rz + sz)),
                xform((-rx + sx, ty, rz + sz)),
            ])
        ctr = xform((0.0, 0.0, 0.0))
        mid_tier = len(rings) // 2 - 1
        for t in range(len(rings) - 1):
            r0, r1 = rings[t], rings[t + 1]
            for s in range(4):
                sn = (s + 1) % 4
                p0, p1, p2, p3 = r0[s], r0[sn], r1[sn], r1[s]
                fc = v_mul(v_add(v_add(p0, p1), v_add(p2, p3)), 0.25)
                fb = band
                uvs = None
                if t == mid_tier and s == 0 and front_band is not None:
                    fb = front_band
                    v0, v1 = self.band_v(fb, 0.06), self.band_v(fb, 0.94)
                    # Front face (-Z): p0=(-x,-z) is viewer's right, p1=(+x,-z) is viewer's left -> flip U so text reads L->R!
                    uvs = ((0.94, v0), (0.06, v0), (0.06, v1), (0.94, v1))
                elif t == mid_tier and s == 2 and back_band is not None:
                    fb = back_band
                    v0, v1 = self.band_v(fb, 0.06), self.band_v(fb, 0.94)
                    uvs = ((0.94, v0), (0.06, v0), (0.06, v1), (0.94, v1))
                self.add_flat_quad(p0, p1, p2, p3, band=fb, uvs=uvs, out_hint=v_sub(fc, ctr))
        # Bottom & top caps
        rb, rt = rings[0], rings[-1]
        self.add_flat_quad(rb[0], rb[3], rb[2], rb[1], band=band, out_hint=v_sub(v_mul(v_add(rb[0], rb[2]), 0.5), ctr))
        self.add_flat_quad(rt[0], rt[1], rt[2], rt[3], band=band, out_hint=v_sub(v_mul(v_add(rt[0], rt[2]), 0.5), ctr))

    def add_faceted_cyl(self, center, r_bot, r_top, height, sides=6, band=0, rot=(0.0, 0.0, 0.0), cap=True):
        """Hard-edged hexagonal/octagonal prism for barrels, exhaust pipes, reactors & drums."""
        def xf(pt):
            return v_add(center, rot_xyz(pt, rot[0], rot[1], rot[2]))

        ctr = xf((0.0, height * 0.5, 0.0))
        b_pts, t_pts = [], []
        for s in range(sides):
            ang = (s / sides) * 2.0 * math.pi
            ca, sa = math.cos(ang), math.sin(ang)
            b_pts.append(xf((r_bot * ca, 0.0, r_bot * sa)))
            t_pts.append(xf((r_top * ca, height, r_top * sa)))
        for s in range(sides):
            sn = (s + 1) % sides
            fc = v_mul(v_add(v_add(b_pts[s], b_pts[sn]), v_add(t_pts[sn], t_pts[s])), 0.25)
            self.add_flat_quad(b_pts[s], b_pts[sn], t_pts[sn], t_pts[s], band=band, out_hint=v_sub(fc, ctr))
        if cap:
            bc = xf((0.0, 0.0, 0.0))
            tc = xf((0.0, height, 0.0))
            bn = rot_xyz((0.0, -1.0, 0.0), rot[0], rot[1], rot[2])
            tn = rot_xyz((0.0, 1.0, 0.0), rot[0], rot[1], rot[2])
            for s in range(sides):
                sn = (s + 1) % sides
                if r_bot > 1e-4:
                    self.add_flat_tri(bc, b_pts[sn], b_pts[s], band=band, out_hint=bn)
                if r_top > 1e-4:
                    self.add_flat_tri(tc, t_pts[s], t_pts[sn], band=band, out_hint=tn)

    def add_spike(self, base, tip, radius=0.18, sides=4, band=1):
        """Razor-sharp heavy metal armor spike / horn / toe-claw."""
        axis = v_sub(tip, base)
        if v_dot(axis, axis) < 1e-8:
            return
        tang = v_norm(axis)
        ref = (0.0, 1.0, 0.0) if abs(tang[1]) < 0.9 else (1.0, 0.0, 0.0)
        u_ax = v_norm(v_cross(tang, ref))
        v_ax = v_norm(v_cross(tang, u_ax))
        ring = []
        for s in range(sides):
            ang = (s / sides) * 2.0 * math.pi + math.pi * 0.25
            off = v_add(v_mul(u_ax, math.cos(ang) * radius), v_mul(v_ax, math.sin(ang) * radius))
            ring.append(v_add(base, off))
        ctr = v_mul(v_add(base, tip), 0.5)
        for s in range(sides):
            sn = (s + 1) % sides
            fc = v_mul(v_add(v_add(ring[s], ring[sn]), tip), 1.0 / 3.0)
            self.add_flat_tri(ring[s], ring[sn], tip, band=band, out_hint=v_sub(fc, ctr))

    def add_strut(self, p0, p1, w=0.09, h=0.09, band=0):
        """Sharp rectangular I-beam strut connecting p0 -> p1 (canopy roll-bars, pipes, ladders)."""
        axis = v_sub(p1, p0)
        length = math.sqrt(max(1e-10, v_dot(axis, axis)))
        tang = v_mul(axis, 1.0 / length)
        ref = (0.0, 1.0, 0.0) if abs(tang[1]) < 0.92 else (1.0, 0.0, 0.0)
        u_ax = v_norm(v_cross(tang, ref))
        v_ax = v_norm(v_cross(tang, u_ax))
        offs = [
            v_add(v_mul(u_ax, -w), v_mul(v_ax, -h)),
            v_add(v_mul(u_ax,  w), v_mul(v_ax, -h)),
            v_add(v_mul(u_ax,  w), v_mul(v_ax,  h)),
            v_add(v_mul(u_ax, -w), v_mul(v_ax,  h)),
        ]
        r0 = [v_add(p0, o) for o in offs]
        r1 = [v_add(p1, o) for o in offs]
        ctr = v_mul(v_add(p0, p1), 0.5)
        for s in range(4):
            sn = (s + 1) % 4
            fc = v_mul(v_add(v_add(r0[s], r0[sn]), v_add(r1[sn], r1[s])), 0.25)
            self.add_flat_quad(r0[s], r0[sn], r1[sn], r1[s], band=band, out_hint=v_sub(fc, ctr))
        self.add_flat_quad(r0[0], r0[3], r0[2], r0[1], band=band, out_hint=v_mul(tang, -1.0))
        self.add_flat_quad(r1[0], r1[1], r1[2], r1[3], band=band, out_hint=tang)

    def add_blade(self, origin=(0.0, 0.0, 0.0), length=4.5, width=0.52, thick=0.12, band=1, rot=(0.0, 0.0, 0.0), teeth=0):
        """Razor double-beveled Heavy Metal greatsword/halberd/chainsword blade pointing along -Z."""
        def xf(pt):
            return v_add(origin, rot_xyz(pt, rot[0], rot[1], rot[2]))

        # Diamond cross-section: top spine (+Y), bottom edge (-Y), left/right bevels (+-X)
        z0, z1, z2 = 0.0, -length * 0.78, -length
        r0 = [xf((0.0, width * 0.5, z0)), xf((thick, 0.0, z0)), xf((0.0, -width * 0.5, z0)), xf((-thick, 0.0, z0))]
        r1 = [xf((0.0, width * 0.42, z1)), xf((thick * 0.85, 0.0, z1)), xf((0.0, -width * 0.42, z1)), xf((-thick * 0.85, 0.0, z1))]
        tip = xf((0.0, 0.04, z2))
        ctr = xf((0.0, 0.0, -length * 0.45))
        for s in range(4):
            sn = (s + 1) % 4
            fc = v_mul(v_add(v_add(r0[s], r0[sn]), v_add(r1[sn], r1[s])), 0.25)
            self.add_flat_quad(r0[s], r0[sn], r1[sn], r1[s], band=band, out_hint=v_sub(fc, ctr))
            tc = v_mul(v_add(v_add(r1[s], r1[sn]), tip), 1.0 / 3.0)
            self.add_flat_tri(r1[s], r1[sn], tip, band=band, out_hint=v_sub(tc, ctr))
        self.add_flat_quad(r0[0], r0[3], r0[2], r0[1], band=band, out_hint=rot_xyz((0, 0, 1), rot[0], rot[1], rot[2]))
        # Optional jagged motorized chainsword saw-teeth along cutting edge (-Y)!
        for k in range(teeth):
            zf = -0.30 - (k / max(1, teeth)) * (length * 0.82)
            base_t = xf((0.0, -width * 0.42, zf))
            tip_t = xf((0.0, -width * 0.78, zf - 0.14))
            self.add_spike(base_t, tip_t, radius=0.09, sides=4, band=band)

    def add_chain_drape(self, pts, link_r=0.14, band=0):
        """Angular bolted heavy-metal iron chain links draped along pts."""
        for i in range(len(pts) - 1):
            p0, p1 = pts[i], pts[i + 1]
            mid = v_mul(v_add(p0, p1), 0.5)
            self.add_strut(p0, p1, w=link_r * 0.55, h=link_r * 0.55, band=band)
            self.add_slab(mid, (link_r * 0.85, link_r * 0.85, link_r * 0.45), band=band, rot=(0, 35 * i, 45 * i))

    def add_superellipsoid(
        self, center=(0.0, 0.0, 0.0), radii=(1.0, 1.0, 1.0), n1=0.75, n2=0.75,
        rings=10, sectors=16, band=2, rot=(0.0, 0.0, 0.0), taper_y=0.0, front_callsign=False,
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
                p00, uv00, n00, _ = grid[i][j]
                p10, uv10, n10, _ = grid[i][j + 1]
                p11, uv11, n11, _ = grid[i + 1][j + 1]
                p01, uv01, n01, _ = grid[i + 1][j]
                a = self.add_v(p00, uv00, n00)
                b = self.add_v(p10, uv10, n10)
                c = self.add_v(p11, uv11, n11)
                d = self.add_v(p01, uv01, n01)
                self.add_quad(a, b, c, d, v_add(n00, n11))

    def add_lathe(self, center, profile_ry: list[tuple[float, float]], slices=14, band=1, rot=(0.0, 0.0, 0.0)):
        rings = []
        n_prof = len(profile_ry)
        for i, (rad, py) in enumerate(profile_ry):
            r_prev, y_prev = profile_ry[max(0, i - 1)]
            r_next, y_next = profile_ry[min(n_prof - 1, i + 1)]
            dr, dy = r_next - r_prev, y_next - y_prev
            row = []
            t_v = i / max(1, n_prof - 1)
            for s in range(slices + 1):
                u = s / slices
                ang = u * 2.0 * math.pi
                ca, sa = math.cos(ang), math.sin(ang)
                lp = (rad * ca, py, rad * sa)
                ln = (0.0, 1.0 if i > 0 else -1.0, 0.0) if (abs(dr) + abs(dy) < 1e-6) else v_norm((dy * ca, -dr, dy * sa))
                wp = v_add(center, rot_xyz(lp, rot[0], rot[1], rot[2]))
                wn = rot_xyz(ln, rot[0], rot[1], rot[2])
                row.append(self.add_v(wp, (u * 2.0, self.band_v(band, t_v)), wn))
            rings.append(row)
        for i in range(n_prof - 1):
            if profile_ry[i][0] < 1e-4 and profile_ry[i + 1][0] < 1e-4:
                continue
            for s in range(slices):
                self.add_quad(rings[i][s], rings[i][s + 1], rings[i + 1][s + 1], rings[i + 1][s])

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
        lines = [f"# Heavy Metal Hard-Surface CC BY 4.0 mesh: {path.name} ({len(self.verts)}v)"]
        for x, y, z in self.verts:
            lines.append(f"v {x:.4f} {y:.4f} {z:.4f}")
        for u, v in self.uvs:
            lines.append(f"vt {u:.4f} {v:.4f}")
        for nx, ny, nz in self.norms:
            lines.append(f"vn {nx:.4f} {ny:.4f} {nz:.4f}")
        for f in self.faces:
            lines.append("f " + " ".join(f"{vi}/{ti}/{ni}" for (vi, ti, ni) in f))
        path.write_text("\n".join(lines) + "\n", encoding="utf-8")


# ---------------------------------------------------------------------------
# 256x256 Weathered Albedo + Sobel Tangent-Space Normal Map Painters
# ---------------------------------------------------------------------------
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


def write_normal_from_height(path: Path, w: int, h: int, height: list[float], strength: float = 2.8):
    buf = bytearray(w * h * 4)
    for y in range(h):
        ym, yp = (y - 1) % h, (y + 1) % h
        for x in range(w):
            xm, xp = (x - 1) % w, (x + 1) % w
            dx = (height[y * w + xp] - height[y * w + xm]) * strength
            dy = (height[yp * w + x] - height[ym * w + x]) * strength
            nx, ny, nz = v_norm((-dx, -dy, 1.0))
            i = (y * w + x) * 4
            buf[i : i + 4] = bytes((clamp_u8((nx * 0.5 + 0.5) * 255), clamp_u8((ny * 0.5 + 0.5) * 255), clamp_u8((nz * 0.5 + 0.5) * 255), 255))
    write_png_topdown(path, w, h, buf)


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
    """Paint 256x256 weathered Heavy Metal albedo + matching tangent-space normal map (*_n.png)."""
    w, h = 256, 256
    buf = bytearray(w * h * 4)
    hm = [0.5] * (w * h)
    for y_gl in range(h):
        band = y_gl // 64
        ly = y_gl % 64
        for x in range(w):
            n = ((x * 17 + y_gl * 31) ^ (x * 7)) % 17 - 8
            hv = 0.5 + n * 0.008
            if band == 0:
                # Band 0: Dark blackened heavy-metal gunmetal, louvers & hydraulic ribs
                groove = -18 if (ly % 10 < 3) else (10 if (ly % 10 == 5) else 0)
                hv = 0.22 if (ly % 10 < 3) else 0.65
                c = (clamp_u8(38 + groove + n // 2), clamp_u8(42 + groove + n // 2), clamp_u8(48 + groove + n // 2), 255)
            elif band == 1:
                # Band 1: Chassis-specific heavy-metal secondary trim (checkers / brass / lightning / chevrons)
                if accent_mode == "checkers":
                    chk = ((x // 16) + (ly // 16)) % 2 == 0
                    base = (245, 196, 28) if chk else (22, 24, 28)
                    hv = 0.58 if chk else 0.44
                elif accent_mode == "coils":
                    wave = int(34 * math.sin((ly / 64.0) * math.pi * 10.0))
                    base = (min(255, accent_rgb[0] + wave), max(32, accent_rgb[1] + wave // 2), accent_rgb[2])
                    hv = 0.5 + 0.30 * math.sin((ly / 64.0) * math.pi * 10.0)
                elif accent_mode == "chevrons":
                    stripe = ((x + ly) // 14) % 2 == 0
                    base = accent_rgb if stripe else (238, 244, 246)
                    hv = 0.60 if stripe else 0.48
                elif accent_mode == "lightning":
                    zig = abs(((x % 32) - 16) - (ly % 32) * 0.5) < 3.5
                    base = (230, 255, 245) if zig else accent_rgb
                    hv = 0.72 if zig else 0.50
                else:
                    hi = 22 if (20 <= ly <= 42) else 0
                    base = (min(255, accent_rgb[0] + hi), min(255, accent_rgb[1] + hi), min(255, accent_rgb[2] + hi))
                    hv = 0.68 if (20 <= ly <= 42) else 0.45
                c = (clamp_u8(base[0] + n // 2), clamp_u8(base[1] + n // 2), clamp_u8(base[2] + n // 2), 255)
            elif band == 2:
                # Band 2: Faceted bolted Heavy Metal armor plate + sharp edge chips + rivets + battle scratches
                seam = (x % 64 < 3) or (ly < 3) or (ly > 60)
                edge_wear = (x % 64 in (3, 4, 61, 62)) or (ly in (3, 4, 59, 60))
                rivet = ((ly in (9, 10, 53, 54)) and (x % 16 in (7, 8)))
                scratch = (((x * 3 + y_gl * 5) % 197) == 0)
                if seam:
                    base = (hull_rgb[0] * 0.40, hull_rgb[1] * 0.40, hull_rgb[2] * 0.44)
                    hv = 0.14
                elif rivet:
                    base = (min(255, hull_rgb[0] + 62), min(255, hull_rgb[1] + 62), min(255, hull_rgb[2] + 66))
                    hv = 0.92
                elif edge_wear or scratch:
                    base = (min(255, hull_rgb[0] * 1.32 + 34), min(255, hull_rgb[1] * 1.32 + 34), min(255, hull_rgb[2] * 1.32 + 38))
                    hv = 0.66
                else:
                    grad = int(16 * ((ly - 32) / 32.0))
                    base = (hull_rgb[0] + grad, hull_rgb[1] + grad, hull_rgb[2] + grad)
                c = (clamp_u8(base[0] + n), clamp_u8(base[1] + n), clamp_u8(base[2] + n), 255)
            else:
                # Band 3: Bold Heavy Metal Chest/Rear Callsign & Nose-Art Plate!
                if ly < 9 or ly >= 55:
                    hz = ((x + ly) // 10) % 2 == 0
                    base = (242, 192, 28) if hz else (22, 24, 28)
                    hv = 0.62 if hz else 0.44
                elif accent_mode == "checkers" and ly < 23:
                    # C6P Shark-Mouth Teeth nose-art along bottom of front glacis!
                    tooth = ((x % 24) < 12) and (ly - 9 < 14 - abs((x % 12) - 6) * 2)
                    base = (246, 244, 238) if tooth else (150, 26, 26)
                    hv = 0.72 if tooth else 0.35
                elif accent_mode == "chevrons" and 18 <= x <= 44 and 18 <= ly <= 46:
                    # FOENX crisp combat-medic cross emblem
                    in_cross = (27 <= x <= 35) or (28 <= ly <= 36)
                    base = (56, 232, 180) if in_cross else (232, 238, 240)
                    hv = 0.75 if in_cross else 0.50
                else:
                    base = (hull_rgb[0] * 0.85, hull_rgb[1] * 0.85, hull_rgb[2] * 0.88)
                    hv = 0.52
                c = (clamp_u8(base[0] + n // 2), clamp_u8(base[1] + n // 2), clamp_u8(base[2] + n // 2), 255)
            i = (y_gl * w + x) * 4
            buf[i : i + 4] = bytes(c)
            hm[y_gl * w + x] = hv

    scale = 4 if len(callsign) <= 6 else 3
    draw_bitmap_text(buf, w, h, callsign, w // 2, 227 if accent_mode == "checkers" else 224, scale, text_rgb, flip_y=True)
    write_png_topdown(path, w, h, buf)
    write_normal_from_height(path.with_name(path.stem + "_n.png"), w, h, hm, strength=3.0)


def paint_bar_trim_sheet(path: Path):
    w, h = 256, 256
    buf = bytearray(w * h * 4)
    for y_gl in range(h):
        band = y_gl // 64
        ly = y_gl % 64
        for x in range(w):
            n = ((x * 13 + y_gl * 29) % 13) - 6
            if band == 0:
                rib = -14 if (x % 32 < 3 or ly < 3) else (10 if (x % 32 == 4) else 0)
                riv = 28 if (ly in (8, 55) and (x % 16 == 8)) else 0
                c = (clamp_u8(84 + rib + riv + n), clamp_u8(78 + rib + riv + n), clamp_u8(74 + rib + riv + n), 255)
            elif band == 1:
                spec = int(38 * math.sin((ly / 63.0) * math.pi))
                is_brass = ly >= 36
                base = (196 + spec, 156 + spec, 78 + spec // 2) if is_brass else (182 + spec, 190 + spec, 202 + spec)
                c = (clamp_u8(base[0] + n // 2), clamp_u8(base[1] + n // 2), clamp_u8(base[2] + n // 2), 255)
            elif band == 2:
                grain = int(16 * math.sin(x * 0.09 + math.sin(ly * 0.25) * 2.5))
                sheen = 22 if 26 <= ly <= 36 else 0
                c = (clamp_u8(126 + grain + sheen + n // 2), clamp_u8(52 + grain // 2 + sheen // 2), clamp_u8(30 + grain // 3 + sheen // 3), 255)
            else:
                dx, dy = (x % 32) - 16, (ly % 32) - 16
                d = math.sqrt(dx * dx + dy * dy)
                tuft = -36 if d < 3.2 else int(16 * min(1.0, d / 16.0))
                c = (clamp_u8(152 + tuft + n // 2), clamp_u8(28 + tuft // 3), clamp_u8(34 + tuft // 3), 255)
            i = (y_gl * w + x) * 4
            buf[i : i + 4] = bytes(c)
    write_png_topdown(path, w, h, buf)


def paint_cockpit_trim_sheet(path: Path):
    """256x256 Heavy Metal Cockpit trim sheet + matching tangent-space normal map (*_n.png)."""
    w, h = 256, 256
    buf = bytearray(w * h * 4)
    hm = [0.5] * (w * h)
    for y_gl in range(h):
        band = y_gl // 64
        ly = y_gl % 64
        for x in range(w):
            n = ((x * 19 + y_gl * 11) % 13) - 6
            hv = 0.5 + n * 0.008
            if band == 0:
                seam = (x % 48 < 2) or (ly < 2) or (ly > 61)
                riv = 34 if (x % 16 == 8 and ly in (9, 54)) else 0
                hv = 0.18 if seam else (0.92 if riv else 0.52)
                c = (clamp_u8((28 if seam else 46) + riv + n), clamp_u8((30 if seam else 50) + riv + n), clamp_u8((36 if seam else 58) + riv + n), 255)
            elif band == 1:
                tick = 48 if (ly % 10 == 5 and 80 < x < 176) else 0
                hv = 0.78 if tick else 0.54
                c = (clamp_u8(178 + tick + n), clamp_u8(136 + tick + n), clamp_u8(58 + tick // 2), 255)
            elif band == 2:
                slot = x // 64
                dx, dy = (x % 64) - 32, ly - 32
                r = math.sqrt(dx * dx + dy * dy)
                if slot < 2:
                    if 23 <= r <= 27:
                        c, hv = (165, 138, 76, 255), 0.85
                    elif r < 23:
                        needle = abs(dx * 0.7 + dy * 0.7) < 2.2 and dy < 4
                        col_d = (56, 242, 184, 255) if slot == 1 else (255, 176, 32, 255)
                        c = col_d if (needle or (18 < r < 21 and (x + ly) % 5 == 0)) else (12, 24, 22, 255)
                        hv = 0.35
                    else:
                        c, hv = (30, 34, 40, 255), 0.55
                else:
                    # Crisp glowing angular MFD / Radar CRT grid
                    bdr = (x % 64 < 4) or (x % 64 > 59) or (ly < 4) or (ly > 59)
                    grid = (x % 8 == 0) or (ly % 8 == 0)
                    c = (72, 82, 94, 255) if bdr else ((40, 172, 132, 255) if grid else (10, 34, 26, 255))
                    hv = 0.82 if bdr else 0.30
            else:
                hz = ((x + ly) // 12) % 2 == 0
                c = (242, 188, 24, 255) if hz else (22, 24, 28, 255)
                hv = 0.60 if hz else 0.44
            i = (y_gl * w + x) * 4
            buf[i : i + 4] = bytes(c)
            hm[y_gl * w + x] = hv
    write_png_topdown(path, w, h, buf)
    write_normal_from_height(path.with_name(path.stem + "_n.png"), w, h, hm, strength=2.6)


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
                c = (clamp_u8(bg_rgb[0] + tube_rgb[0] * 0.25 * glow), clamp_u8(bg_rgb[1] + tube_rgb[1] * 0.25 * glow), clamp_u8(bg_rgb[2] + tube_rgb[2] * 0.25 * glow), 255)
            buf[(y * w + x) * 4 : (y * w + x) * 4 + 4] = bytes(c)
    draw_bitmap_text(buf, w, h, text, w // 2, 36 if subtext else h // 2, 4, (255, 248, 230, 255), shadow=(tube_rgb[0], tube_rgb[1], tube_rgb[2], 255))
    if subtext:
        draw_bitmap_text(buf, w, h, subtext, w // 2, 72, 2, (tube_rgb[0], tube_rgb[1], tube_rgb[2], 255), shadow=(18, 12, 12, 255))
    flipped = bytearray(w * h * 4)
    for y in range(h):
        flipped[y * w * 4 : (y + 1) * w * 4] = buf[(h - 1 - y) * w * 4 : (h - y) * w * 4]
    write_png_topdown(path, w, h, flipped)


# ---------------------------------------------------------------------------
# Heavy Metal Hard-Surface Multi-Material Mech Builders (Armor + Metal + Glow)
# ---------------------------------------------------------------------------
def build_hard_surface_leg_meshes():
    # Angular faceted Pelvis + Armored Hip Skirts (replaces rounded pelvis!)
    pel = ObjBuilder()
    pel.add_slab((0.0, 0.0, 0.0), (1.75, 0.62, 1.25), band=2, top_scale=(1.08, 1.04), bot_scale=(0.82, 0.88), bevel=0.18)
    pel.add_slab((0.0, -0.35, -0.85), (0.68, 0.72, 0.42), band=2, top_scale=(1.1, 1.0), bot_scale=(0.55, 0.7), bevel=0.10)  # Codpiece shield
    for sx in (-1.0, 1.0):
        pel.add_slab((sx * 1.85, -0.25, 0.0), (0.28, 0.75, 1.15), band=1, rot=(0, 0, sx * 16), bevel=0.06)  # Armored hip skirts
    pel.save(MESH_DIR / "mech_pelvis_round.obj")

    # 1. Faceted Heavy-Metal Knight / Valkyrie Leg (XRAY, FOENX)
    k_th = ObjBuilder()
    k_th.add_slab((0.0, -1.25, 0.0), (0.74, 1.32, 0.82), band=2, top_scale=(1.08, 1.05), bot_scale=(0.76, 0.82), bevel=0.14)
    k_th.add_slab((0.0, -0.95, -0.62), (0.48, 0.88, 0.24), band=1, rot=(10, 0, 0), top_scale=(1.1, 1.0), bot_scale=(0.65, 1.0))
    k_th.save(MESH_DIR / "leg_knight_thigh.obj")

    k_sh = ObjBuilder()
    k_sh.add_slab((0.0, -1.15, 0.0), (0.76, 1.22, 0.88), band=2, top_scale=(0.82, 0.88), bot_scale=(1.12, 1.16), bevel=0.14)
    # Sharp angled knee-ram blade + splayed beveled steel boot!
    k_sh.add_slab((0.0, 0.12, -0.78), (0.52, 0.65, 0.36), band=1, rot=(-16, 0, 0), top_scale=(0.60, 0.70), bot_scale=(1.0, 1.0), bevel=0.08)
    k_sh.add_slab((0.0, -2.35, -0.35), (0.92, 0.42, 1.38), band=2, top_scale=(0.75, 0.78), bot_scale=(1.05, 1.08), bevel=0.10)
    k_sh.add_slab((0.0, -2.38, -1.28), (0.62, 0.30, 0.42), band=1, top_scale=(0.70, 0.65))
    k_sh.save(MESH_DIR / "leg_knight_shin.obj")

    # 2. Brutal Spiked Tank / Bulldozer Siege Leg (C6P, BLOODMAKER, DREAD)
    s_th = ObjBuilder()
    s_th.add_slab((0.0, -1.20, 0.0), (0.94, 1.32, 1.02), band=2, top_scale=(1.12, 1.08), bot_scale=(0.86, 0.90), bevel=0.14)
    s_th.add_slab((0.0, -0.65, -0.82), (0.72, 0.72, 0.26), band=1, rot=(8, 0, 0))
    s_th.save(MESH_DIR / "leg_siege_thigh.obj")

    s_sh = ObjBuilder()
    s_sh.add_slab((0.0, -1.18, 0.0), (1.02, 1.24, 1.10), band=2, top_scale=(0.86, 0.88), bot_scale=(1.18, 1.18), bevel=0.14)
    # Heavy spiked knee shield + 3 jagged bulldozer toe-claws!
    s_sh.add_slab((0.0, 0.08, -0.96), (0.76, 0.62, 0.32), band=0, bevel=0.08)
    for sx in (-0.34, 0.0, 0.34):
        s_sh.add_spike((sx, 0.10, -1.18), (sx, 0.16, -1.68), radius=0.11, band=1)
    s_sh.add_slab((0.0, -2.38, -0.22), (1.16, 0.44, 1.38), band=0, top_scale=(0.85, 0.85), bevel=0.10)
    for sx in (-0.62, 0.0, 0.62):
        s_sh.add_spike((sx, -2.42, -1.35), (sx * 1.1, -2.56, -2.18), radius=0.22, band=1)
    s_sh.save(MESH_DIR / "leg_siege_shin.obj")

    # 3. Razor-Faceted Stealth-Fighter Reverse-Jointed Raptor Leg (DRDOOM, SAUCER)
    d_th = ObjBuilder()
    d_th.add_slab((0.0, -0.85, -0.35), (0.64, 1.05, 0.78), band=2, rot=(-24, 0, 0), top_scale=(1.12, 1.10), bot_scale=(0.68, 0.72), bevel=0.12)
    d_th.add_slab((0.0, -1.65, 0.28), (0.48, 0.72, 0.56), band=0, rot=(34, 0, 0), bevel=0.08)
    d_th.add_spike((0.0, -1.05, -0.98), (0.0, -0.65, -1.48), radius=0.14, band=1)  # Sharp knee aero-fin
    d_th.save(MESH_DIR / "leg_digit_thigh.obj")

    d_sh = ObjBuilder()
    # Exposed angular chrome hydraulic struts + fierce 3-talon mechanical raptor claws!
    d_sh.add_strut((-0.24, 0.0, 0.62), (-0.18, -2.25, -0.18), w=0.12, h=0.14, band=1)
    d_sh.add_strut(( 0.24, 0.0, 0.62), ( 0.18, -2.25, -0.18), w=0.12, h=0.14, band=1)
    d_sh.add_slab((0.0, -1.10, 0.24), (0.42, 0.95, 0.36), band=2, rot=(-16, 0, 0), top_scale=(1.1, 1.0), bot_scale=(0.65, 0.8))
    d_sh.add_slab((0.0, -2.30, -0.18), (0.58, 0.26, 0.64), band=0)
    d_sh.add_spike((-0.44, -2.35, -0.45), (-0.72, -2.54, -1.45), radius=0.18, band=1)
    d_sh.add_spike(( 0.44, -2.35, -0.45), ( 0.72, -2.54, -1.45), radius=0.18, band=1)
    d_sh.add_spike(( 0.00, -2.35,  0.30), ( 0.00, -2.54,  1.20), radius=0.18, band=1)
    d_sh.save(MESH_DIR / "leg_digit_shin.obj")


def build_five_heavy_metal_torsos_and_arms():
    # =========================================================================
    # 1. XRAY — JM-80 Overlord (Horned Cobalt-and-Gold Heavy Metal War-Knight!)
    # =========================================================================
    xa, xm, xg = ObjBuilder(), ObjBuilder(), ObjBuilder()
    # Sharp V-tapered faceted chest armor with front & rear XRAY stencils!
    xa.add_slab((0.0, -1.55, 0.0), (1.35, 0.72, 1.15), band=0, top_scale=(1.12, 1.08), bot_scale=(0.86, 0.88), bevel=0.12)
    xa.add_slab((0.0, 0.35, 0.0), (2.25, 1.75, 1.65), band=2, top_scale=(1.14, 1.05), bot_scale=(0.76, 0.82), bevel=0.24, front_band=3, back_band=3)
    # Layered Spiked Cathedral Pauldrons (armor + brass trim + spikes!)
    for sx in (-1.0, 1.0):
        xa.add_slab((sx * 2.58, 1.25, 0.0), (1.08, 1.02, 1.48), band=2, rot=(0, 0, sx * -22), top_scale=(0.72, 0.82), bevel=0.16)
        xm.add_slab((sx * 2.65, 0.72, 0.0), (1.16, 0.22, 1.56), band=1, rot=(0, 0, sx * -22))
        for kz in (-0.65, 0.0, 0.65):
            xm.add_spike((sx * 2.85, 1.75, kz), (sx * 3.65, 2.55, kz * 1.15), radius=0.18, band=1)
    # Angular Horned V-Fin Knight Crown Helmet
    xa.add_slab((0.0, 2.65, -0.10), (0.92, 0.86, 1.04), band=2, top_scale=(0.76, 0.82), bot_scale=(1.0, 0.92), bevel=0.14)
    xm.add_spike((-0.45, 3.15, -0.45), (-1.25, 4.35, -0.75), radius=0.15, band=1)
    xm.add_spike(( 0.45, 3.15, -0.45), ( 1.25, 4.35, -0.75), radius=0.15, band=1)
    xm.add_strut((0.0, 3.35, 0.35), (0.0, 5.25, 0.45), w=0.05, h=0.05, band=1)  # Dorsal command antenna mast
    # Twin Towering Angled Chrome Exhaust Organ-Pipes + Rear Access Ladder!
    for sx in (-1.25, 1.25):
        xm.add_faceted_cyl((sx, 1.15, 1.65), 0.36, 0.42, 3.35, sides=8, band=1, rot=(-16, 0, sx * -14))
        xg.add_faceted_cyl((sx * 1.48, 4.10, 0.78), 0.32, 0.14, 0.68, sides=8, band=1, rot=(-16, 0, sx * -14))
    xm.add_strut((-0.42, -1.6, 1.78), (-0.42, 1.4, 1.78), w=0.06, h=0.06, band=0)
    xm.add_strut(( 0.42, -1.6, 1.78), ( 0.42, 1.4, 1.78), w=0.06, h=0.06, band=0)
    for ry in (-1.2, -0.5, 0.2, 0.9):
        xm.add_strut((-0.42, ry, 1.78), (0.42, ry, 1.78), w=0.04, h=0.04, band=1)
    # Blazing Golden Octagonal Chest Reactor Core + Fierce Amber Eye-Slit!
    xm.add_faceted_cyl((0.0, 0.55, -1.58), 0.78, 0.72, 0.32, sides=8, band=1, rot=(-90, 0, 0))
    xg.add_faceted_cyl((0.0, 0.55, -1.72), 0.54, 0.48, 0.22, sides=8, band=1, rot=(-90, 0, 0))
    xg.add_slab((0.0, 2.68, -1.06), (0.64, 0.18, 0.14), band=1)
    xa.save(MESH_DIR / "torso_xray.obj")
    xm.save(MESH_DIR / "torso_xray_m.obj")
    xg.save(MESH_DIR / "torso_xray_g.obj")

    # =========================================================================
    # 2. C6P — JM-95 DakkaPrime (Shark-Mouth Walking Gun-Bunker + 8x Nuke Pods!)
    # =========================================================================
    ca, cm, cg, cn = ObjBuilder(), ObjBuilder(), ObjBuilder(), ObjBuilder()
    # Brutal Broad Sloped Trapezoidal Tank Glacis Hull (front_band=3 has Shark-Mouth + C6P!)
    ca.add_slab((0.0, 0.42, -0.15), (2.65, 2.05, 2.25), band=2, top_scale=(0.82, 0.76), bot_scale=(1.04, 1.06), top_shift=(0.0, 0.25), bevel=0.22, front_band=3, back_band=3)
    # Armored Sloped Brow Overhang + Blazing Orange Slit Visor
    ca.add_slab((0.0, 2.52, -0.45), (1.55, 0.52, 1.42), band=2, top_scale=(0.78, 0.72), bevel=0.12)
    cg.add_slab((0.0, 2.38, -1.72), (1.08, 0.22, 0.16), band=1)
    # Heavy Angular Shoulder Armor Blocks + Rear Louvers & Twin Exhaust Stacks
    for sx in (-1.0, 1.0):
        ca.add_slab((sx * 2.85, 1.25, -0.10), (0.95, 0.92, 1.65), band=1, rot=(0, 0, sx * -14), bevel=0.14)
        # TWO GIGANTIC Boxy 4-Tube Shoulder Mini-Nuke Missile Pods!
        ca.add_slab((sx * 2.15, 3.35, 0.45), (1.05, 1.15, 1.68), band=2, rot=(-22, 0, sx * -8), bevel=0.12)
        cm.add_slab((sx * 2.15, 3.35, 0.45), (1.12, 0.26, 1.74), band=1, rot=(-22, 0, sx * -8))
        # Twin Scorched Rear Exhaust Stacks
        cm.add_faceted_cyl((sx * 0.85, 0.85, 2.28), 0.34, 0.38, 2.65, sides=6, band=0, rot=(-12, 0, 0))
    # Rear Blackened Radiator Grille
    cm.add_slab((0.0, 0.55, 2.28), (1.75, 1.25, 0.28), band=0, bevel=0.06)
    # Protruding Checkered Mini-Nuke Warhead Tips inside both pods (separate mesh so Lua hides on depletion!)
    for sx in (-2.15, 2.15):
        for ox in (-0.42, 0.42):
            for oy in (-0.42, 0.42):
                cn.add_faceted_cyl((sx + ox, 3.72 + oy, -1.05), 0.26, 0.04, 1.15, sides=6, band=1, rot=(-112, 0, 0))
    ca.save(MESH_DIR / "torso_c6p.obj")
    cm.save(MESH_DIR / "torso_c6p_m.obj")
    cg.save(MESH_DIR / "torso_c6p_g.obj")
    cn.save(MESH_DIR / "torso_c6p_nukes.obj")

    # =========================================================================
    # 3. DRDOOM — JM-55 WraithJet (F-117 Stealth-Fighter Raptor Interceptor!)
    # =========================================================================
    da, dm, dg = ObjBuilder(), ObjBuilder(), ObjBuilder()
    # Razor-Sharp Forward-Jutting Chined Diamond Stealth Wedge Nose!
    da.add_slab((0.0, -1.35, 0.0), (1.15, 0.65, 1.10), band=0, top_scale=(1.15, 1.10), bot_scale=(0.72, 0.78), bevel=0.10)
    da.add_slab((0.0, 0.55, -0.55), (2.15, 1.42, 2.95), band=2, top_scale=(0.56, 0.62), bot_scale=(0.86, 0.74), top_shift=(0.0, 0.65), bevel=0.14, front_band=3, back_band=3)
    da.add_spike((0.0, 0.35, -3.05), (0.0, 0.25, -4.35), radius=0.82, sides=4, band=2)  # Sharp fighter nose cone!
    # Faceted Multi-Pane Stealth Cockpit Canopy (glowing cyan glass + gunmetal ribs!)
    dg.add_slab((0.0, 1.75, -1.45), (0.86, 0.56, 1.55), band=1, rot=(14, 0, 0), top_scale=(0.55, 0.65), bevel=0.08)
    dm.add_strut((-0.65, 1.35, -2.65), (-0.42, 2.25, -0.85), w=0.08, h=0.08, band=0)
    dm.add_strut(( 0.65, 1.35, -2.65), ( 0.42, 2.25, -0.85), w=0.08, h=0.08, band=0)
    # HUGE Swept-Back Angular Twin Stealth Wings & Boxed Cyan Afterburner Nacelles!
    for sx in (-1.0, 1.0):
        da.add_slab((sx * 2.55, 2.45, 1.15), (0.24, 2.25, 1.35), band=2, rot=(-28, 0, sx * -32), top_scale=(0.55, 0.35), bevel=0.05)
        da.add_slab((sx * 1.42, 1.55, 1.35), (0.68, 0.85, 1.95), band=0, rot=(-16, 0, 0), bevel=0.10)
        dm.add_slab((sx * 1.42, 1.55, 1.35), (0.74, 0.16, 2.02), band=1, rot=(-16, 0, 0))
        # Blazing Cyan Rectangular Afterburner Exhaust!
        dg.add_slab((sx * 1.42, 1.85, 3.25), (0.48, 0.62, 0.42), band=1, rot=(-16, 0, 0), top_scale=(0.65, 0.65))
    da.save(MESH_DIR / "torso_drdoom.obj")
    dm.save(MESH_DIR / "torso_drdoom_m.obj")
    dg.save(MESH_DIR / "torso_drdoom_g.obj")

    # =========================================================================
    # 4. BLOODMAKER — JM-85 ForgeCrusher (Spiked Chained Berserker Fortress!)
    # =========================================================================
    ba, bm, bg = ObjBuilder(), ObjBuilder(), ObjBuilder()
    # Massive Hunched Beveled Crimson Fortress Hull
    ba.add_slab((0.0, 0.35, 0.0), (2.55, 2.05, 2.05), band=2, top_scale=(1.10, 1.05), bot_scale=(0.76, 0.82), bevel=0.22, front_band=3, back_band=3)
    # Fierce Recessed Hooded Furnace Head + Heavy Welded Black-Iron Roll-Cage Bars
    ba.add_slab((0.0, 2.45, -0.35), (1.05, 0.85, 1.05), band=2, top_scale=(0.82, 0.82), bevel=0.12)
    bg.add_slab((0.0, 2.38, -1.32), (0.66, 0.34, 0.14), band=1)
    bm.add_strut((-1.25, 1.85, -1.45), (-1.15, 3.35, -0.95), w=0.12, h=0.12, band=0)
    bm.add_strut(( 1.25, 1.85, -1.45), ( 1.15, 3.35, -0.95), w=0.12, h=0.12, band=0)
    bm.add_strut((-1.15, 3.35, -0.95), ( 1.15, 3.35, -0.95), w=0.12, h=0.12, band=0)
    bm.add_strut(( 0.00, 1.95, -1.45), ( 0.00, 3.35, -0.95), w=0.08, h=0.08, band=0)
    # Spiked Berserker Pauldrons + Draped Iron Chains on Left Shoulder!
    for sx in (-1.0, 1.0):
        ba.add_slab((sx * 2.85, 1.35, 0.0), (1.15, 1.05, 1.62), band=2, rot=(0, 0, sx * -20), top_scale=(0.74, 0.82), bevel=0.16)
        for kz in (-0.65, 0.0, 0.65):
            bm.add_spike((sx * 3.05, 1.88, kz), (sx * 3.92, 2.75, kz * 1.1), radius=0.20, band=0)
    bm.add_chain_drape([(-3.55, 0.95, -0.95), (-3.15, 0.72, -1.35), (-2.15, 1.05, -1.68), (-1.55, 1.95, -1.15), (-2.35, 2.15, 0.85)], link_r=0.18, band=0)
    # FOUR Towering Angled Industrial Organ Exhaust / Cryo-Reactor Stacks!
    for ix, (sx, h_st) in enumerate(((-1.55, 3.45), (-0.68, 2.55), (0.68, 2.55), (1.55, 3.45))):
        bm.add_faceted_cyl((sx, 1.45, 1.48), 0.36, 0.42, h_st, sides=6, band=1, rot=(-18, 0, (ix - 1.5) * -7))
        bg.add_faceted_cyl((sx * 1.12, 1.45 + h_st * 0.85, 1.48 - h_st * 0.30), 0.34, 0.16, 0.72, sides=6, band=1, rot=(-18, 0, (ix - 1.5) * -7))
    # Rear Vent Grille & Copper Coolant Manifolds
    bm.add_slab((0.0, 0.65, 2.15), (1.45, 1.15, 0.32), band=0, bevel=0.06)
    ba.save(MESH_DIR / "torso_bloodmaker.obj")
    bm.save(MESH_DIR / "torso_bloodmaker_m.obj")
    bg.save(MESH_DIR / "torso_bloodmaker_g.obj")

    # =========================================================================
    # 5. FOENX — JM-65 Patchwork (Winged Ceramic Battle-Medic Valkyrie!)
    # =========================================================================
    fa, fm, fg = ObjBuilder(), ObjBuilder(), ObjBuilder()
    # Chiseled Faceted Ceramic-White & Rescue-Teal V-Torso
    fa.add_slab((0.0, -1.45, 0.0), (1.18, 0.68, 1.08), band=0, top_scale=(1.14, 1.08), bot_scale=(0.80, 0.84), bevel=0.10)
    fa.add_slab((0.0, 0.38, 0.0), (2.05, 1.68, 1.52), band=2, top_scale=(1.15, 1.06), bot_scale=(0.72, 0.78), bevel=0.20, front_band=3, back_band=3)
    # Aggressive Angular Valkyrie V-Visor Helm + V-Fin Crest + Top Emerald Strobe Bar
    fa.add_slab((0.0, 2.55, -0.10), (0.84, 0.80, 1.02), band=2, top_scale=(0.70, 0.78), bevel=0.12)
    fm.add_spike((-0.36, 3.00, -0.52), (-1.15, 3.92, -0.82), radius=0.11, band=1)
    fm.add_spike(( 0.36, 3.00, -0.52), ( 1.15, 3.92, -0.82), radius=0.11, band=1)
    fg.add_slab((0.0, 2.55, -1.04), (0.58, 0.24, 0.14), band=1)
    fg.add_slab((0.0, 3.38, -0.10), (0.48, 0.16, 0.34), band=1)  # Angular armored ambulance strobe bar
    # Dramatic Wide Angular Winged Shoulder Shields + Winged Med-Reactor Jump-Pack!
    for sx in (-1.0, 1.0):
        fa.add_slab((sx * 2.42, 1.38, 0.0), (1.18, 0.72, 1.32), band=1, rot=(0, 0, sx * 14), top_scale=(1.18, 0.90), bevel=0.12)
        fa.add_slab((sx * 2.25, 2.55, 1.25), (0.20, 2.45, 1.12), band=2, rot=(-22, 0, sx * -38), top_scale=(0.50, 0.32), bevel=0.05)
        # Blazing Emerald Serum Power Cells on Rear Jump-Pack!
        fm.add_slab((sx * 0.78, 0.85, 1.85), (0.46, 1.15, 0.56), band=0, bevel=0.08)
        fg.add_faceted_cyl((sx * 0.78, 0.08, 2.15), 0.26, 0.26, 1.48, sides=6, band=1)
        fm.add_tube([(sx * 0.85, -0.15, 2.05), (sx * 1.45, -1.25, 1.65), (sx * 1.05, -1.35, 0.55)], 0.12, sides=6, band=0)
    fa.save(MESH_DIR / "torso_foenx.obj")
    fm.save(MESH_DIR / "torso_foenx_m.obj")
    fg.save(MESH_DIR / "torso_foenx_g.obj")

    # =========================================================================
    # 6. Hard-Surface Corporate Enemy Mechs (Riot-Enforcer + Stealth Drone!)
    # =========================================================================
    ea, eg = ObjBuilder(), ObjBuilder()
    ea.add_slab((0.0, 0.55, 0.0), (2.45, 1.75, 2.05), band=2, top_scale=(0.86, 0.86), bevel=0.18, front_band=3)
    for sx in (-1.85, 1.85):
        ea.add_slab((sx, 2.25, 0.15), (0.85, 0.82, 1.35), band=1, bevel=0.10)
    eg.add_slab((0.0, 1.25, -2.02), (1.35, 0.28, 0.14), band=1)
    ea.save(MESH_DIR / "torso_enemy_dread.obj")
    eg.save(MESH_DIR / "torso_enemy_dread_g.obj")

    sa, sg = ObjBuilder(), ObjBuilder()
    sa.add_slab((0.0, 0.65, 0.0), (2.35, 1.05, 2.35), band=2, top_scale=(0.55, 0.55), bot_scale=(0.75, 0.75), bevel=0.14)
    sa.add_slab((0.0, 0.65, 1.75), (1.45, 0.68, 0.72), band=0, bevel=0.08)
    sg.add_slab((0.0, 0.72, -2.05), (0.85, 0.24, 0.16), band=1)
    sa.save(MESH_DIR / "torso_enemy_saucer.obj")
    sg.save(MESH_DIR / "torso_enemy_saucer_g.obj")

    # =========================================================================
    # 7. BIG GUNS & GLOWING HEAVY METAL SWORDS (Separate Spin & Glow Sub-Meshes!)
    # =========================================================================
    # A. Oversized Heavy 6-Barrel Rotary Autocannon + Giant Ammo Box/Drum (XRAY R, C6P L/R)
    rot, rot_sp = ObjBuilder(), ObjBuilder()
    rot.add_slab((0.0, 0.15, 0.45), (0.76, 0.78, 1.35), band=2, bevel=0.12)
    rot.add_slab((0.0, -0.82, 0.40), (0.68, 0.68, 0.88), band=0, bevel=0.08)  # Giant ammo box/drum
    rot.add_slab((0.48, -0.25, 0.35), (0.18, 0.45, 0.52), band=1)             # Brass shell feed belt
    for b in range(6):
        ang = b * (2.0 * math.pi / 6.0)
        bx, by = math.cos(ang) * 0.32, math.sin(ang) * 0.32
        rot_sp.add_faceted_cyl((bx, by, -0.45), 0.10, 0.10, 3.25, sides=6, band=0, rot=(-90, 0, 0))
    rot_sp.add_faceted_cyl((0.0, 0.0, -2.85), 0.50, 0.50, 0.42, sides=8, band=1, rot=(-90, 0, 0))  # Perforated muzzle clamp
    rot.save(MESH_DIR / "arm_rotary_gatling.obj")
    rot_sp.save(MESH_DIR / "arm_rotary_spin.obj")

    # B. XRAY Giant Glowing Amber Plasma Claymore Greatsword!
    cl, cl_g = ObjBuilder(), ObjBuilder()
    cl.add_slab((0.0, 0.10, 0.35), (0.68, 0.72, 1.45), band=2, bevel=0.12)      # Armored gauntlet
    cl.add_slab((0.0, 0.00, -1.25), (0.28, 1.25, 0.24), band=1, bevel=0.06)     # Brass sword crossguard
    cl.add_slab((0.0, 0.00, -0.55), (0.16, 0.22, 0.65), band=0)                 # Pommel hilt
    cl_g.add_blade((0.0, 0.0, -1.42), length=5.25, width=0.82, thick=0.14, band=1)
    cl.save(MESH_DIR / "arm_claymore.obj")
    cl_g.save(MESH_DIR / "arm_claymore_g.obj")

    # C. DRDOOM Twin Rapid Rail-Cannons + Long Jagged Blazing-Cyan Forearm Plasma Blade!
    rb, rb_g = ObjBuilder(), ObjBuilder()
    rb.add_slab((0.0, 0.15, 0.25), (0.56, 0.58, 1.55), band=2, bevel=0.10)
    rb.add_slab((-0.24, -0.18, -1.65), (0.12, 0.14, 1.45), band=0)
    rb.add_slab(( 0.24, -0.18, -1.65), (0.12, 0.14, 1.45), band=0)
    rb_g.add_blade((0.0, -0.45, -0.55), length=4.65, width=0.56, thick=0.10, band=1)
    rb.save(MESH_DIR / "arm_rail_blade.obj")
    rb_g.save(MESH_DIR / "arm_rail_blade_g.obj")

    # D. BLOODMAKER COLOSSAL Motorized Jagged Heavy-Metal Chain-Greatsword!
    cs, cs_g = ObjBuilder(), ObjBuilder()
    cs.add_slab((0.0, 0.12, 0.40), (0.76, 0.78, 1.45), band=2, bevel=0.12)
    cs.add_slab((0.0, 0.25, -1.55), (0.24, 0.52, 1.85), band=0, bevel=0.06)     # Heavy chainsaw motor spine
    cs.add_spike((0.0, 0.65, -0.85), (0.0, 1.25, -1.25), radius=0.16, band=1)
    cs_g.add_blade((0.0, -0.15, -1.25), length=5.65, width=0.72, thick=0.14, band=1, teeth=10)
    cs.save(MESH_DIR / "arm_chainsword.obj")
    cs_g.save(MESH_DIR / "arm_chainsword_g.obj")

    # E. BLOODMAKER Brutal Multi-Barrel Molten Slag-Flamer Cannon + Bayonet!
    fl, fl_g = ObjBuilder(), ObjBuilder()
    fl.add_slab((0.0, 0.15, 0.40), (0.78, 0.80, 1.38), band=2, bevel=0.12)
    fl.add_faceted_cyl((0.0, 0.0, -0.45), 0.54, 0.48, 2.35, sides=8, band=0, rot=(-90, 0, 0))
    for k in range(4):
        ang = k * 90.0 + 45.0
        bx, by = math.cos(math.radians(ang)) * 0.52, math.sin(math.radians(ang)) * 0.52
        fl.add_spike((bx, by, -2.55), (bx * 1.45, by * 1.45, -3.15), radius=0.12, band=1)
    fl.add_blade((0.0, -0.68, -1.45), length=2.45, width=0.42, thick=0.09, band=0)  # Jagged bayonet!
    fl_g.add_faceted_cyl((0.0, 0.0, -0.75), 0.36, 0.36, 1.95, sides=6, band=1, rot=(-90, 0, 0))
    fl.save(MESH_DIR / "arm_slag_flamer.obj")
    fl_g.save(MESH_DIR / "arm_slag_flamer_g.obj")

    # F. FOENX GIGANTIC Twin-Bladed Glowing Emerald Plasma Halberd-Greatsword!
    hb, hb_g = ObjBuilder(), ObjBuilder()
    hb.add_slab((0.0, 0.10, 0.35), (0.62, 0.66, 1.35), band=2, bevel=0.10)
    hb.add_strut((0.0, 0.0, 1.65), (0.0, 0.0, -4.25), w=0.11, h=0.11, band=0)   # Long dark gunmetal halberd haft
    hb_g.add_blade((0.0, 0.0, -2.55), length=4.25, width=0.98, thick=0.13, band=1)
    hb_g.add_blade((0.0, 0.0, 1.25), length=2.15, width=0.58, thick=0.10, band=1, rot=(0, 180, 0))  # Rear counter-blade!
    hb.save(MESH_DIR / "arm_plasma_halberd.obj")
    hb_g.save(MESH_DIR / "arm_plasma_halberd_g.obj")

    # G. FOENX Twin-Barrel Nano-Weld Autocannon + Sharp Angled Ballistic Triage Shield!
    ms, ms_g = ObjBuilder(), ObjBuilder()
    ms.add_slab((0.0, 0.12, 0.35), (0.62, 0.66, 1.35), band=2, bevel=0.10)
    ms.add_faceted_cyl((-0.22, -0.12, -0.45), 0.13, 0.13, 2.45, sides=6, band=0, rot=(-90, 0, 0))
    ms.add_faceted_cyl(( 0.22, -0.12, -0.45), 0.13, 0.13, 2.45, sides=6, band=0, rot=(-90, 0, 0))
    # Sharp angled ceramic & teal ballistic triage shield mounted outboard!
    ms.add_slab((-0.85, 0.20, -0.55), (0.16, 1.55, 1.45), band=2, rot=(0, 16, 0), top_scale=(1.0, 0.72), bot_scale=(1.0, 0.55), bevel=0.06)
    ms.add_slab((-0.94, 0.20, -0.55), (0.08, 1.15, 0.36), band=1, rot=(0, 16, 0))
    ms_g.add_faceted_cyl((0.0, -0.12, -2.85), 0.26, 0.10, 0.55, sides=6, band=1, rot=(-90, 0, 0))
    ms.save(MESH_DIR / "arm_medic_shield.obj")
    ms_g.save(MESH_DIR / "arm_medic_shield_g.obj")

    # Legacy alias files kept up to date so nothing ever 404s if referenced by mods!
    cl.save(MESH_DIR / "arm_claw_pod.obj")
    cs.save(MESH_DIR / "arm_slag_saw.obj")
    hb.save(MESH_DIR / "arm_nano_welder.obj")

    # Finned Ballistic J.E.N.S. Atomic Mini-Nuke Warhead!
    nuke = ObjBuilder()
    nuke.add_faceted_cyl((0.0, 0.0, -1.05), 0.06, 0.48, 0.85, sides=8, band=1, rot=(90, 0, 0))
    nuke.add_faceted_cyl((0.0, 0.0, -0.20), 0.48, 0.36, 1.15, sides=8, band=1, rot=(90, 0, 0))
    for k in range(4):
        ang = k * 90.0
        nuke.add_slab(rot_xyz((0.52, 0.0, 0.72), 0, 0, ang), (0.36, 0.06, 0.38), band=0, rot=(0, 0, ang))
    nuke.save(MESH_DIR / "proj_mini_nuke.obj")


# ---------------------------------------------------------------------------
# Five Bespoke Hard-Surface Heavy Metal Cockpits (Armor + Metal + Glow)
# ---------------------------------------------------------------------------
def _add_common_cockpit_base(ca: ObjBuilder, cm: ObjBuilder, cg: ObjBuilder, dash_band=0, trim_band=1):
    # Sharp chamfered angled lower cockpit console + side armrests + nuke hazard pedestal
    ca.add_slab((0.0, 0.55, -1.55), (1.92, 0.42, 0.54), band=dash_band, top_scale=(0.94, 0.88), bevel=0.08)
    ca.add_slab((-1.62, 0.65, -0.85), (0.36, 0.32, 0.92), band=dash_band, bevel=0.06)
    ca.add_slab(( 1.62, 0.65, -0.85), (0.36, 0.32, 0.92), band=dash_band, bevel=0.06)
    # Left stepped throttle housing + right hazard-striped J.E.N.S. NUKE housing
    cm.add_slab((-1.22, 0.86, -1.30), (0.28, 0.16, 0.36), band=trim_band, bevel=0.04)
    ca.add_slab(( 1.22, 0.86, -1.30), (0.36, 0.16, 0.36), band=3, bevel=0.04)
    # Overhead 3-Switch Ignition Breaker Box (3 levers animated separately in Lua!)
    ca.add_slab((0.0, 2.66, -1.52), (0.68, 0.16, 0.24), band=0, rot=(18, 0, 0), bevel=0.04)
    # Main glowing angled MFD/CRT screens across dash
    cg.add_slab(( 0.00, 0.98, -1.42), (0.42, 0.22, 0.06), band=2, rot=(-18, 0, 0))
    cg.add_slab((-0.62, 0.96, -1.44), (0.28, 0.18, 0.06), band=2, rot=(-18, 16, 0))
    cg.add_slab(( 0.62, 0.96, -1.44), (0.28, 0.18, 0.06), band=2, rot=(-18, -16, 0))


def build_five_heavy_metal_cockpits():
    # 1. XRAY — Cobalt & Brass 3-Pane Knight-Arch Canopy + Bolted Commander Coffee Mug!
    a, m, g = ObjBuilder(), ObjBuilder(), ObjBuilder()
    _add_common_cockpit_base(a, m, g, dash_band=2, trim_band=1)
    # Sharp trapezoidal 3-pane armored struts framing S.cp_win_int (z=-1.96)
    for sx in (-1.0, 1.0):
        a.add_strut((sx * 1.95, 0.75, -1.15), (sx * 1.58, 2.52, -1.78), w=0.14, h=0.12, band=2)
        a.add_strut((sx * 0.68, 0.98, -1.74), (sx * 0.48, 2.56, -1.80), w=0.09, h=0.08, band=2)
        m.add_strut((sx * 1.90, 1.25, -1.30), (sx * 0.68, 1.02, -1.72), w=0.05, h=0.05, band=1)
    a.add_strut((-1.62, 2.54, -1.78), (1.62, 2.54, -1.78), w=0.14, h=0.12, band=2)
    m.add_strut((-1.58, 2.42, -1.74), (1.58, 2.42, -1.74), w=0.05, h=0.05, band=1)
    # Bolted Steel 'WORLD'S OKAYEST COMMANDER' Mug on right rail!
    m.add_faceted_cyl((1.55, 0.96, -1.02), 0.12, 0.12, 0.24, sides=8, band=1)
    m.add_strut((1.67, 1.02, -1.02), (1.74, 1.14, -1.02), w=0.025, h=0.025, band=1)
    a.save(MESH_DIR / "cp_xray.obj"); m.save(MESH_DIR / "cp_xray_m.obj"); g.save(MESH_DIR / "cp_xray_g.obj")

    # 2. C6P — Thick Sloped Rust-Crimson Armored Gun-Slit War-Bunker + 8x Nuke Board!
    a, m, g = ObjBuilder(), ObjBuilder(), ObjBuilder()
    _add_common_cockpit_base(a, m, g, dash_band=0, trim_band=1)
    # Heavy sloped trapezoidal armored gun-slit border (thick bunker brow + angled pillars!)
    a.add_slab((0.0, 2.56, -1.76), (1.95, 0.34, 0.22), band=2, bevel=0.06)   # Low heavy bunker brow
    a.add_slab((-1.68, 1.72, -1.72), (0.36, 0.85, 0.22), band=2, rot=(0, 14, -12), bevel=0.06)
    a.add_slab(( 1.68, 1.72, -1.72), (0.36, 0.85, 0.22), band=2, rot=(0, -14, 12), bevel=0.06)
    # Left rotary-cannon mechanical ammo counter bank + Right angled 4-tube Nuke Master Console!
    m.add_slab((-1.48, 1.10, -1.05), (0.24, 0.22, 0.52), band=1, rot=(0, 18, 0), bevel=0.04)
    a.add_slab(( 1.48, 1.24, -1.12), (0.32, 0.38, 0.56), band=3, rot=(0, -24, 18), bevel=0.05)
    a.save(MESH_DIR / "cp_c6p.obj"); m.save(MESH_DIR / "cp_c6p_m.obj"); g.save(MESH_DIR / "cp_c6p_g.obj")

    # 3. DRDOOM — Wide Chined F-117 Stealth-Fighter Canopy + Cyan Etched-Glass HUD Combiner!
    a, m, g = ObjBuilder(), ObjBuilder(), ObjBuilder()
    _add_common_cockpit_base(a, m, g, dash_band=2, trim_band=1)
    # Slim wide chined stealth-jet canopy bow frames (widest FOV!)
    for sx in (-1.0, 1.0):
        a.add_strut((sx * 2.02, 0.78, -1.10), (sx * 1.65, 2.66, -1.76), w=0.08, h=0.08, band=2)
        a.add_strut((sx * 0.92, 1.04, -1.72), (sx * 0.62, 2.68, -1.78), w=0.06, h=0.06, band=2)
    a.add_strut((-1.65, 2.66, -1.76), (1.65, 2.66, -1.76), w=0.08, h=0.08, band=2)
    # Translucent glowing polygonal cyan etched-glass HUD combiner plate dead-center!
    g.add_slab((0.0, 1.38, -1.52), (0.48, 0.26, 0.02), band=2, top_scale=(0.82, 1.0))
    m.add_strut((-0.44, 1.12, -1.52), (-0.38, 1.62, -1.52), w=0.025, h=0.025, band=0)
    m.add_strut(( 0.44, 1.12, -1.52), ( 0.38, 1.62, -1.52), w=0.025, h=0.025, band=0)
    a.save(MESH_DIR / "cp_drdoom.obj"); m.save(MESH_DIR / "cp_drdoom_m.obj"); g.save(MESH_DIR / "cp_drdoom_g.obj")

    # DRDOOM Dangling Chrome Skull Dice + Neon Lightning Bolt (animated pendulum in Lua!)
    ch = ObjBuilder()
    ch.add_strut((0.0, 0.0, 0.0), (-0.08, -0.34, 0.0), w=0.014, h=0.014, band=1)
    ch.add_strut((0.0, 0.0, 0.0), ( 0.12, -0.40, 0.0), w=0.014, h=0.014, band=1)
    ch.add_slab((-0.08, -0.38, 0.0), (0.07, 0.07, 0.07), band=1, rot=(20, 35, 15))
    ch.add_slab(( 0.12, -0.44, 0.0), (0.06, 0.16, 0.03), band=1, rot=(0, 0, -18))
    ch.save(MESH_DIR / "cp_drdoom_charm.obj")

    # 4. BLOODMAKER — Welded Iron Roll-Cage Cab + Twin Blazing Cyan Cryo Sight-Tubes + Pipes & Wrench!
    a, m, g = ObjBuilder(), ObjBuilder(), ObjBuilder()
    _add_common_cockpit_base(a, m, g, dash_band=2, trim_band=1)
    # Thick welded blackened-iron angular roll-cage bars framing narrow fierce 3-pane slit!
    for sx in (-1.0, 1.0):
        a.add_strut((sx * 1.92, 0.72, -1.12), (sx * 1.50, 2.48, -1.78), w=0.14, h=0.14, band=0)
        a.add_strut((sx * 0.56, 0.96, -1.74), (sx * 0.44, 2.48, -1.78), w=0.11, h=0.11, band=0)
        # Twin vertical blazing electric-cyan cryo sight-tubes flanking visor!
        g.add_faceted_cyl((sx * 0.64, 1.18, -1.66), 0.08, 0.08, 1.05, sides=6, band=2)
    a.add_strut((-1.55, 2.48, -1.78), (1.55, 2.48, -1.78), w=0.14, h=0.14, band=0)
    # Copper coolant manifold pipes across dash + iron steam hand-wheel + hanging wrench & chain!
    m.add_strut((-1.45, 1.24, -1.48), (1.45, 1.24, -1.48), w=0.055, h=0.055, band=1)
    m.add_faceted_cyl((-0.72, 0.88, -1.32), 0.18, 0.18, 0.06, sides=8, band=1, rot=(72, 0, 0))  # Steam hand-wheel
    m.add_strut((1.62, 1.95, -1.25), (1.62, 1.25, -1.25), w=0.05, h=0.03, band=0)               # Clipped giant wrench
    m.add_chain_drape([(1.48, 2.35, -1.28), (1.48, 1.85, -1.26), (1.48, 1.45, -1.24)], link_r=0.06, band=0)
    a.save(MESH_DIR / "cp_bloodmaker.obj"); m.save(MESH_DIR / "cp_bloodmaker_m.obj"); g.save(MESH_DIR / "cp_bloodmaker_g.obj")

    # 5. FOENX — Faceted Ceramic-White & Gunmetal Valkyrie Cab + 5 Blazing Emerald Serum Cells + First-Aid Kit!
    a, m, g = ObjBuilder(), ObjBuilder(), ObjBuilder()
    _add_common_cockpit_base(a, m, g, dash_band=2, trim_band=1)
    for sx in (-1.0, 1.0):
        a.add_strut((sx * 1.96, 0.78, -1.12), (sx * 1.56, 2.58, -1.78), w=0.11, h=0.11, band=2)
        a.add_strut((sx * 0.72, 0.98, -1.72), (sx * 0.52, 2.58, -1.78), w=0.08, h=0.08, band=0)
    a.add_strut((-1.58, 2.58, -1.78), (1.58, 2.58, -1.78), w=0.11, h=0.11, band=2)
    # Bolted Steel First-Aid Crate on left bulkhead
    a.add_slab((-1.62, 1.28, -1.08), (0.16, 0.34, 0.42), band=3, rot=(0, 14, 0), bevel=0.04)
    # Vertical Armored Rack of 5 Blazing Emerald Serum Power Cells on right strut!
    m.add_slab((1.16, 1.62, -1.58), (0.16, 0.58, 0.14), band=0, rot=(0, -24, 0))
    for k in range(5):
        g.add_faceted_cyl((1.10, 1.22 + k * 0.20, -1.52), 0.055, 0.055, 0.14, sides=6, band=2, rot=(0, 0, 90))
    # Overhead green ambulance strobe lamp bar
    g.add_slab((-0.82, 2.56, -1.48), (0.28, 0.08, 0.12), band=2)
    a.save(MESH_DIR / "cp_foenx.obj"); m.save(MESH_DIR / "cp_foenx_m.obj"); g.save(MESH_DIR / "cp_foenx_g.obj")

    # Shared animated cockpit hardware: heavy angular throttle lever, skull/combat yoke stick, overhead toggle switch
    lever = ObjBuilder()
    lever.add_strut((0.0, 0.0, 0.0), (0.0, 0.42, -0.05), w=0.045, h=0.045, band=1)
    lever.add_slab((0.0, 0.44, -0.05), (0.18, 0.08, 0.09), band=1, bevel=0.03)
    lever.save(MESH_DIR / "cockpit_throttle_lever.obj")

    yoke = ObjBuilder()
    yoke.add_strut((0.0, 0.0, 0.0), (0.0, 0.42, -0.06), w=0.055, h=0.055, band=0)
    yoke.add_slab((0.0, 0.46, -0.06), (0.24, 0.10, 0.10), band=1, bevel=0.03)
    yoke.add_strut((-0.24, 0.44, -0.06), (-0.30, 0.62, -0.02), w=0.045, h=0.045, band=0)
    yoke.add_strut(( 0.24, 0.44, -0.06), ( 0.30, 0.62, -0.02), w=0.045, h=0.045, band=0)
    yoke.save(MESH_DIR / "cp_yoke_stick.obj")

    sw = ObjBuilder()
    sw.add_strut((0.0, 0.0, 0.0), (0.0, -0.16, 0.05), w=0.028, h=0.028, band=1)
    sw.add_slab((0.0, -0.17, 0.06), (0.045, 0.045, 0.045), band=1)
    sw.save(MESH_DIR / "cp_switch_lever.obj")

    # Keep cockpit_shell.obj alias pointing to XRAY cockpit for full backward compatibility
    a.save(MESH_DIR / "cockpit_shell.obj")


def build_rusty_reactor_bar_and_ship_meshes():
    # Preserves our beloved "Rusty Reactor" curved bar, stools, booths, bottles, fans, iris airlock, shuttle, dropship & orrery!
    arch = ObjBuilder()
    pts = [(-math.cos(math.pi * (i / 10.0)) * 10.4, math.sin(math.pi * (i / 10.0)) * 3.2 + 2.8, 0.0) for i in range(11)]
    arch.add_tube([(-10.4, 0.0, 0.0)] + pts + [(10.4, 0.0, 0.0)], 0.48, sides=8, band=0, cap=False)
    for px in (-2.4, -1.6, 1.6, 2.4):
        arch.add_tube([(px, 5.55, -2.8), (px, 5.55, 2.8)], 0.14, sides=8, band=1, cap=False)
    arch.save(MESH_DIR / "station_rib_arch.obj")

    bar = ObjBuilder()
    path = [(-8.5, 0.0, -2.5), (-4.2, 0.0, -2.5), (-2.4, 0.0, -3.1), (-1.8, 0.0, -4.9), (-1.8, 0.0, -9.2)]
    bar.add_tube([(x, 0.52, z) for (x, _, z) in path], 0.62, sides=10, band=0)
    bar.add_tube([(x, 1.06, z) for (x, _, z) in path], 0.74, sides=10, band=2)
    bar.add_tube([(x + 0.55, 1.08, z + 0.45) for (x, _, z) in path], 0.11, sides=8, band=1)
    bar.add_tube([(x + 0.62, 0.20, z + 0.52) for (x, _, z) in path], 0.06, sides=8, band=1)
    bar.add_lathe((-2.5, 1.12, -3.6), [(0.18, 0.0), (0.16, 0.52), (0.24, 0.60), (0.0, 0.64)], slices=12, band=1)
    bar.save(MESH_DIR / "bar_counter_curved.obj")

    stool = ObjBuilder()
    stool.add_lathe((0.0, 0.0, 0.0), [(0.34, 0.0), (0.30, 0.06), (0.08, 0.14), (0.07, 0.66), (0.32, 0.70)], slices=14, band=1)
    stool.add_tube([(math.cos(a * math.pi / 6) * 0.24, 0.28, math.sin(a * math.pi / 6) * 0.24) for a in range(13)], 0.03, sides=6, band=1, cap=False)
    stool.add_lathe((0.0, 0.68, 0.0), [(0.36, 0.0), (0.40, 0.08), (0.37, 0.18), (0.0, 0.21)], slices=16, band=3)
    stool.save(MESH_DIR / "barstool_round.obj")

    booth = ObjBuilder()
    for sz in (-1.15, 1.15):
        booth.add_superellipsoid((0.0, 0.26, sz), (1.35, 0.26, 0.42), 0.65, 0.65, 6, 12, band=3)
        booth.add_superellipsoid((0.0, 0.68, sz + (0.28 if sz > 0 else -0.28)), (1.35, 0.48, 0.18), 0.70, 0.70, 6, 12, band=3)
    booth.add_lathe((0.0, 0.0, 0.0), [(0.32, 0.0), (0.09, 0.10), (0.09, 0.72)], slices=10, band=1)
    booth.add_superellipsoid((0.0, 0.76, 0.0), (1.15, 0.07, 0.68), 0.72, 0.72, 6, 14, band=2)
    booth.save(MESH_DIR / "diner_booth.obj")

    btl = ObjBuilder()
    for ox, h_s in ((-0.28, 1.0), (0.0, 1.18), (0.28, 0.92)):
        btl.add_lathe((ox, 0.0, 0.0), [(0.0, 0.0), (0.11, 0.0), (0.12, 0.34 * h_s), (0.05, 0.46 * h_s), (0.05, 0.62 * h_s), (0.06, 0.65 * h_s), (0.0, 0.65 * h_s)], slices=10, band=1)
    btl.save(MESH_DIR / "bottle_trio.obj")

    fan = ObjBuilder()
    fan.add_lathe((0.0, 0.0, 0.0), [(0.0, -0.12), (0.32, -0.10), (0.35, 0.10), (0.0, 0.12)], slices=12, band=0)
    for k in range(4):
        ang = k * 90.0
        fan.add_superellipsoid(rot_xyz((1.05, 0.0, 0.0), 0, ang, 0), rot_xyz((0.88, 0.04, 0.24), 16, ang, 0), 0.7, 0.7, 4, 8, band=1)
    fan.save(MESH_DIR / "ceiling_fan.obj")

    iris = ObjBuilder()
    ring_pts = [(0.0, 1.85 + math.sin(a * math.pi / 8) * 1.75, math.cos(a * math.pi / 8) * 1.75) for a in range(17)]
    iris.add_tube(ring_pts, 0.34, sides=8, band=3, cap=False)
    iris.add_lathe((0.0, 1.85, 0.0), [(0.0, -0.12), (1.52, -0.10), (1.52, 0.10), (0.0, 0.12)], slices=16, band=0, rot=(0, 0, 90))
    iris.save(MESH_DIR / "iris_airlock.obj")

    shuttle = ObjBuilder()
    shuttle.add_slab((0.0, 0.2, 0.0), (2.25, 1.25, 4.45), band=2, top_scale=(0.65, 0.75), bevel=0.35)
    for sx in (-1.0, 1.0):
        shuttle.add_slab((sx * 2.95, -0.10, 0.75), (1.65, 0.14, 1.85), band=1, rot=(0, 0, sx * -12), top_scale=(0.55, 0.65))
        shuttle.add_faceted_cyl((sx * 1.45, 0.15, 4.15), 0.58, 0.42, 0.95, sides=8, band=0, rot=(90, 0, 0))
    shuttle.save(MESH_DIR / "shuttle_sleek.obj")

    dropship = ObjBuilder()
    dropship.add_lathe((0.0, 0.0, 0.0), [(0.0, 0.2), (6.8, 0.6), (8.6, 4.2), (8.2, 8.8), (5.4, 12.2), (2.2, 13.6), (0.0, 13.8)], slices=12, band=2)
    for k in range(4):
        ang = 45.0 + k * 90.0
        dropship.add_slab(rot_xyz((7.6, 1.6, 0.0), 0, ang, 0), (1.4, 2.2, 1.2), band=0, rot=(0, ang, -18), bevel=0.22)
    dropship.save(MESH_DIR / "dropship_union.obj")

    orrery = ObjBuilder()
    orrery.add_tube([(math.cos(a * math.pi / 12) * 3.2, math.sin(a * math.pi / 12) * 0.9, math.sin(a * math.pi / 12) * 3.0) for a in range(25)], 0.07, sides=6, band=1, cap=False)
    orrery.add_tube([(math.cos(a * math.pi / 12) * 2.2, -math.sin(a * math.pi / 12) * 0.8, math.sin(a * math.pi / 12) * 2.2) for a in range(25)], 0.06, sides=6, band=1, cap=False)
    orrery.save(MESH_DIR / "orrery_rings.obj")


def main():
    MESH_DIR.mkdir(parents=True, exist_ok=True)
    TEX_DIR.mkdir(parents=True, exist_ok=True)

    # 1. Paint 256x256 Heavy Metal weathered albedo + baked tangent-space normal maps (*_n.png)
    paint_mech_trim_sheet(TEX_DIR / "hull_xray.png",       "XRAY",       ( 48,  98, 178), (222, 176,  52), "brass",     (255, 246, 200, 255))
    paint_mech_trim_sheet(TEX_DIR / "hull_c6p.png",        "C6P",        (162,  62,  38), (242, 192,  28), "checkers",  (255, 238, 120, 255))
    paint_mech_trim_sheet(TEX_DIR / "hull_drdoom.png",     "DRDOOM",     ( 52, 108,  66), ( 78, 224, 152), "lightning", (215, 255, 230, 255))
    paint_mech_trim_sheet(TEX_DIR / "hull_bloodmaker.png", "BLOODMAKER", (148,  34,  38), (218, 118,  46), "coils",     (255, 224, 180, 255))
    paint_mech_trim_sheet(TEX_DIR / "hull_foenx.png",      "FOENX",      (226, 232, 236), ( 32, 158, 148), "chevrons",  ( 18,  88,  86, 255))
    paint_mech_trim_sheet(TEX_DIR / "hull_corp.png",       "CORP",       ( 72,  76,  86), (225,  48,  42), "checkers",  (255, 190, 185, 255))

    paint_bar_trim_sheet(TEX_DIR / "bar_trim.png")
    paint_cockpit_trim_sheet(TEX_DIR / "cockpit_trim.png")
    paint_neon_sign(TEX_DIR / "neon_jens.png",    "J.E.N.S.",  "COLD FUSION ON TAP", (255, 176, 40), (24, 16, 12))
    paint_neon_sign(TEX_DIR / "neon_nonukes.png", "NO NUKES",  "INDOORS PLEASE",     (255,  56, 72), (24, 12, 16))

    # 2. Build all Heavy Metal Hard-Surface Multi-Material Mechs, Big Guns & Swords, 5 Bespoke Cockpits, Bar & Ships!
    build_hard_surface_leg_meshes()
    build_five_heavy_metal_torsos_and_arms()
    build_five_heavy_metal_cockpits()
    build_rusty_reactor_bar_and_ship_meshes()

    objs = sorted(MESH_DIR.glob("*.obj"))
    pngs = sorted(TEX_DIR.glob("*.png"))
    print(f"Generated {len(objs)} Heavy Metal hard-surface .obj meshes and {len(pngs)} .png albedo/normal textures.")


if __name__ == "__main__":
    main()
