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
    """256x256 Heavy Metal Rusty Reactor trim sheet + baked tangent-space normal map (bar_trim_n.png)."""
    w, h = 256, 256
    buf = bytearray(w * h * 4)
    hm = [0.5] * (w * h)
    for y_gl in range(h):
        band = y_gl // 64
        ly = y_gl % 64
        for x in range(w):
            n = ((x * 13 + y_gl * 29) % 13) - 6
            hv = 0.5 + n * 0.008
            if band == 0:
                # Band 0: Riveted dark iron bulkhead & steel booth shells
                seam = (x % 32 < 2) or (ly < 2) or (ly > 61)
                bevel = (x % 32 == 3) or (ly == 3)
                riv = (ly in (8, 55)) and (x % 16 == 8)
                rust = 10 if ((x * 7 + y_gl * 11) % 37 < 4) else 0
                hv = 0.14 if seam else (0.94 if riv else (0.72 if bevel else 0.50 + n * 0.01))
                base = 44 if seam else (106 if riv else (82 if bevel else 64))
                c = (clamp_u8(base + rust + n), clamp_u8(base - 2 + rust // 3 + n), clamp_u8(base + 2 + n), 255)
            elif band == 1:
                # Band 1: Brushed steel (lower) & hammered aged brass (upper) pipework/trim
                spec = int(34 * math.sin((ly / 63.0) * math.pi))
                flange = (x % 64 < 3)
                is_brass = ly >= 32
                hv = 0.86 if flange else (0.52 + 0.10 * math.sin(ly * 0.55))
                base = (206 + spec, 162 + spec, 76 + spec // 2) if is_brass else (188 + spec, 196 + spec, 208 + spec)
                c = (clamp_u8(base[0] + n // 2), clamp_u8(base[1] + n // 2), clamp_u8(base[2] + n // 2), 255)
            elif band == 2:
                # Band 2: Scarred dark mahogany bar top & drink-ring scuffs
                grain = int(18 * math.sin(x * 0.10 + math.sin(ly * 0.24) * 2.6))
                ring_d = abs(math.hypot((x % 64) - 32, ly - 32) - 18.0)
                scuff = 14 if ring_d < 1.6 else 0
                edge = (ly < 4) or (ly > 59)
                hv = 0.78 if edge else (0.48 + grain * 0.006 - (0.12 if scuff else 0.0))
                if edge:
                    c = (clamp_u8(78 + n), clamp_u8(76 + n), clamp_u8(82 + n), 255)
                else:
                    c = (clamp_u8(116 + grain + scuff + n // 2), clamp_u8(48 + grain // 2 + scuff // 2), clamp_u8(28 + grain // 3 + scuff // 3), 255)
            else:
                # Band 3: Deep diamond-tufted oxblood leather with steep button dimples & stitch seams
                dx, dy = (x % 32) - 16, (ly % 32) - 16
                d = math.sqrt(dx * dx + dy * dy)
                stitch = abs(abs(dx) + abs(dy) - 16.0) < 1.35
                if d < 3.4:
                    tuft, hv = -44, 0.12
                elif stitch:
                    tuft, hv = -24, 0.26
                else:
                    pillow = math.sin(min(1.0, (d - 3.4) / 13.0) * math.pi * 0.78)
                    tuft, hv = int(20 * pillow), 0.42 + 0.44 * pillow
                c = (clamp_u8(138 + tuft + n // 2), clamp_u8(26 + tuft // 3), clamp_u8(34 + tuft // 3), 255)
            i = (y_gl * w + x) * 4
            buf[i : i + 4] = bytes(c)
            hm[y_gl * w + x] = hv
    write_png_topdown(path, w, h, buf)
    write_normal_from_height(path.with_name(path.stem + "_n.png"), w, h, hm, strength=3.0)


def paint_bar_floor_sheet(path: Path):
    """256x256 industrial oil-stained steel-plate dive-bar floor + baked normal map (bar_floor_n.png)."""
    w, h = 256, 256
    buf = bytearray(w * h * 4)
    hm = [0.5] * (w * h)
    for y_gl in range(h):
        for x in range(w):
            n = ((x * 17 + y_gl * 31) % 15) - 7
            tx, ty = x % 64, y_gl % 64
            seam = (tx < 2) or (ty < 2)
            # Diamond tread bumps on alternating metal grating tiles
            tile_alt = ((x // 64) + (y_gl // 64)) % 2 == 0
            dx, dy = (tx % 16) - 8, (ty % 16) - 8
            tread = tile_alt and ((abs(dx - dy) < 2 and abs(dx + dy) < 6) or (abs(dx + dy) < 2 and abs(dx - dy) < 6))
            oil = -10 if ((x * 5 + y_gl * 9) % 53 < 7) else 0
            hv = 0.14 if seam else (0.86 if tread else 0.48 + n * 0.008)
            base = 28 if seam else (74 if tread else 52)
            c = (clamp_u8(base + 4 + oil + n), clamp_u8(base + oil + n), clamp_u8(base + 4 + oil + n), 255)
            i = (y_gl * w + x) * 4
            buf[i : i + 4] = bytes(c)
            hm[y_gl * w + x] = hv
    write_png_topdown(path, w, h, buf)
    write_normal_from_height(path.with_name(path.stem + "_n.png"), w, h, hm, strength=2.8)


def paint_npc_atlas(path: Path):
    """256x256 neutral tintable Heavy Metal character cloth/armor/chrome/hazard atlas + normal map."""
    w, h = 256, 256
    buf = bytearray(w * h * 4)
    hm = [0.5] * (w * h)
    for y_gl in range(h):
        band = y_gl // 64
        ly = y_gl % 64
        for x in range(w):
            n = ((x * 11 + y_gl * 23) % 13) - 6
            hv = 0.5 + n * 0.008
            if band == 0:
                # Band 0: Neutral bright stitched leather / armored flight jacket (cleanly tintable via color!)
                seam = (x % 48 < 2) or (ly in (4, 59))
                stitch = (x % 48 == 4 and ly % 8 < 4) or (ly == 8 and x % 8 < 4)
                hv = 0.22 if seam else (0.76 if stitch else 0.54 + n * 0.01)
                val = 166 if seam else (246 if stitch else 222)
                c = (clamp_u8(val + n), clamp_u8(val + n), clamp_u8(val + n), 255)
            elif band == 1:
                # Band 1: Brushed cyber-chrome / armor plates & rivets (tintable to brass or silver!)
                seam = (x % 32 < 2) or (ly < 2)
                riv = (x % 16 == 8) and (ly in (10, 52))
                hv = 0.18 if seam else (0.92 if riv else 0.56 + 0.08 * math.sin(ly * 0.45))
                val = 152 if seam else (250 if riv else 218)
                c = (clamp_u8(val + n // 2), clamp_u8(val + n // 2), clamp_u8(val + n // 2), 255)
            elif band == 2:
                # Band 2: Matte sculpted skin / trousers grain (smooth neutral for clean skin/trouser tinting)
                val = 236 + n // 2
                hv = 0.50 + n * 0.004
                c = (clamp_u8(val), clamp_u8(val), clamp_u8(val), 255)
            else:
                # Band 3: High-contrast yellow-black Heavy Metal hazard stripes (C6P blast vest / airlock / bench!)
                hz = ((x + ly) // 10) % 2 == 0
                hv = 0.62 if hz else 0.42
                c = (242, 186, 28, 255) if hz else (26, 28, 32, 255)
            i = (y_gl * w + x) * 4
            buf[i : i + 4] = bytes(c)
            hm[y_gl * w + x] = hv
    write_png_topdown(path, w, h, buf)
    write_normal_from_height(path.with_name(path.stem + "_n.png"), w, h, hm, strength=2.6)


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


def paint_ship_trim_sheet(path: Path):
    """256x256 Heavy Metal spacecraft hull trim (steel-blue armor, chrome/brass, rust dropship armor, hazard stripes) + normal map."""
    w, h = 256, 256
    buf = bytearray(w * h * 4)
    hm = [0.5] * (w * h)
    for y_gl in range(h):
        band = y_gl // 64
        ly = y_gl % 64
        for x in range(w):
            n = ((x * 17 + y_gl * 29) % 15) - 7
            hv = 0.50 + n * 0.008
            if band == 0:
                # Band 0: Riveted dark steel-blue Heavy Metal hull plating + panel seams & battle scorches
                seam = (x % 64 < 3) or (ly < 3) or (ly > 60)
                riv = (x % 16 == 8) and (ly in (10, 52))
                scorch = ((x * 7 + ly * 13) % 97) < 4
                hv = 0.16 if seam else (0.94 if riv else (0.42 if scorch else 0.56 + n * 0.008))
                base = (44, 58, 76) if not seam else (24, 30, 40)
                if riv:
                    base = (138, 152, 168)
                elif scorch:
                    base = (52, 42, 38)
                c = (clamp_u8(base[0] + n), clamp_u8(base[1] + n), clamp_u8(base[2] + n), 255)
            elif band == 1:
                # Band 1: Brushed heavy ship steel / brass conduits & radiator louvers
                louver = (ly % 8 < 2) and (x % 32 > 4)
                riv = (x % 32 == 2) and (ly % 16 == 8)
                hv = 0.24 if louver else (0.92 if riv else 0.58 + 0.06 * math.sin(ly * 0.4))
                v = 116 if louver else (218 if riv else 168)
                c = (clamp_u8(v + 8 + n // 2), clamp_u8(v + 4 + n // 2), clamp_u8(v - 6 + n // 2), 255)
            elif band == 2:
                # Band 2: Weathered rust-orange Union Dropship heavy armor plates + rivets & blast burns
                seam = (x % 48 < 3) or (ly < 3) or (ly > 60)
                riv = (x % 16 == 8) and (ly in (10, 52))
                chip = ((x * 13 + ly * 5) % 83) < 5
                hv = 0.16 if seam else (0.92 if riv else (0.36 if chip else 0.54 + n * 0.01))
                base = (146, 70, 38) if not seam else (56, 30, 22)
                if riv:
                    base = (188, 156, 114)
                elif chip:
                    base = (76, 68, 66)
                c = (clamp_u8(base[0] + n), clamp_u8(base[1] + n // 2), clamp_u8(base[2] + n // 2), 255)
            else:
                # Band 3: Bold yellow-black Heavy Metal hangar/docking hazard chevrons
                hz = ((x + ly) // 12) % 2 == 0
                hv = 0.64 if hz else 0.40
                c = (242, 188, 26, 255) if hz else (22, 24, 28, 255)
            i = (y_gl * w + x) * 4
            buf[i : i + 4] = bytes(c)
            hm[y_gl * w + x] = hv
    write_png_topdown(path, w, h, buf)
    write_normal_from_height(path.with_name(path.stem + "_n.png"), w, h, hm, strength=2.8)


def paint_neon_sign(path: Path, text: str, subtext: str, tube_rgb, sub_rgb=None, frame_rgb=None, bg_rgb=(12, 10, 14)):
    w, h = 256, 96
    sub_rgb = sub_rgb or tube_rgb
    frame_rgb = frame_rgb or sub_rgb
    buf = bytearray(w * h * 4)
    for y in range(h):
        for x in range(w):
            outer = x < 4 or x >= w - 4 or y < 4 or y >= h - 4
            tube = (4 <= x < 8 or w - 8 <= x < w - 4 or 4 <= y < 8 or h - 8 <= y < h - 4)
            halo = (8 <= x < 12 or w - 12 <= x < w - 8 or 8 <= y < 12 or h - 12 <= y < h - 8)
            if outer:
                c = (18, 16, 22, 255)
            elif tube:
                c = (clamp_u8(frame_rgb[0]), clamp_u8(frame_rgb[1]), clamp_u8(frame_rgb[2]), 255)
            elif halo:
                c = (clamp_u8(bg_rgb[0] + frame_rgb[0] * 0.32), clamp_u8(bg_rgb[1] + frame_rgb[1] * 0.32), clamp_u8(bg_rgb[2] + frame_rgb[2] * 0.32), 255)
            else:
                glow = max(0.0, 1.0 - math.hypot((x - w * 0.5) / (w * 0.52), (y - h * 0.5) / (h * 0.52)))
                c = (clamp_u8(bg_rgb[0] + tube_rgb[0] * 0.16 * glow), clamp_u8(bg_rgb[1] + sub_rgb[1] * 0.16 * glow), clamp_u8(bg_rgb[2] + sub_rgb[2] * 0.18 * glow), 255)
            buf[(y * w + x) * 4 : (y * w + x) * 4 + 4] = bytes(c)
    draw_bitmap_text(buf, w, h, text, w // 2, 34 if subtext else h // 2, 4, (255, 246, 250, 255), shadow=(tube_rgb[0], tube_rgb[1], tube_rgb[2], 255))
    if subtext:
        draw_bitmap_text(buf, w, h, subtext, w // 2, 72, 2, (sub_rgb[0], sub_rgb[1], sub_rgb[2], 255), shadow=(12, 16, 22, 255))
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
    # 6. Hard-Surface Corporate Enemy Mechs (Dreadnought Enforcer + Saucer Strike-Walker!)
    # =========================================================================
    ea, em, eg = ObjBuilder(), ObjBuilder(), ObjBuilder()
    ea.add_slab((0.0, 0.58, 0.0), (2.48, 1.78, 2.08), band=2, top_scale=(0.88, 0.88), bevel=0.18, front_band=3)
    ea.add_slab((0.0, -1.35, 0.05), (1.58, 0.88, 1.48), band=0, top_scale=(1.15, 1.12), bot_scale=(0.82, 0.82), bevel=0.12)  # Full armored waist column!
    ea.add_slab((0.0, 1.98, -0.82), (1.15, 0.68, 1.05), band=0, top_scale=(0.82, 0.82), bevel=0.12)  # Recessed Cyclops head cowl
    for sx in (-1.0, 1.0):
        # Sloped yellow-black hazard shoulder pauldrons + twin bare-chrome dorsal diesel/fusion exhaust stacks!
        ea.add_slab((sx * 2.18, 2.15, 0.10), (0.98, 0.86, 1.48), band=1, rot=(0, 0, sx * -14), bevel=0.12)
        em.add_slab((sx * 2.18, 2.68, 0.10), (0.82, 0.14, 1.28), band=0, rot=(0, 0, sx * -14))
        em.add_faceted_cyl((sx * 0.92, 1.95, 1.35), 0.30, 0.26, 2.05, sides=6, band=0)
        em.add_faceted_cyl((sx * 0.92, 3.72, 1.35), 0.36, 0.36, 0.32, sides=6, band=2)
        em.add_strut((sx * 1.15, 1.25, -1.55), (sx * 1.65, 2.05, -0.95), w=0.22, h=0.22, band=0)
        eg.add_slab((sx * 1.05, 0.72, -2.02), (0.42, 0.22, 0.12), band=1)  # Crimson chest furnace slits
    eg.add_faceted_cyl((0.0, 1.95, -1.92), 0.38, 0.38, 0.22, sides=8, band=1, rot=(-90, 0, 0))  # Glowing red Cyclops eye!
    ea.save(MESH_DIR / "torso_enemy_dread.obj")
    em.save(MESH_DIR / "torso_enemy_dread_m.obj")
    eg.save(MESH_DIR / "torso_enemy_dread_g.obj")

    sa, sm, sg = ObjBuilder(), ObjBuilder(), ObjBuilder()
    sa.add_slab((0.0, -0.82, 0.0), (1.28, 1.38, 1.28), band=0, top_scale=(1.22, 1.22), bot_scale=(0.80, 0.80), bevel=0.12)  # Armored waist turret column!
    sa.add_faceted_cyl((0.0, -0.35, 0.0), 1.52, 1.52, 0.28, sides=8, band=1)    # Hazard turret ring
    sa.add_faceted_cyl((0.0, 0.45, 0.0), 2.05, 2.85, 0.82, sides=8, band=0)     # Lower armored saucer hull
    sa.add_faceted_cyl((0.0, 1.27, 0.0), 2.85, 1.45, 0.88, sides=8, band=2)     # Upper sloped saucer carapace
    sa.add_slab((0.0, 0.95, 1.95), (1.55, 0.72, 0.95), band=0, bevel=0.10)      # Rear thruster pack
    for sx in (-1.0, 1.0):
        sa.add_slab((sx * 2.25, 1.18, 0.15), (0.68, 0.28, 1.25), band=1, rot=(0, 0, sx * -10), bevel=0.06)  # Hazard wing roots
        sm.add_slab((sx * 0.95, 2.22, 0.65), (0.12, 0.78, 0.85), band=0, rot=(-24, 0, sx * -12))            # Swept chrome dorsal fins
        sm.add_faceted_cyl((sx * 0.82, 0.92, 2.75), 0.34, 0.44, 0.55, sides=6, band=0, rot=(90, 0, 0))      # Chrome vector nozzles
        sg.add_faceted_cyl((sx * 0.82, 0.92, 2.98), 0.24, 0.24, 0.16, sides=6, band=1, rot=(90, 0, 0))
    sm.add_faceted_cyl((0.0, 0.22, -1.35), 0.48, 0.36, 0.42, sides=6, band=0)  # Under-chin sensor turret
    sg.add_slab((0.0, 1.32, -2.38), (1.05, 0.20, 0.16), band=1)                # Wrap-around crimson Cylon visor!
    sg.add_slab((-1.18, 1.30, -2.02), (0.48, 0.18, 0.16), band=1, rot=(0, 28, 0))
    sg.add_slab(( 1.18, 1.30, -2.02), (0.48, 0.18, 0.16), band=1, rot=(0, -28, 0))
    sa.save(MESH_DIR / "torso_enemy_saucer.obj")
    sm.save(MESH_DIR / "torso_enemy_saucer_m.obj")
    sg.save(MESH_DIR / "torso_enemy_saucer_g.obj")

    # Corporate OVERLORD Flagship Boss Torso (Twin 6-Tube Dorsal Missile Pods + Armored Waist + Gold/Hazard Trim + Wide Crimson Visor!)
    oa, om, og = ObjBuilder(), ObjBuilder(), ObjBuilder()
    oa.add_slab((0.0, -1.35, 0.05), (1.72, 0.92, 1.58), band=0, top_scale=(1.16, 1.14), bot_scale=(0.82, 0.82), bevel=0.14)  # Flush waist turret column
    oa.add_slab((0.0, 0.68, 0.0), (2.78, 1.98, 2.28), band=2, top_scale=(1.06, 0.94), bot_scale=(0.86, 0.88), bevel=0.22, front_band=3, back_band=3)
    oa.add_slab((0.0, 2.35, -0.78), (1.28, 0.78, 1.18), band=0, top_scale=(0.84, 0.84), bevel=0.14)  # Command armored cowl
    og.add_slab((0.0, 2.35, -1.92), (0.98, 0.24, 0.14), band=1)  # Menacing wide crimson Overlord visor!
    for sx in (-1.0, 1.0):
        # Heavy sloped gold/hazard pauldrons + Towering 6-Tube Shoulder LRM Missile Pods!
        oa.add_slab((sx * 2.68, 2.05, 0.08), (1.18, 0.95, 1.65), band=1, rot=(0, 0, sx * -14), bevel=0.14)
        oa.add_slab((sx * 2.15, 3.65, 0.35), (1.05, 0.96, 1.18), band=0, bevel=0.12, front_band=3)
        for ry in (3.28, 3.98):
            for rx_off in (-0.52, 0.0, 0.52):
                om.add_faceted_cyl((sx * 2.15 + rx_off, ry, -0.82), 0.18, 0.18, 0.20, sides=6, band=2, rot=(-90, 0, 0))
                og.add_slab((sx * 2.15 + rx_off, ry, -0.92), (0.10, 0.10, 0.06), band=1)
        om.add_faceted_cyl((sx * 1.05, 2.05, 1.65), 0.36, 0.30, 2.45, sides=6, band=2)  # Quad chrome dorsal reactor stacks
        og.add_slab((sx * 1.18, 0.82, -2.24), (0.36, 0.62, 0.12), band=1)               # Twin vertical furnace core slits!
    oa.save(MESH_DIR / "torso_enemy_overlord.obj")
    om.save(MESH_DIR / "torso_enemy_overlord_m.obj")
    og.save(MESH_DIR / "torso_enemy_overlord_g.obj")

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
    # 1. Heavy Metal Angular Bulkhead Ribs + Exposed Brass Overhead Pipes + Hanging Iron Chains
    arch = ObjBuilder()
    arch_m = ObjBuilder()
    rib_pts = [(-10.4, 0.0, 0.0), (-10.4, 3.0, 0.0), (-8.4, 5.2, 0.0), (-4.4, 5.65, 0.0), (4.4, 5.65, 0.0), (8.4, 5.2, 0.0), (10.4, 3.0, 0.0), (10.4, 0.0, 0.0)]
    for i in range(len(rib_pts) - 1):
        arch.add_strut(rib_pts[i], rib_pts[i + 1], w=0.30, h=0.38, band=0)
    # Gusset knee braces on left & right haunches
    for sx in (-1.0, 1.0):
        arch.add_strut((sx * 10.2, 2.2, 0.0), (sx * 8.1, 4.9, 0.0), w=0.14, h=0.22, band=0)
        arch_m.add_slab((sx * 9.3, 3.8, 0.0), (0.28, 0.28, 0.44), band=1)
    # Exposed overhead triple brass pipe clusters running Z along the ceiling
    for px, py, pr in ((-6.8, 4.9, 0.14), (-6.3, 5.15, 0.11), (-2.2, 5.45, 0.14), (2.2, 5.45, 0.14), (5.8, 5.15, 0.18), (6.45, 4.90, 0.13)):
        arch_m.add_faceted_cyl((px, py, -2.85), pr, pr, 5.70, sides=8, band=1, rot=(90, 0, 0))
    # Draped heavy-metal iron ceiling chains framing the center nave
    arch_m.add_chain_drape([(-3.8, 5.55, 0.0), (-3.8, 4.85, 0.0), (-3.8, 4.15, 0.0)], link_r=0.08, band=0)
    arch_m.add_chain_drape([(3.8, 5.55, 0.0), (3.8, 4.80, 0.0), (3.8, 4.05, 0.0)], link_r=0.08, band=0)
    arch.save(MESH_DIR / "station_rib_arch.obj")
    arch_m.save(MESH_DIR / "station_rib_arch_m.obj")

    # 2. Chamfered 45-deg Heavy Metal L-Bar Counter + Brass Footrail + Neon Lip + Uranium Reactor Beer Tap Tower
    # Built in exact station-aligned coordinates (spawned at (0,0,0), rot=nil)
    bar = ObjBuilder()
    bar_m = ObjBuilder()
    bar_g = ObjBuilder()
    tap_g = ObjBuilder()
    # West wing (z = -9.95 .. -4.25, x = 3.20)
    bar.add_slab((3.20, 0.50, -7.10), (0.50, 0.50, 2.85), band=0, bevel=0.04)
    bar.add_slab((3.10, 1.06, -7.10), (0.64, 0.06, 2.95), band=2, bevel=0.02)
    for pz in (-9.1, -7.6, -6.1, -4.7):
        bar.add_slab((2.68, 0.52, pz), (0.04, 0.38, 0.58), band=2)  # recessed mahogany front panel
        bar_m.add_slab((2.64, 0.52, pz + 0.66), (0.05, 0.46, 0.06), band=1)  # steel/brass vertical ribs
    # 45-degree chamfered hero corner connecting (3.20, -4.25) -> (4.45, -2.95), facing SW!
    bar.add_slab((3.84, 0.50, -3.62), (0.94, 0.50, 0.52), band=0, rot=(0, -45, 0), bevel=0.04)
    bar.add_slab((3.76, 1.06, -3.54), (1.06, 0.06, 0.64), band=2, rot=(0, -45, 0), bevel=0.02)
    bar.add_slab((3.44, 0.52, -3.22), (0.64, 0.38, 0.04), band=2, rot=(0, -45, 0))
    # South wing (x = 4.45 .. 10.35, z = -2.95)
    bar.add_slab((7.40, 0.50, -2.95), (2.95, 0.50, 0.50), band=0, bevel=0.04)
    bar.add_slab((7.40, 1.06, -2.85), (3.00, 0.06, 0.64), band=2, bevel=0.02)
    for px in (5.2, 6.7, 8.2, 9.6):
        bar.add_slab((px, 0.52, -2.43), (0.58, 0.38, 0.04), band=2)
        bar_m.add_slab((px + 0.66, 0.52, -2.39), (0.06, 0.46, 0.05), band=1)
    # Back-bar lower dark steel liquor cabinets along North wall (x = 4.2 .. 9.8, z = -10.32)
    bar.add_slab((7.00, 0.55, -10.30), (2.85, 0.55, 0.38), band=0, bevel=0.03)
    bar.add_slab((7.00, 1.12, -10.26), (2.90, 0.04, 0.42), band=2)
    # Brass footrail wrapping outer perimeter of L-bar + brackets
    rail_pts = [(2.46, 0.22, -9.85), (2.46, 0.22, -4.35), (4.35, 0.22, -2.22), (10.25, 0.22, -2.22)]
    for i in range(len(rail_pts) - 1):
        bar_m.add_strut(rail_pts[i], rail_pts[i + 1], w=0.035, h=0.035, band=1)
    for bp in [(2.46, 0.22, -8.4), (2.46, 0.22, -5.6), (3.40, 0.22, -3.28), (5.8, 0.22, -2.22), (8.6, 0.22, -2.22)]:
        bar_m.add_strut(bp, (bp[0], 0.0, bp[2]), w=0.03, h=0.03, band=1)
    # Recessed under-lip neon strips (amber wings in bar_g)
    bar_g.add_slab((2.50, 0.98, -7.10), (0.03, 0.03, 2.75), band=1)
    bar_g.add_slab((7.40, 0.98, -2.26), (2.85, 0.03, 0.03), band=1)
    # Uranium-Green Reactor Beer Tap Tower perched right by the 45-degree corner (4.55, 1.12, -2.92) without blocking Jensy!
    tx, tz = 4.55, -2.92
    bar_m.add_faceted_cyl((tx, 1.12, tz), 0.26, 0.22, 0.12, sides=8, band=1)
    bar_m.add_faceted_cyl((tx, 1.72, tz), 0.24, 0.20, 0.14, sides=8, band=1)
    for ang_d in (0, 90, 180, 270):
        ar = math.radians(ang_d)
        bar_m.add_strut((tx + math.cos(ar) * 0.20, 1.22, tz + math.sin(ar) * 0.20),
                        (tx + math.cos(ar) * 0.20, 1.74, tz + math.sin(ar) * 0.20), w=0.025, h=0.025, band=1)
    # 3 curved tap handles sticking out toward bartender
    for ox, oz in ((-0.16, -0.16), (0.0, -0.22), (0.16, -0.16)):
        bar_m.add_strut((tx + ox, 1.62, tz + oz), (tx + ox * 1.8, 1.82, tz + oz * 1.8), w=0.025, h=0.025, band=1)
        bar_m.add_faceted_cyl((tx + ox * 1.9, 1.80, tz + oz * 1.9), 0.035, 0.04, 0.14, sides=6, band=1)
    tap_g.add_faceted_cyl((tx, 1.24, tz), 0.16, 0.16, 0.48, sides=8, band=1)
    bar.save(MESH_DIR / "bar_counter_curved.obj")
    bar_m.save(MESH_DIR / "bar_counter_m.obj")
    bar_g.save(MESH_DIR / "bar_counter_g.obj")
    tap_g.save(MESH_DIR / "bar_reactor_tap_g.obj")

    # 3. Battle-Scarred Mounted Corporate Mech Skull Trophy + Blazing Red Eyes
    trp = ObjBuilder()
    trp_g = ObjBuilder()
    trp.add_faceted_cyl((0.0, 0.0, -0.06), 0.56, 0.52, 0.10, sides=6, band=0, rot=(90, 0, 0))  # Hex plaque
    trp.add_slab((0.0, 0.10, 0.22), (0.34, 0.34, 0.30), band=2, top_scale=(0.86, 0.90), bot_scale=(0.72, 0.80), bevel=0.06)  # Cranium
    trp.add_slab((0.0, -0.22, 0.24), (0.22, 0.16, 0.22), band=1, bot_scale=(0.65, 0.80), bevel=0.04)  # Armored jaw
    for sx in (-1.0, 1.0):
        trp.add_slab((sx * 0.28, 0.18, 0.38), (0.12, 0.06, 0.10), band=0, rot=(0, 0, sx * -18))  # Angry brow ridge
        trp.add_spike((sx * 0.24, 0.36, 0.18), (sx * 0.48, 0.64, 0.28), radius=0.07, sides=4, band=1)  # Trophy horns
        trp.add_spike((sx * 0.12, -0.34, 0.34), (sx * 0.12, -0.46, 0.38), radius=0.035, sides=4, band=1)  # Jaw fangs
        trp_g.add_slab((sx * 0.14, 0.08, 0.48), (0.09, 0.045, 0.04), band=1, rot=(0, 0, sx * -16))  # Red glowing eyes
    trp.save(MESH_DIR / "bar_mech_trophy.obj")
    trp_g.save(MESH_DIR / "bar_mech_trophy_g.obj")

    # 4. Faceted Heavy-Metal Swivel Barstool (Oxblood leather pad + heavy chrome pedestal/footring)
    stool = ObjBuilder()
    stool_m = ObjBuilder()
    stool.add_faceted_cyl((0.0, 0.66, 0.0), 0.34, 0.36, 0.12, sides=8, band=3)
    stool_m.add_faceted_cyl((0.0, 0.0, 0.0), 0.32, 0.26, 0.07, sides=8, band=1)
    stool_m.add_faceted_cyl((0.0, 0.06, 0.0), 0.065, 0.065, 0.60, sides=8, band=1)
    ring_s = [(math.cos(a * math.pi / 4) * 0.25, 0.28, math.sin(a * math.pi / 4) * 0.25) for a in range(9)]
    for i in range(8):
        stool_m.add_strut(ring_s[i], ring_s[i + 1], w=0.022, h=0.022, band=1)
    stool.save(MESH_DIR / "barstool_round.obj")
    stool_m.save(MESH_DIR / "barstool_m.obj")

    # 5. Bolted Steel & Tufted Oxblood Leather Heavy Metal Diner Booth (replaces rounded marshmallows!)
    booth = ObjBuilder()
    booth_m = ObjBuilder()
    for sz in (-1.06, 1.06):
        sgn = 1.0 if sz > 0 else -1.0
        # Bolted steel outer shell + angled X-braced side cheeks
        booth.add_slab((0.0, 0.22, sz + sgn * 0.04), (1.32, 0.22, 0.38), band=0, bevel=0.03)
        booth.add_slab((0.0, 0.72, sz + sgn * 0.34), (1.32, 0.56, 0.10), band=0, bevel=0.03)
        for sx in (-1.30, 1.30):
            booth.add_slab((sx, 0.58, sz + sgn * 0.04), (0.06, 0.58, 0.42), band=0)
            booth_m.add_strut((sx + (0.05 if sx > 0 else -0.05), 0.14, sz - 0.30),
                              (sx + (0.05 if sx > 0 else -0.05), 1.06, sz + 0.34), w=0.03, h=0.03, band=1)
        # Deep tufted oxblood leather seat cushion (top at y = 0.48!) & angled backrest
        booth.add_slab((0.0, 0.42, sz - sgn * 0.02), (1.22, 0.07, 0.34), band=3, bevel=0.02)
        booth.add_slab((0.0, 0.80, sz + sgn * 0.22), (1.22, 0.34, 0.09), band=3, rot=(sgn * 7, 0, 0), bevel=0.02)
    # Scarred metallic table top (y = 0.78..0.86) + chrome pedestal
    booth.add_slab((0.0, 0.82, 0.0), (1.12, 0.04, 0.56), band=2, bevel=0.02)
    booth_m.add_faceted_cyl((0.0, 0.0, 0.0), 0.34, 0.24, 0.08, sides=8, band=1)
    booth_m.add_faceted_cyl((0.0, 0.06, 0.0), 0.09, 0.09, 0.72, sides=8, band=1)
    booth_m.add_slab((0.0, 0.82, 0.0), (1.15, 0.025, 0.59), band=1)  # Chrome bumper rim
    booth.save(MESH_DIR / "diner_booth.obj")
    booth_m.save(MESH_DIR / "diner_booth_m.obj")

    # 5b. Open-Front Shady Fixer Booth (single back bench at -Z + open scarred mahogany table in front so Vex is 100% visible!)
    fb = ObjBuilder()
    fb_m = ObjBuilder()
    sz, sgn = -1.06, -1.0
    fb.add_slab((0.0, 0.22, sz + sgn * 0.04), (1.36, 0.22, 0.38), band=0, bevel=0.03)
    fb.add_slab((0.0, 0.72, sz + sgn * 0.34), (1.36, 0.56, 0.10), band=0, bevel=0.03)
    for sx in (-1.34, 1.34):
        fb.add_slab((sx, 0.58, sz + sgn * 0.04), (0.06, 0.58, 0.42), band=0)
        fb_m.add_strut((sx + (0.05 if sx > 0 else -0.05), 0.14, sz - 0.30),
                       (sx + (0.05 if sx > 0 else -0.05), 1.06, sz + 0.34), w=0.03, h=0.03, band=1)
    fb.add_slab((0.0, 0.44, sz - sgn * 0.02), (1.26, 0.07, 0.36), band=3, bevel=0.02)
    fb.add_slab((0.0, 0.80, sz + sgn * 0.22), (1.26, 0.34, 0.09), band=3, rot=(sgn * 7, 0, 0), bevel=0.02)
    fb.add_slab((0.0, 0.82, 0.02), (1.20, 0.04, 0.58), band=2, bevel=0.02)
    fb_m.add_faceted_cyl((0.0, 0.0, 0.02), 0.36, 0.24, 0.08, sides=8, band=1)
    fb_m.add_faceted_cyl((0.0, 0.06, 0.02), 0.09, 0.09, 0.72, sides=8, band=1)
    fb_m.add_slab((0.0, 0.82, 0.02), (1.23, 0.025, 0.61), band=1)
    fb.save(MESH_DIR / "fixer_booth.obj")
    fb_m.save(MESH_DIR / "fixer_booth_m.obj")

    # 6. Heavy Metal Mech Refit Workbench + Hanging Wrenches + Cyan Holo Pedestal (replaces st_repair_kiosk cube!)
    rf = ObjBuilder()
    rf_m = ObjBuilder()
    rf_g = ObjBuilder()
    # Heavy bolted steel table legs & workbench slab (local back at x = -0.65, facing +X)
    for lx in (-0.58, 0.42):
        for lz in (-1.28, 1.28):
            rf.add_slab((lx, 0.46, lz), (0.08, 0.46, 0.08), band=0)
    rf.add_slab((-0.08, 0.94, 0.0), (0.62, 0.06, 1.42), band=0, bevel=0.02)
    rf.add_slab((-0.08, 0.34, 0.0), (0.50, 0.04, 1.28), band=0)  # Lower shelf
    # Steel pegboard backsplash + overhanging work lamp hood
    rf.add_slab((-0.62, 1.56, 0.0), (0.06, 0.64, 1.42), band=0)
    rf.add_slab((-0.34, 2.22, 0.0), (0.34, 0.08, 1.44), band=0, bevel=0.03)
    rf_g.add_slab((-0.30, 2.13, 0.0), (0.08, 0.03, 1.18), band=1)  # Overhead work lamp bar
    # Hanging steel wrenches on pegboard + bench vise + toolbox
    for wi in range(5):
        wz = -0.95 + wi * 0.28
        wh = 0.24 + wi * 0.035
        rf_m.add_slab((-0.54, 1.58, wz), (0.025, wh, 0.035), band=1)
        rf_m.add_faceted_cyl((-0.54, 1.58 + wh, wz), 0.06, 0.06, 0.04, sides=6, band=1, rot=(0, 0, 90))
    rf_m.add_slab((0.26, 1.08, -0.78), (0.14, 0.12, 0.16), band=1)  # Heavy bench vise
    rf.add_slab((0.05, 1.08, 0.85), (0.18, 0.11, 0.28), band=3)  # Red mechanic toolbox
    # Separate Mech Hologram Pedestal sitting beside bench at z = +2.05 (local x = -0.08, z = 2.05)
    rf.add_faceted_cyl((-0.08, 0.0, 2.05), 0.56, 0.46, 0.86, sides=8, band=0)
    rf_m.add_faceted_cyl((-0.08, 0.84, 2.05), 0.48, 0.42, 0.08, sides=8, band=1)
    rf_g.add_faceted_cyl((-0.08, 0.91, 2.05), 0.34, 0.34, 0.05, sides=8, band=1)  # Glowing cyan emitter ring
    rf.save(MESH_DIR / "bar_refit_bench.obj")
    rf_m.save(MESH_DIR / "bar_refit_bench_m.obj")
    rf_g.save(MESH_DIR / "bar_refit_bench_g.obj")

    # 7. Retro Heavy Metal CRT Arcade Cabinet (facing +X, replaces plain st_arcade_cab cube!)
    arc = ObjBuilder()
    arc_g = ObjBuilder()
    arc.add_slab((-0.05, 0.52, 0.0), (0.46, 0.52, 0.46), band=0, bevel=0.03)  # Base pedestal
    arc.add_slab((-0.14, 1.48, 0.0), (0.38, 0.48, 0.46), band=0, top_scale=(0.82, 1.0), bevel=0.03)  # Upper CRT hood
    arc.add_slab((0.36, 0.98, 0.0), (0.20, 0.08, 0.46), band=1, rot=(0, 0, -12))  # Control deck
    arc.add_slab((0.12, 2.04, 0.0), (0.28, 0.14, 0.46), band=0, rot=(0, 0, 14))  # Marquee box
    arc_g.add_slab((0.25, 1.42, 0.0), (0.04, 0.32, 0.34), band=1, rot=(0, 0, 16))  # Glowing CRT screen
    arc_g.add_slab((0.38, 2.02, 0.0), (0.03, 0.10, 0.38), band=1, rot=(0, 0, 14))  # Glowing marquee
    arc.save(MESH_DIR / "bar_arcade.obj")
    arc_g.save(MESH_DIR / "bar_arcade_g.obj")

    # 8. Bolted Heavy Metal Circular Iris Airlock (Bulkhead Frame + Protruding Brass Spoked Handwheel + Cyan Lock Arcs)
    iris = ObjBuilder()
    iris_m = ObjBuilder()
    iris_g = ObjBuilder()
    iris.add_slab((0.18, 1.85, 0.0), (0.22, 2.15, 2.25), band=0, bevel=0.06)  # Heavy wall bulkhead collar
    ring_pts = [(0.0, 1.85 + math.sin(a * math.pi / 8) * 1.72, math.cos(a * math.pi / 8) * 1.72) for a in range(17)]
    iris.add_tube(ring_pts, 0.28, sides=8, band=0, cap=False)
    iris.add_faceted_cyl((0.06, 1.85, 0.0), 1.50, 1.46, 0.18, sides=12, band=0, rot=(0, 0, 90))  # Blast door disc
    # Interlocking steel crossbars + protruding central spoked brass handwheel + 8 perimeter bolts (-X into bar!)
    iris_m.add_slab((-0.14, 1.85, 0.0), (0.06, 0.18, 1.42), band=1)
    iris_m.add_slab((-0.14, 1.85, 0.0), (0.06, 1.42, 0.18), band=1)
    iris_m.add_faceted_cyl((-0.16, 1.85, 0.0), 0.20, 0.18, 0.18, sides=8, band=1, rot=(0, 0, 90))  # Central axle hub
    wheel_pts = [(-0.30, 1.85 + math.sin(a * math.pi / 6) * 0.48, math.cos(a * math.pi / 6) * 0.48) for a in range(13)]
    iris_m.add_tube(wheel_pts, 0.055, sides=6, band=1, cap=False)  # Spoked brass locking handwheel
    for k in range(4):
        ang = k * math.pi / 2.0 + math.pi / 4.0
        iris_m.add_strut((-0.28, 1.85, 0.0), (-0.30, 1.85 + math.sin(ang) * 0.48, math.cos(ang) * 0.48), w=0.04, h=0.04, band=1)
    for k in range(8):
        ang = k * math.pi / 4.0
        iris_m.add_faceted_cyl((-0.22, 1.85 + math.sin(ang) * 1.66, math.cos(ang) * 1.66), 0.09, 0.08, 0.10, sides=6, band=1, rot=(0, 0, 90))
    # Segmented glowing perimeter status light arcs hugging the circular iris rim tangentially (-0.27 X!)
    for k in (-3, -2, -1, 1, 2, 3):
        ang = k * (math.pi / 7.5)
        iris_g.add_slab((-0.27, 1.85 + math.cos(ang) * 1.72, math.sin(ang) * 1.72), (0.04, 0.065, 0.28), band=1, rot=(math.degrees(ang), 0, 0))
    iris.save(MESH_DIR / "iris_airlock.obj")
    iris_m.save(MESH_DIR / "iris_airlock_m.obj")
    iris_g.save(MESH_DIR / "iris_airlock_g.obj")

    # 9. Bottles, Glowing Fusion-Ale Mug, Fixer Holo-Dossier & Ashtray, Ceiling Fan, Ships & Orrery
    btl = ObjBuilder()
    for ox, h_s in ((-0.28, 1.0), (0.0, 1.18), (0.28, 0.92)):
        btl.add_lathe((ox, 0.0, 0.0), [(0.0, 0.0), (0.11, 0.0), (0.12, 0.34 * h_s), (0.05, 0.46 * h_s), (0.05, 0.62 * h_s), (0.06, 0.65 * h_s), (0.0, 0.65 * h_s)], slices=10, band=1)
    btl.save(MESH_DIR / "bottle_trio.obj")

    mug = ObjBuilder()
    mug_g = ObjBuilder()
    mug.add_faceted_cyl((0.0, 0.0, 0.0), 0.075, 0.082, 0.18, sides=8, band=1)
    mug.add_strut((0.08, 0.04, 0.0), (0.13, 0.09, 0.0), w=0.014, h=0.014, band=1)
    mug.add_strut((0.13, 0.09, 0.0), (0.08, 0.14, 0.0), w=0.014, h=0.014, band=1)
    mug_g.add_faceted_cyl((0.0, 0.03, 0.0), 0.068, 0.078, 0.165, sides=8, band=1)  # Glowing foaming ale core
    mug.save(MESH_DIR / "bar_mug.obj")
    mug_g.save(MESH_DIR / "bar_mug_g.obj")

    fh = ObjBuilder()
    fh_g = ObjBuilder()
    fh.add_faceted_cyl((0.0, 0.0, 0.04), 0.22, 0.18, 0.05, sides=8, band=1)  # Holo projector disc
    fh.add_faceted_cyl((-0.66, 0.0, 0.14), 0.11, 0.12, 0.04, sides=8, band=1)  # Brass ashtray
    fh.add_strut((-0.66, 0.045, 0.14), (-0.56, 0.065, 0.20), w=0.012, h=0.012, band=2)  # Smoldering cigar
    fh_g.add_faceted_cyl((0.0, 0.045, 0.04), 0.15, 0.15, 0.025, sides=8, band=1)  # Projector lens
    fh_g.add_slab((0.58, 0.06, 0.10), (0.24, 0.015, 0.17), band=1, rot=(-16, -22, 0))  # Flat angled cyan contract slate beside planet!
    fh.save(MESH_DIR / "bar_fixer_holo.obj")
    fh_g.save(MESH_DIR / "bar_fixer_holo_g.obj")

    fan = ObjBuilder()
    fan.add_faceted_cyl((0.0, -0.10, 0.0), 0.32, 0.34, 0.22, sides=8, band=0)
    for k in range(4):
        ang = k * 90.0
        fan.add_slab(rot_xyz((1.05, 0.0, 0.0), 0, ang, 0), (0.88, 0.03, 0.20), band=1, rot=(14, ang, 0))
    fan.save(MESH_DIR / "ceiling_fan.obj")


def build_heavy_metal_spacecraft_meshes():
    """Heavy Metal hard-surface multi-material exteriors & walkable interiors for Orbital Shuttle, Jumpship, Dropship & Orbital Space."""
    # ------------------------------------------------------------------
    # 1. COREUNIT ORBITAL SHUTTLE ("IRON DART") EXTERIOR (forward -Z, stern +Z)
    # ------------------------------------------------------------------
    sh, sh_m, sh_g, sh_t = ObjBuilder(), ObjBuilder(), ObjBuilder(), ObjBuilder()
    # Chiseled armored fuselage & aggressive sloped wedge nose prow
    sh.add_slab((0.0, 0.20, 0.35), (2.10, 1.05, 3.35), band=0, top_scale=(0.72, 0.86), bot_scale=(0.88, 0.94), bevel=0.22)
    sh.add_slab((0.0, -0.06, -3.75), (1.58, 0.62, 1.45), band=0, top_scale=(0.48, 0.56), bot_scale=(0.74, 0.86), top_shift=(0.0, 0.35), bevel=0.14)
    sh.add_slab((0.0, 1.32, -0.45), (1.28, 0.38, 1.85), band=0, top_scale=(0.74, 0.78), bevel=0.12)  # Dorsal armored spine
    for sx in (-1.0, 1.0):
        # Angled Heavy Metal stubby delta wings + hazard yellow-black leading-edge strip + upturned wingtip fins!
        sh.add_slab((sx * 3.05, -0.18, 0.95), (1.55, 0.16, 1.65), band=0, rot=(0, sx * 14, sx * -10), top_scale=(0.68, 0.74), bevel=0.06)
        sh.add_slab((sx * 3.05, -0.14, -0.58), (1.42, 0.12, 0.24), band=3, rot=(0, sx * 16, sx * -10), bevel=0.03)  # Hazard edge
        sh.add_slab((sx * 4.55, 0.24, 1.45), (0.14, 0.78, 1.10), band=0, rot=(14, 0, sx * -14), top_scale=(0.8, 0.65), bevel=0.04)  # Wingtip
        sh.add_slab((sx * 1.42, 1.72, 1.95), (0.14, 0.92, 1.15), band=0, rot=(20, 0, sx * -12), top_scale=(0.7, 0.55), bevel=0.04)  # Twin dorsal fins
        sh.add_slab((sx * 2.02, 0.22, 2.45), (0.58, 0.58, 1.25), band=0, bevel=0.10)  # Armored engine nacelles
        # Heavy underside landing skids + angled hydraulic struts + stern thruster bells
        sh_m.add_slab((sx * 1.62, -1.28, 0.15), (0.24, 0.12, 2.75), band=1, bevel=0.04)
        sh_m.add_strut((sx * 1.45, -0.55, -1.25), (sx * 1.62, -1.22, -1.45), w=0.12, h=0.12, band=1)
        sh_m.add_strut((sx * 1.45, -0.55,  1.55), (sx * 1.62, -1.22,  1.65), w=0.12, h=0.12, band=1)
        sh_m.add_strut((sx * 0.58, 0.95, -2.55), (sx * 0.42, 1.34, -1.55), w=0.08, h=0.08, band=1)  # Canopy roll-cage struts
        # Twin quad thruster bells (upper + lower per side)
        for ty in (0.36, -0.22):
            sh_m.add_faceted_cyl((sx * 1.18, ty, 3.65), 0.44, 0.34, 0.95, sides=8, band=1, rot=(90, 0, 0))
            sh_t.add_faceted_cyl((sx * 1.18, ty, 4.48), 0.30, 0.18, 0.45, sides=8, band=1, rot=(90, 0, 0))
        sh_g.add_slab((sx * 4.62, 0.72, 1.55), (0.06, 0.14, 0.28), band=1)  # Wingtip amber nav strobes
    # Glowing 4-pane faceted amber cockpit canopy core + horizontal crossbar
    sh_g.add_slab((0.0, 0.88, -2.25), (0.98, 0.40, 0.92), band=1, top_scale=(0.68, 0.72), rot=(18, 0, 0), bevel=0.06)
    sh_m.add_strut((-0.92, 0.96, -2.35), (0.92, 0.96, -2.35), w=0.07, h=0.07, band=1)
    sh_m.add_strut((0.0, 0.56, -2.95), (0.0, 1.28, -1.65), w=0.07, h=0.07, band=1)
    sh.save(MESH_DIR / "shuttle_sleek.obj")
    sh_m.save(MESH_DIR / "shuttle_sleek_m.obj")
    sh_g.save(MESH_DIR / "shuttle_sleek_g.obj")
    sh_t.save(MESH_DIR / "shuttle_thruster_g.obj")

    # ------------------------------------------------------------------
    # 2. COREUNIT JUMPSHIP EXTERIOR (spawned at (0,3,-48) facing +Z toward shuttle!)
    # ------------------------------------------------------------------
    js, js_m, js_g = ObjBuilder(), ObjBuilder(), ObjBuilder()
    # Forward hollow armored hangar prow housing (z = +5..+22.5, mouth at z = +22.5 -> world z = -25.5!)
    js.add_slab((0.0,  5.2, 13.5), (8.8, 1.5, 9.0), band=0, top_scale=(0.82, 0.96), bevel=0.4)  # Upper hangar roof
    js.add_slab((0.0, -5.2, 13.5), (8.8, 1.5, 9.0), band=0, bot_scale=(0.82, 0.96), bevel=0.4)  # Lower hangar deck
    for sx in (-1.0, 1.0):
        js.add_slab((sx * 7.6, 0.0, 13.5), (1.6, 5.2, 9.0), band=0, bevel=0.4)  # Port & Starboard hangar walls
        js.add_slab((sx * 6.8, 0.0, 22.3), (0.65, 4.8, 0.55), band=3)  # Vertical yellow-black hazard mouth trim!
    js.add_slab((0.0,  4.4, 22.3), (7.4, 0.65, 0.55), band=3)  # Top hazard lip
    js.add_slab((0.0, -4.4, 22.3), (7.4, 0.65, 0.55), band=3)  # Bottom hazard lip
    # Ribbed midship battleship carrier spine (z = -24..+6) + 6 external armor bulkhead ribs
    js.add_slab((0.0, 0.0, -9.0), (7.2, 5.8, 15.5), band=0, top_scale=(0.88, 0.96), bot_scale=(0.88, 0.96), bevel=0.5)
    for rz in (-20.0, -14.5, -9.0, -3.5, 2.0, 7.5):
        js.add_slab((0.0, 0.0, rz), (8.4, 6.8, 1.15), band=0, bevel=0.3)
    # Towering dorsal armored bridge superstructure + stern engineering block
    js.add_slab((0.0, 9.2, -16.0), (4.6, 3.6, 5.8), band=0, top_scale=(0.74, 0.78), bevel=0.35)
    js_m.add_strut((0.0, 12.6, -17.0), (0.0, 18.5, -17.0), w=0.35, h=0.35, band=1)  # Comm mast
    js_m.add_strut((-2.2, 15.2, -17.0), (2.2, 15.2, -17.0), w=0.22, h=0.22, band=1)
    # Central K-F Drive Ring mounting hub collar at z = -7.0 (actual rotating octagonal ring is orb_kf_ring_m/g.obj!)
    js_m.add_faceted_cyl((0.0, 0.0, -9.0), 8.2, 8.2, 4.0, sides=8, band=1, rot=(90, 0, 0))
    # Glowing electric-cyan Hangar Bay Interior Backwall & Guide Strips facing incoming shuttle!
    js_g.add_slab((0.0, 0.0, 14.5), (6.0, 3.6, 0.4), band=1)  # Deep glowing cyan hangar core
    for sx in (-5.6, 5.6):
        js_g.add_slab((sx, -3.5, 18.5), (0.35, 0.25, 3.6), band=1)
        js_g.add_slab((sx,  3.5, 18.5), (0.35, 0.25, 3.6), band=1)
    js_g.add_slab((0.0, 10.6, -10.2), (3.4, 0.65, 0.35), band=1)  # Bridge command viewport slit
    for sx in (-3.2, 3.2):
        for sy in (-2.4, 2.4):
            js_m.add_faceted_cyl((sx, sy, -25.0), 1.9, 1.5, 2.4, sides=8, band=1, rot=(-90, 0, 0))
            js_g.add_faceted_cyl((sx, sy, -26.8), 1.3, 0.9, 0.8, sides=8, band=1, rot=(-90, 0, 0))
    js.save(MESH_DIR / "jumpship_ext.obj")
    js_m.save(MESH_DIR / "jumpship_ext_m.obj")
    js_g.save(MESH_DIR / "jumpship_ext_g.obj")

    # ------------------------------------------------------------------
    # 3. SPACE STATION EXTERIOR & JAGGED ORBITAL DEBRIS (S.pk.orbital)
    # ------------------------------------------------------------------
    st, st_m, st_g = ObjBuilder(), ObjBuilder(), ObjBuilder()
    st.add_faceted_cyl((0.0, -5.5, 0.0), 13.5, 12.2, 11.0, sides=8, band=0)  # Heavy octagonal station drum
    st.add_slab((0.0, 0.0, -10.2), (6.2, 4.4, 4.5), band=0, bevel=0.35)  # Forward docking bay collar
    st.add_slab((0.0, 0.0, -14.6), (5.2, 3.6, 0.4), band=3)  # Hazard docking ring
    for sx in (-1.0, 1.0):
        st_m.add_slab((sx * 16.8, 0.5, 0.0), (4.6, 0.55, 6.2), band=1, bevel=0.1)  # Industrial radiator wings
        st_m.add_strut((sx * 11.5, 0.5, 0.0), (sx * 15.5, 0.5, 0.0), w=0.8, h=0.8, band=1)
        st_g.add_slab((sx * 6.5, 1.2, -11.5), (1.8, 0.6, 0.3), band=1)  # Glowing station bar windows
    st_m.add_strut((0.0, 5.4, 0.0), (0.0, 12.8, 0.0), w=0.55, h=0.55, band=1)  # Comms spire
    st_g.add_slab((0.0, 12.8, 0.0), (0.8, 0.8, 0.8), band=1)  # Spire beacon
    st_g.add_slab((0.0, 0.0, -14.3), (3.6, 2.2, 0.35), band=1)  # Glowing docking bay interior
    st.save(MESH_DIR / "orb_station.obj")
    st_m.save(MESH_DIR / "orb_station_m.obj")
    st_g.save(MESH_DIR / "orb_station_g.obj")

    deb = ObjBuilder()
    deb.add_slab((0.0, 0.0, 0.0), (0.95, 0.62, 0.78), band=0, top_scale=(0.62, 0.74), bot_scale=(0.82, 0.55), rot=(18, 26, -14), bevel=0.14)
    deb.add_strut((-1.25, -0.35, 0.15), (1.35, 0.45, -0.25), w=0.18, h=0.22, band=1)
    deb.add_slab((0.45, 0.52, -0.35), (0.48, 0.36, 0.42), band=2, rot=(-22, 15, 30), bevel=0.08)
    deb.save(MESH_DIR / "orb_debris.obj")

    # ------------------------------------------------------------------
    # 4. UNION-PARODY SPHEROID DROPSHIP ("IRON EGG") EXTERIOR (origin at y = 0 ground plane!)
    # ------------------------------------------------------------------
    ds, ds_m, ds_g = ObjBuilder(), ObjBuilder(), ObjBuilder()
    # Hard-surface 12-sided beveled Heavy Metal fortress dome (Band 2 rust-orange armor skirt + Band 0 gunmetal dome!)
    ds.add_faceted_cyl((0.0, 2.4, 0.0), 6.2, 8.8, 3.0, sides=12, band=2)  # Lower rust-orange sloped armor skirt
    ds.add_faceted_cyl((0.0, 5.4, 0.0), 8.8, 7.6, 3.4, sides=12, band=0)  # Midship gunmetal battle belt
    ds.add_faceted_cyl((0.0, 8.8, 0.0), 7.6, 4.4, 2.6, sides=12, band=0)  # Upper sloped armored cap
    ds.add_faceted_cyl((0.0, 11.4, 0.0), 3.6, 2.8, 1.8, sides=12, band=0)  # Dorsal armored bridge cupola
    for k in range(12):
        ang = k * (math.pi / 6.0)
        ds.add_slab((math.cos(ang) * 8.4, 5.4, math.sin(ang) * 8.4), (0.35, 2.2, 0.72), band=0, rot=(0, -math.degrees(ang), 0), bevel=0.06)
    ds.add_slab((0.0, 3.4, -7.8), (3.2, 2.2, 1.2), band=3, bevel=0.14)  # Ventral mech bay hazard collar
    # 4 massive articulated hydraulic landing strut legs with clawed feet planted on y = 0.0!
    for k in range(4):
        ang = math.radians(45.0 + k * 90.0)
        ca, sa = math.cos(ang), math.sin(ang)
        ds_m.add_strut((ca * 6.4, 3.8, sa * 6.4), (ca * 8.8, 1.5, sa * 8.8), w=0.85, h=0.85, band=1)  # Upper hydraulic thigh
        ds_m.add_strut((ca * 8.8, 1.5, sa * 8.8), (ca * 9.5, 0.25, sa * 9.5), w=0.68, h=0.68, band=1)  # Lower leg piston
        ds_m.add_faceted_cyl((ca * 8.8, 1.15, sa * 8.8), 0.72, 0.72, 0.75, sides=6, band=1)  # Knee drum
        ds_m.add_slab((ca * 9.6, 0.22, sa * 9.6), (1.35, 0.24, 1.35), band=1, rot=(0, -math.degrees(ang), 0), bevel=0.08)  # Blast foot
        # 4 ventral fusion thruster bells + glowing plasma cores underneath!
        ds_m.add_faceted_cyl((ca * 3.8, 1.55, sa * 3.8), 1.45, 1.10, 1.15, sides=8, band=1)
        ds_g.add_faceted_cyl((ca * 3.8, 1.32, sa * 3.8), 1.05, 0.78, 0.45, sides=8, band=1)
        # Upper shoulder point-defense turrets
        ds_m.add_slab((ca * 5.8, 10.1, sa * 5.8), (0.65, 0.48, 0.65), band=1, rot=(0, -math.degrees(ang), 0))
        ds_m.add_strut((ca * 6.1, 10.2, sa * 6.1), (ca * 7.6, 10.4, sa * 7.6), w=0.14, h=0.14, band=1)
    # Blazing orange bridge cupola wrap-around viewport slit + dorsal antenna spire!
    ds_g.add_faceted_cyl((0.0, 12.05, 0.0), 3.35, 3.18, 0.45, sides=12, band=1)
    ds_m.add_strut((0.0, 13.1, 0.0), (0.0, 16.4, 0.0), w=0.22, h=0.22, band=1)
    ds.save(MESH_DIR / "dropship_union.obj")
    ds_m.save(MESH_DIR / "dropship_union_m.obj")
    ds_g.save(MESH_DIR / "dropship_union_g.obj")

    # ------------------------------------------------------------------
    # 5. ORBITAL SHUTTLE WALKABLE INTERIOR (7.5 x 3.6 x 10.5m, X -3.75..3.75, Y 0..3.6, Z -5.25..5.25)
    # ------------------------------------------------------------------
    srib, srib_m = ObjBuilder(), ObjBuilder()
    # Full dark riveted ceiling hull deck (y = 3.55) so interior is sealed tight
    srib.add_slab((0.0, 3.56, 0.0), (3.65, 0.12, 5.15), band=0)
    # 4 heavy angled steel fuselage arch ribs (avoiding z = -1.2..+1.2 side windows!)
    for rz in (-3.45, -1.65, 1.65, 3.55):
        for sx in (-1.0, 1.0):
            srib.add_slab((sx * 3.52, 1.25, rz), (0.20, 1.25, 0.22), band=0, bevel=0.03)
            srib.add_strut((sx * 3.48, 2.45, rz), (sx * 2.55, 3.45, rz), w=0.24, h=0.24, band=0)
        srib.add_slab((0.0, 3.42, rz), (2.60, 0.14, 0.22), band=0, bevel=0.03)
    # Overhead brass hydraulic ceiling pipes & conduits
    for sx in (-1.95, -1.60, 1.60, 1.95):
        srib_m.add_strut((sx, 3.30, -4.60), (sx, 3.30, 4.65), w=0.06, h=0.06, band=1)
    srib.save(MESH_DIR / "shuttle_ribs.obj")
    srib_m.save(MESH_DIR / "shuttle_ribs_m.obj")

    # Heavy beveled 3-pane armored windshield roll-cage (z = -4.76, cleanly 0.24m proud of portal at z = -5.0!) + side/aft frames
    swf = ObjBuilder()
    swf.add_slab((0.0, 3.24, -4.76), (2.64, 0.16, 0.16), band=0, bevel=0.03)  # Top windshield brow
    swf.add_slab((0.0, 1.16, -4.76), (2.64, 0.14, 0.18), band=0, bevel=0.03)  # Bottom sill
    for sx in (-1.0, 1.0):
        swf.add_slab((sx * 2.48, 2.20, -4.76), (0.18, 1.14, 0.16), band=0, bevel=0.03)  # Outer pillars
        # Iconic Heavy Metal angled diagonal mullions splitting windshield into 3 trapezoidal panes!
        swf.add_strut((sx * 1.16, 1.18, -4.74), (sx * 0.84, 3.22, -4.74), w=0.18, h=0.18, band=0)
        # Side viewport frames (x = +-3.46, y = 1.3..2.7, z = -1.2..+1.2)
        swf.add_slab((sx * 3.44, 2.74, 0.0), (0.14, 0.10, 1.34), band=0)
        swf.add_slab((sx * 3.44, 1.26, 0.0), (0.14, 0.10, 1.34), band=0)
        swf.add_slab((sx * 3.44, 2.00, -1.24), (0.14, 0.78, 0.10), band=0)
        swf.add_slab((sx * 3.44, 2.00,  1.24), (0.14, 0.78, 0.10), band=0)
        # Aft boarding hatch frame pillars (z = +5.02, door width 1.8m, height 2.3m)
        swf.add_slab((sx * 0.98, 1.18, 5.02), (0.14, 1.18, 0.16), band=0)
    swf.add_slab((0.0, 2.40, 5.02), (1.14, 0.14, 0.16), band=3)  # Aft hazard door header!
    swf.save(MESH_DIR / "shuttle_win_frame.obj")

    # Sculpted Heavy Metal Shuttle Flight Deck Console (z = -4.25..-5.00, y = 0..1.14 strictly below windshield!)
    shlm, shlm_m, shlm_g = ObjBuilder(), ObjBuilder(), ObjBuilder()
    shlm.add_slab((0.0, 0.44, -4.65), (2.28, 0.44, 0.46), band=0, bevel=0.05)  # Main console steel base
    shlm.add_slab((0.0, 0.96, -4.56), (2.26, 0.16, 0.50), band=0, rot=(-16, 0, 0), bevel=0.04)  # Sloped upper instrument hood
    for sx in (-1.0, 1.0):
        shlm.add_slab((sx * 2.15, 0.64, -4.18), (0.42, 0.56, 0.52), band=0, rot=(0, sx * -24, 0), bevel=0.04)  # Wrap side wings
    shlm.add_slab((0.0, 3.30, -4.62), (1.55, 0.12, 0.24), band=0, bevel=0.03)  # Overhead toggle-switch header
    # Brass throttle quadrant housing + yoke column + overhead toggle switches
    shlm_m.add_slab((0.92, 1.04, -4.18), (0.26, 0.10, 0.28), band=1, bevel=0.02)
    shlm_m.add_faceted_cyl((0.0, 0.56, -4.08), 0.11, 0.10, 0.46, sides=8, band=1, rot=(-24, 0, 0))
    for k in range(5):
        shlm_m.add_faceted_cyl((-0.60 + k * 0.30, 3.16, -4.56), 0.02, 0.02, 0.12, sides=6, band=1)
    # Calibrated CRTs & Gauges angled cleanly toward pilot camera (Band 2 radar CRT + analog dials!)
    shlm_g.add_slab((-0.82, 1.12, -4.34), (0.44, 0.26, 0.03), band=2, rot=(-36, 12, 0))  # Port Cyan Radar CRT
    shlm_g.add_slab(( 0.00, 1.12, -4.40), (0.30, 0.22, 0.03), band=2, rot=(-34,  0, 0))  # Center Attitude Indicator
    shlm_g.add_slab(( 0.86, 1.12, -4.34), (0.44, 0.24, 0.03), band=2, rot=(-36, -12, 0))  # Starboard Thruster Gauges
    shlm.save(MESH_DIR / "shuttle_helm.obj")
    shlm_m.save(MESH_DIR / "shuttle_helm_m.obj")
    shlm_g.save(MESH_DIR / "shuttle_helm_g.obj")

    # Aft Shuttle Cabin Jump-Seats, Bolted Wall Lockers & Supply Crates (tucked at x = +-3.12, clear of center aisle!)
    sp, sp_m = ObjBuilder(), ObjBuilder()
    for sx in (-1.0, 1.0):
        # Bolted wall cabinet + 2 jump seats + bolted cargo crate
        sp.add_slab((sx * 3.30, 2.15, -2.55), (0.34, 0.72, 0.78), band=0, bevel=0.03)
        sp.add_slab((sx * 3.22, 0.56,  2.35), (0.42, 0.48, 0.74), band=0, bevel=0.04)  # Jump seat base
        sp.add_slab((sx * 3.45, 1.18,  2.35), (0.14, 0.56, 0.72), band=2, bevel=0.03)  # Padded seat back
        sp.add_slab((sx * 3.05, 0.42,  3.85), (0.56, 0.42, 0.56), band=3, bevel=0.04)  # Hazard-striped cargo crate!
        sp_m.add_strut((sx * 3.20, 2.85, -3.20), (sx * 3.20, 2.85, 4.40), w=0.05, h=0.05, band=1)  # Overhead grab rail
    sp.save(MESH_DIR / "shuttle_props.obj")
    sp_m.save(MESH_DIR / "shuttle_props_m.obj")

    # ------------------------------------------------------------------
    # 6. COREUNIT JUMPSHIP SUBMARINE COMMAND BRIDGE & SHUTTLE BAY (26 x 6.8 x 30m)
    # ------------------------------------------------------------------
    jrib, jrib_m = ObjBuilder(), ObjBuilder()
    for sx in (-1.0, 1.0):
        jrib.add_slab((sx * 12.55, 2.25, 0.0), (0.55, 2.25, 0.72), band=0, bevel=0.08)
        jrib.add_strut((sx * 12.45, 4.35, 0.0), (sx * 9.20, 6.45, 0.0), w=0.62, h=0.68, band=0)
        jrib_m.add_strut((sx * 10.60, 5.55, -2.8), (sx * 10.60, 5.55, 2.8), w=0.14, h=0.14, band=1)  # Longitudinal brass pipes
    jrib.add_slab((0.0, 6.48, 0.0), (9.45, 0.34, 0.72), band=0, bevel=0.08)
    jrib.save(MESH_DIR / "js_rib_arch.obj")
    jrib_m.save(MESH_DIR / "js_rib_arch_m.obj")

    # Octagonal Bolted Steel Solar System Orrery Holo-Table Pedestal (y = 0..0.95m, sits under golden sun & rings!)
    ob, ob_m, ob_g = ObjBuilder(), ObjBuilder(), ObjBuilder()
    ob.add_faceted_cyl((0.0, 0.0, 0.0), 2.25, 2.05, 0.72, sides=8, band=0)  # Heavy bolted octagonal base
    ob.add_faceted_cyl((0.0, 0.72, 0.0), 1.85, 1.65, 0.22, sides=8, band=0)  # Upper stepped rim
    ob_m.add_faceted_cyl((0.0, 0.90, 0.0), 1.56, 1.48, 0.08, sides=8, band=1)  # Brass compass ring bezel
    for k in range(8):
        ang = k * math.pi / 4.0
        ob_m.add_slab((math.cos(ang) * 2.16, 0.38, math.sin(ang) * 2.16), (0.14, 0.36, 0.22), band=1, rot=(0, -math.degrees(ang), 0))
    ob_g.add_faceted_cyl((0.0, 0.95, 0.0), 1.28, 1.28, 0.05, sides=8, band=1)  # Blazing golden holo emitter disc!
    ob.save(MESH_DIR / "js_orrery_base.obj")
    ob_m.save(MESH_DIR / "js_orrery_base_m.obj")
    ob_g.save(MESH_DIR / "js_orrery_base_g.obj")

    # Upgraded 3-Ring Brass Solar System Orrery Gimbal (replaces thin 2-ring tube)
    orr = ObjBuilder()
    orr.add_tube([(math.cos(a * math.pi / 12) * 3.1,  math.sin(a * math.pi / 12) * 0.95, math.sin(a * math.pi / 12) * 2.9) for a in range(25)], 0.08, sides=6, band=1, cap=False)
    orr.add_tube([(math.cos(a * math.pi / 12) * 2.2, -math.sin(a * math.pi / 12) * 0.85, math.sin(a * math.pi / 12) * 2.1) for a in range(25)], 0.07, sides=6, band=1, cap=False)
    orr.add_tube([(math.cos(a * math.pi / 12) * 1.45, math.sin(a * math.pi / 12) * 1.10, math.cos(a * math.pi / 12) * 0.65) for a in range(25)], 0.055, sides=6, band=1, cap=False)
    orr.save(MESH_DIR / "orrery_rings.obj")

    # Heavy Metal Jumpship Command Consoles (Jump Nav & K-F Reactor Engineering) + Swivel Chair
    jc, jc_m, jc_g = ObjBuilder(), ObjBuilder(), ObjBuilder()
    jc.add_slab((0.0, 0.45, 0.0), (1.35, 0.45, 0.62), band=0, bevel=0.05)  # Armored desk body
    jc.add_slab((0.0, 1.02, -0.18), (1.38, 0.24, 0.48), band=0, rot=(-26, 0, 0), bevel=0.04)  # Sloped CRT cowl
    jc.add_slab((0.0, 0.48, 1.02), (0.34, 0.08, 0.34), band=0, bevel=0.02)  # Bridge chair seat
    jc.add_slab((0.0, 0.88, 1.28), (0.34, 0.36, 0.09), band=0, bevel=0.02)  # Chair backrest
    jc_m.add_faceted_cyl((0.0, 0.0, 1.02), 0.28, 0.22, 0.44, sides=8, band=1)  # Chair pedestal
    jc_m.add_strut((0.92, 0.92, 0.14), (0.92, 1.38, -0.08), w=0.05, h=0.05, band=1)  # Giant brass Hyper-Jump lever!
    jc_m.add_faceted_cyl((0.92, 1.38, -0.08), 0.08, 0.08, 0.24, sides=6, band=1, rot=(0, 0, 90))
    jc_g.add_slab((-0.44, 1.12, -0.05), (0.48, 0.26, 0.04), band=2, rot=(-28, 0, 0))  # Main CRT screen
    jc_g.add_slab(( 0.40, 1.12, -0.05), (0.34, 0.24, 0.04), band=2, rot=(-28, 0, 0))  # Aux telemetry CRT
    jc.save(MESH_DIR / "js_console.obj")
    jc_m.save(MESH_DIR / "js_console_m.obj")
    jc_g.save(MESH_DIR / "js_console_g.obj")

    # Octagonal Hazard Shuttle Landing Deck Collar + Cyan Guidance Beacons (z = +11.2)
    jpad, jpad_g = ObjBuilder(), ObjBuilder()
    jpad.add_faceted_cyl((0.0, 0.0, 0.0), 4.45, 4.15, 0.14, sides=8, band=3)  # Hazard-striped landing octagon
    jpad.add_faceted_cyl((0.0, 0.14, 0.0), 3.45, 3.40, 0.04, sides=8, band=0)  # Inner steel deck plate
    for k in range(8):
        ang = k * math.pi / 4.0 + math.pi / 8.0
        jpad_g.add_slab((math.cos(ang) * 3.85, 0.18, math.sin(ang) * 3.85), (0.28, 0.06, 0.14), band=1, rot=(0, -math.degrees(ang), 0))
    jpad.save(MESH_DIR / "js_pad.obj")
    jpad_g.save(MESH_DIR / "js_pad_g.obj")

    # ------------------------------------------------------------------
    # 7. UNION DROPSHIP CATHEDRAL MECH BAY & RE-ENTRY BRIDGE (22 x 12 x 26m)
    # ------------------------------------------------------------------
    drib, drib_m, drib_g = ObjBuilder(), ObjBuilder(), ObjBuilder()
    for sx in (-1.0, 1.0):
        drib.add_slab((sx * 10.65, 3.60, 0.0), (0.48, 3.60, 0.68), band=0, bevel=0.08)  # Lower cathedral buttress
        drib.add_strut((sx * 10.55, 7.10, 0.0), (sx * 6.80, 11.45, 0.0), w=0.68, h=0.72, band=0)  # Upper vault curve
        drib_m.add_strut((sx * 8.40, 9.60, -2.9), (sx * 8.40, 9.60, 2.9), w=0.16, h=0.16, band=1)  # Overhead conduits
    drib.add_slab((0.0, 11.52, 0.0), (7.10, 0.42, 0.68), band=0, bevel=0.08)
    # Overhead yellow-black hazard gantry hoist crane beam + hanging iron chains + crimson drop-warning strobes!
    drib.add_slab((0.0, 9.85, 0.0), (7.60, 0.34, 0.46), band=3, bevel=0.05)  # Hazard hoist crane girder!
    drib_m.add_slab((-1.80, 9.40, 0.0), (0.68, 0.36, 0.56), band=1, bevel=0.04)  # Hoist winch trolley
    for cx, ch in ((-1.95, 2.4), (-1.65, 2.4), (2.45, 1.8)):
        drib_m.add_strut((cx, 9.40, 0.0), (cx, 9.40 - ch, 0.0), w=0.07, h=0.07, band=1)  # Hanging steel hoist chains
    drib_m.add_faceted_cyl((-1.80, 6.85, 0.0), 0.22, 0.16, 0.36, sides=6, band=1)  # Heavy winch hook block
    for sx in (-3.2, 3.2):
        drib_g.add_slab((sx, 10.30, 0.0), (0.36, 0.16, 0.24), band=1)  # Crimson overhead drop warning strobes!
    drib.save(MESH_DIR / "ds_rib_arch.obj")
    drib_m.save(MESH_DIR / "ds_rib_arch_m.obj")
    drib_g.save(MESH_DIR / "ds_rib_arch_g.obj")

    # Heavy Bolted Mech Gantry Clamp Bay Frame (origin at mech center, facing +X into aisle; rotated 180 for starboard!)
    mb, mb_m, mb_g = ObjBuilder(), ObjBuilder(), ObjBuilder()
    for sz in (-2.45, 2.45):
        mb.add_slab((-1.85, 3.90, sz), (0.48, 3.90, 0.36), band=0, bevel=0.05)  # Rear clamp stanchions
        mb.add_strut((-1.75, 7.65, sz), (1.35, 7.65, sz), w=0.38, h=0.42, band=0)  # Overhead gantry bracket arms
        mb_m.add_strut((-1.65, 4.40, sz), (-0.45, 4.40, sz * 0.72), w=0.14, h=0.14, band=1)  # Hydraulic mech shoulder clamp arms
    mb.add_slab((-1.85, 7.75, 0.0), (0.44, 0.38, 2.75), band=0, bevel=0.05)  # Overhead bay lintel beam
    mb.add_slab((1.15, 7.65, 0.0), (0.32, 0.28, 2.70), band=3, bevel=0.04)  # Hazard-striped front gantry brow!
    # Steel maintenance catwalk ladder & overhead warm-amber bay lamp hood
    for ly in (1.2, 2.2, 3.2, 4.2, 5.2, 6.2):
        mb_m.add_strut((-1.55, ly, -2.05), (-1.55, ly, -1.35), w=0.05, h=0.05, band=1)
    mb_m.add_faceted_cyl((0.95, 7.18, 0.0), 0.44, 0.22, 0.36, sides=8, band=1)  # Bay spotlight shade
    mb_g.add_faceted_cyl((0.95, 7.06, 0.0), 0.34, 0.34, 0.12, sides=8, band=1)  # Glowing amber bay spotlight lens!
    mb.save(MESH_DIR / "ds_mech_bay.obj")
    mb_m.save(MESH_DIR / "ds_mech_bay_m.obj")
    mb_g.save(MESH_DIR / "ds_mech_bay_g.obj")

    # Wrap-Around Heavy Metal Dropship Re-Entry Bridge Helm Console (placed at (0,0,-10.6), clear of (0,-9.0) trigger!)
    dh, dh_m, dh_g = ObjBuilder(), ObjBuilder(), ObjBuilder()
    dh.add_slab((0.0, 0.48, -0.55), (2.45, 0.48, 0.56), band=0, bevel=0.06)  # Heavy bridge desk pedestal
    dh.add_slab((0.0, 1.05, -0.50), (2.52, 0.18, 0.58), band=0, rot=(-16, 0, 0), bevel=0.04)  # Sloped re-entry dash
    for sx in (-1.0, 1.0):
        dh.add_slab((sx * 2.48, 0.62, 0.22), (0.52, 0.62, 0.85), band=0, rot=(0, sx * -20, 0), bevel=0.05)  # Angled side wings
    dh.add_slab((0.0, 4.42, -1.65), (2.85, 0.24, 0.36), band=0, bevel=0.04)  # Overhead bridge instrument visor
    dh_m.add_slab((0.0, 1.18, -0.20), (0.48, 0.10, 0.24), band=1, bevel=0.02)  # Center throttle quadrant housing
    dh_m.add_strut((-2.2, 1.15, 0.95), (-2.2, 0.0, 0.95), w=0.09, h=0.09, band=1)
    dh_m.add_strut(( 2.2, 1.15, 0.95), ( 2.2, 0.0, 0.95), w=0.09, h=0.09, band=1)
    # Calibrated Re-Entry CRTs (Band 2 cockpit_trim!) + overhead telemetry screens
    dh_g.add_slab((-1.15, 1.24, -0.32), (0.68, 0.34, 0.04), band=2, rot=(-38,  12, 0))  # Port Radar CRT
    dh_g.add_slab(( 0.00, 1.24, -0.40), (0.56, 0.30, 0.04), band=2, rot=(-36,   0, 0))  # Center Drop Horizon CRT
    dh_g.add_slab(( 1.15, 1.24, -0.32), (0.68, 0.34, 0.04), band=2, rot=(-38, -12, 0))  # Stbd Thermal CRT
    for sx in (-1.35, 0.0, 1.35):
        dh_g.add_slab((sx, 4.38, -1.42), (0.52, 0.16, 0.05), band=2, rot=(18, 0, 0))  # Overhead re-entry CRTs!
    dh.save(MESH_DIR / "ds_helm.obj")
    dh_m.save(MESH_DIR / "ds_helm_m.obj")
    dh_g.save(MESH_DIR / "ds_helm_g.obj")

    # Armored 3-Pane Upper Re-Entry Bridge Windshield Frame (34x20x36m Dropship: z=-17.62, y=4.3..7.7!) + Side/Aft Mech Frames
    dwf = ObjBuilder()
    dwf.add_slab((0.0, 7.82, -17.60), (4.95, 0.28, 0.28), band=0, bevel=0.06)  # Top windshield lintel
    dwf.add_slab((0.0, 4.18, -17.60), (4.95, 0.24, 0.28), band=0, bevel=0.06)  # Bottom sill
    for sx in (-1.0, 1.0):
        dwf.add_slab((sx * 4.74, 6.00, -17.60), (0.28, 1.92, 0.28), band=0, bevel=0.06)  # Outer pillars
        # Iconic Heavy Metal angled trapezoid mullions dividing the re-entry windshield into 3 panes!
        dwf.add_strut((sx * 2.24, 4.22, -17.56), (sx * 1.66, 7.78, -17.56), w=0.24, h=0.26, band=0)
        # Side viewport frames (x = +-16.64, y = 1.3..3.5, z = -2.2..+2.2)
        dwf.add_slab((sx * 16.64, 3.60, 0.0), (0.24, 0.18, 2.50), band=0)
        dwf.add_slab((sx * 16.64, 1.20, 0.0), (0.24, 0.18, 2.50), band=0)
        # Giant aft mech-ramp bulkhead frame (z = +17.60, 8.0m wide x 6.4m tall!)
        dwf.add_slab((sx * 4.30, 3.30, 17.60), (0.42, 3.30, 0.36), band=0)
    dwf.add_slab((0.0, 6.65, 17.60), (4.75, 0.38, 0.38), band=3)  # Aft hazard mech blast-ramp header!
    dwf.save(MESH_DIR / "ds_win_frame.obj")


def build_heavy_metal_bar_characters():
    """Articulated hard-surface multi-material Heavy Metal NPCs (Bitchin' Jensy, Vex, and 5 CoreUnit Pilots)."""
    # 1. Shared Standing Legs (y = 0.0 .. 0.90) & Seated Legs (seat at y = 0.48, torso mount at y = 0.50!)
    st = ObjBuilder()
    st.add_slab((0.0, 0.84, 0.0), (0.21, 0.10, 0.14), band=0, bevel=0.02)
    for sx in (-1.0, 1.0):
        st.add_slab((sx * 0.13, 0.58, 0.0), (0.095, 0.22, 0.10), band=2, bot_scale=(0.86, 0.86), bevel=0.02)
        st.add_slab((sx * 0.14, 0.39, -0.05), (0.085, 0.07, 0.06), band=1)  # Armored knee pad
        st.add_slab((sx * 0.14, 0.22, 0.01), (0.085, 0.18, 0.095), band=0, bevel=0.02)
        st.add_slab((sx * 0.14, 0.06, -0.05), (0.09, 0.06, 0.15), band=0, bevel=0.02)  # Chunky boot
    st.save(MESH_DIR / "npc_legs_stand.obj")

    sit = ObjBuilder()
    sit.add_slab((0.0, 0.50, 0.02), (0.22, 0.09, 0.16), band=0, bevel=0.02)
    for sx in (-1.0, 1.0):
        sit.add_slab((sx * 0.13, 0.49, -0.18), (0.09, 0.08, 0.22), band=2, bevel=0.02)  # Horizontal thigh along -Z
        sit.add_slab((sx * 0.14, 0.46, -0.38), (0.08, 0.07, 0.06), band=1)  # Knee pad
        sit.add_slab((sx * 0.14, 0.24, -0.35), (0.08, 0.20, 0.085), band=0, bevel=0.02)  # Shin down to floor/footring
        sit.add_slab((sx * 0.14, 0.06, -0.41), (0.085, 0.06, 0.14), band=0, bevel=0.02)  # Boot
    sit.save(MESH_DIR / "npc_legs_sit.obj")

    # 2. Shared Faceted Heavy Metal Head (origin at neck base y = 0.0, crown at y = 0.34, facing -Z)
    hd = ObjBuilder()
    hd.add_faceted_cyl((0.0, 0.0, 0.0), 0.075, 0.07, 0.10, sides=8, band=2)  # Neck
    hd.add_slab((0.0, 0.21, 0.0), (0.115, 0.135, 0.12), band=2, top_scale=(1.04, 1.02), bot_scale=(0.76, 0.84), bevel=0.035)  # Jaw & skull
    hd.add_slab((0.0, 0.20, -0.125), (0.022, 0.042, 0.03), band=2)  # Nose ridge
    hd.save(MESH_DIR / "npc_head.obj")

    # 2 Hair Silhouettes (swept pompadour/commander/pilot hair + buzzcut/mohawk ridge; C6P is bald!)
    hs = ObjBuilder()
    hs.add_slab((0.0, 0.32, 0.01), (0.125, 0.065, 0.135), band=0, top_scale=(0.88, 0.92), top_shift=(0.0, 0.04), bevel=0.02)
    hs.add_slab((0.0, 0.24, 0.09), (0.118, 0.11, 0.055), band=0, bevel=0.02)
    hs.save(MESH_DIR / "npc_hair_swept.obj")

    hb = ObjBuilder()
    hb.add_slab((0.0, 0.33, 0.0), (0.075, 0.05, 0.12), band=0, bevel=0.02)  # High buzz / mohawk ridge
    hb.add_slab((0.0, 0.12, -0.09), (0.08, 0.045, 0.04), band=0)  # Beard / goatee chin guard
    hb.save(MESH_DIR / "npc_hair_buzz.obj")

    # 4 Cyber-Eyewear Visors (origin at neck base matching npc_head, eyes at y = 0.23, z = -0.125)
    vw = ObjBuilder()
    vw.add_slab((0.0, 0.23, -0.12), (0.122, 0.042, 0.045), band=1, bevel=0.01)  # Wide visor (Jensy / FOENX)
    vw.save(MESH_DIR / "npc_visor_wide.obj")

    vs = ObjBuilder()
    for sx in (-1.0, 1.0):
        vs.add_slab((sx * 0.055, 0.23, -0.122), (0.048, 0.032, 0.028), band=1, rot=(0, sx * 12, sx * -10))  # Angular shades (Vex / DRDOOM)
    vs.save(MESH_DIR / "npc_visor_shades.obj")

    vm = ObjBuilder()
    vm.add_slab((0.062, 0.23, -0.125), (0.046, 0.036, 0.03), band=1)  # Single tactical eyepiece (XRAY)
    vm.save(MESH_DIR / "npc_visor_monocle.obj")

    vg = ObjBuilder()
    for sx in (-1.0, 1.0):
        vg.add_faceted_cyl((sx * 0.055, 0.23, -0.105), 0.042, 0.042, 0.05, sides=8, band=1, rot=(90, 0, 0))  # Chunky goggles (C6P / BLOODMAKER)
    vg.save(MESH_DIR / "npc_visor_goggles.obj")

    # 3. Shared Faceted Arms (origin at shoulder joint (0,0,0), hanging down/forward along -Y/-Z) & Hand Props
    arm = ObjBuilder()
    arm.add_slab((0.0, -0.14, 0.0), (0.075, 0.16, 0.08), band=0, bevel=0.02)  # Upper sleeve / bicep
    arm.add_slab((0.0, -0.34, -0.12), (0.068, 0.07, 0.18), band=0, rot=(-16, 0, 0), bevel=0.02)  # Forearm reaching forward
    arm.add_slab((0.0, -0.36, -0.31), (0.055, 0.055, 0.075), band=1, bevel=0.015)  # Gloved fist
    arm.save(MESH_DIR / "npc_arm.obj")

    cyb = ObjBuilder()
    cyb.add_faceted_cyl((0.0, -0.02, 0.0), 0.095, 0.085, 0.12, sides=8, band=1, rot=(0, 0, 90))  # Chrome shoulder joint
    cyb.add_slab((0.0, -0.15, 0.0), (0.085, 0.16, 0.085), band=1, bevel=0.02)  # Piston bicep
    cyb.add_slab((0.0, -0.34, -0.13), (0.082, 0.078, 0.19), band=1, rot=(-14, 0, 0), bevel=0.02)  # Bulky chrome forearm
    cyb.add_slab((0.0, -0.35, -0.33), (0.065, 0.065, 0.085), band=1, bevel=0.015)  # Cyber claw hand
    cyb.save(MESH_DIR / "npc_arm_cyber.obj")

    wr = ObjBuilder()
    wr.add_slab((0.0, 0.0, -0.12), (0.025, 0.032, 0.22), band=1)
    wr.add_faceted_cyl((0.0, 0.0, -0.34), 0.08, 0.08, 0.04, sides=6, band=1)
    wr.save(MESH_DIR / "npc_wrench.obj")

    # 4. Seven Bespoke Multi-Material Heavy Metal Character Torsos (origin at waist y = 0.0, neck at y = 0.56!)
    def save_torso(tag, a, m, g):
        a.save(MESH_DIR / f"npc_{tag}.obj")
        m.save(MESH_DIR / f"npc_{tag}_m.obj")
        g.save(MESH_DIR / f"npc_{tag}_g.obj")

    # (1) BITCHIN' JENSY — Stocky scarred leather bartender apron + exposed chrome cyber-ribs + reactor belt
    a, m, g = ObjBuilder(), ObjBuilder(), ObjBuilder()
    a.add_slab((0.0, 0.28, 0.0), (0.28, 0.30, 0.18), band=0, top_scale=(1.10, 1.04), bot_scale=(0.94, 0.96), bevel=0.04)  # Leather apron torso
    a.add_slab((0.0, -0.10, -0.04), (0.25, 0.22, 0.14), band=0, bevel=0.02)  # Hanging lower apron flap
    for sx in (-1.0, 1.0):
        m.add_slab((sx * 0.24, 0.44, -0.02), (0.10, 0.12, 0.16), band=1, bevel=0.02)  # Exposed chrome cyber-shoulders
        m.add_strut((sx * 0.14, 0.54, -0.14), (sx * 0.14, 0.34, -0.19), w=0.025, h=0.02, band=1)  # Brass apron straps
        for ry in (0.34, 0.42, 0.50):
            m.add_slab((sx * 0.26, ry, 0.0), (0.04, 0.022, 0.15), band=1)  # Cybernetic rib bars
    m.add_slab((0.0, 0.06, -0.16), (0.27, 0.05, 0.04), band=1)  # Heavy belt
    g.add_slab((0.0, 0.06, -0.20), (0.08, 0.045, 0.025), band=1)  # Glowing belt reactor buckle
    save_torso("jensy", a, m, g)

    # (2) VEX (Shady Fixer) — Tall lean popped-collar spiked noir trenchcoat + shoulder studs + cyan lapel glow
    a, m, g = ObjBuilder(), ObjBuilder(), ObjBuilder()
    a.add_slab((0.0, 0.28, 0.0), (0.24, 0.30, 0.15), band=0, top_scale=(1.16, 1.04), bot_scale=(0.86, 0.90), bevel=0.03)
    a.add_slab((0.0, -0.14, 0.04), (0.26, 0.26, 0.16), band=0, bot_scale=(1.18, 1.10), bevel=0.02)  # Flared trenchcoat skirts
    for sx in (-1.0, 1.0):
        a.add_slab((sx * 0.17, 0.58, 0.04), (0.06, 0.14, 0.12), band=0, rot=(10, 0, sx * -20))  # Dramatic popped collar!
        a.add_slab((sx * 0.27, 0.50, 0.0), (0.10, 0.06, 0.15), band=0, rot=(0, 0, sx * -12))  # Armored epaulets
        for k in range(3):
            m.add_spike((sx * (0.22 + k * 0.05), 0.55, -0.04 + k * 0.04),
                        (sx * (0.25 + k * 0.06), 0.65, -0.04 + k * 0.04), radius=0.025, sides=4, band=1)  # Shoulder spikes!
    m.add_slab((0.0, 0.36, -0.15), (0.06, 0.18, 0.02), band=1)  # Cyber tie / lapel trim
    g.add_slab((0.0, 0.26, -0.34), (0.18, 0.12, 0.02), band=1, rot=(-25, 0, 0))  # Glowing cyan holo-tablet held in front
    save_torso("vex", a, m, g)

    # (3) XRAY (Jack Ware) — Royal-cobalt armored flight jacket + asymmetric brass knight shoulder pauldron + gold collar
    a, m, g = ObjBuilder(), ObjBuilder(), ObjBuilder()
    a.add_slab((0.0, 0.28, 0.0), (0.26, 0.30, 0.16), band=0, top_scale=(1.14, 1.06), bot_scale=(0.88, 0.90), bevel=0.04)
    for sx in (-1.0, 1.0):
        a.add_slab((sx * 0.14, 0.56, 0.03), (0.06, 0.09, 0.11), band=0, rot=(8, 0, sx * -14))  # High flight collar
    # Heroic asymmetric brass knight pauldron on left viewer side (-X / right shoulder) + gold V-collar & belt
    m.add_slab((-0.30, 0.48, 0.0), (0.14, 0.14, 0.18), band=1, rot=(0, 0, 18), top_scale=(0.82, 0.92), bevel=0.03)
    m.add_slab((0.0, 0.46, -0.15), (0.15, 0.06, 0.03), band=1)  # Gold chest trim
    m.add_slab((0.0, 0.04, 0.0), (0.25, 0.045, 0.17), band=1)  # Brass commander belt
    g.add_slab((0.12, 0.40, -0.175), (0.055, 0.035, 0.02), band=1)  # Glowing amber tactical wing badge
    save_torso("xray", a, m, g)

    # (4) C6P (Meza Jocke) — Wide burly rust-orange & hazard-striped blast vest + checkered mini-nuke bandolier!
    a, m, g = ObjBuilder(), ObjBuilder(), ObjBuilder()
    a.add_slab((0.0, 0.28, 0.0), (0.33, 0.30, 0.21), band=0, top_scale=(1.08, 1.05), bot_scale=(1.02, 1.02), bevel=0.04)
    a.add_slab((0.0, 0.10, -0.21), (0.28, 0.11, 0.03), band=3)  # Bold hazard-striped belly armor plate!
    # Diagonal bandolier of 5 chunky miniature nuclear warheads across chest
    for k in range(5):
        t = (k - 2) / 2.0
        m.add_faceted_cyl((t * 0.24, 0.30 + t * 0.18, -0.22), 0.042, 0.028, 0.10, sides=6, band=3, rot=(0, 0, -40))
    m.add_slab((0.0, 0.56, 0.02), (0.24, 0.06, 0.18), band=1)  # Heavy armored blast collar
    g.add_slab((-0.18, 0.44, -0.22), (0.06, 0.04, 0.025), band=1)  # Amber ordnance readout
    save_torso("c6p", a, m, g)

    # (5) DRDOOM (Dr Ben Hedges) — Sleek angular olive/carbon interceptor flight bomber jacket + high V-collar
    a, m, g = ObjBuilder(), ObjBuilder(), ObjBuilder()
    a.add_slab((0.0, 0.28, 0.0), (0.23, 0.30, 0.14), band=0, top_scale=(1.14, 1.04), bot_scale=(0.82, 0.88), bevel=0.04)
    for sx in (-1.0, 1.0):
        a.add_slab((sx * 0.13, 0.57, 0.02), (0.055, 0.11, 0.11), band=0, rot=(10, 0, sx * -16))  # Swept flight collar
        m.add_strut((sx * 0.18, 0.52, -0.14), (sx * 0.08, 0.08, -0.15), w=0.024, h=0.02, band=1)  # Chrome harness straps
    m.add_slab((0.0, 0.04, 0.0), (0.22, 0.04, 0.15), band=1)
    g.add_slab((0.0, 0.42, -0.155), (0.12, 0.03, 0.02), band=1)  # Cyan flight telemetry bar
    save_torso("drdoom", a, m, g)

    # (6) BLOODMAKER (Balduin Makau) — Massive crimson-and-brass welding apron + back-mounted glowing cyan cryo-tank!
    a, m, g = ObjBuilder(), ObjBuilder(), ObjBuilder()
    a.add_slab((0.0, 0.29, 0.0), (0.31, 0.31, 0.19), band=0, top_scale=(1.12, 1.04), bot_scale=(0.94, 0.96), bevel=0.04)
    a.add_slab((0.0, -0.12, -0.04), (0.26, 0.24, 0.14), band=0, bevel=0.02)  # Long crimson forge apron
    m.add_slab((0.0, 0.38, -0.195), (0.16, 0.09, 0.03), band=1)  # Heavy brass chest shield
    m.add_slab((0.0, 0.05, 0.0), (0.30, 0.06, 0.20), band=1)  # Brass welding tool belt
    m.add_slab((0.0, -0.28, -0.12), (0.25, 0.08, 0.03), band=1)  # Brass apron hem plate
    # Back-mounted glowing cyan Cryo-Coolant Tank + twin brass shoulder straps!
    m.add_faceted_cyl((0.0, 0.22, 0.21), 0.11, 0.11, 0.34, sides=8, band=1)
    for sx in (-1.0, 1.0):
        m.add_strut((sx * 0.10, 0.56, 0.19), (sx * 0.12, 0.52, -0.04), w=0.024, h=0.024, band=1)
    g.add_faceted_cyl((0.0, 0.26, 0.22), 0.095, 0.095, 0.24, sides=8, band=1)  # Glowing cryo fluid!
    save_torso("bloodmaker", a, m, g)

    # (7) FOENX (Steve Strach) — Crisp white ceramic-plated field-medic trench jacket + glowing emerald cross!
    a, m, g = ObjBuilder(), ObjBuilder(), ObjBuilder()
    a.add_slab((0.0, 0.28, 0.0), (0.24, 0.30, 0.15), band=0, top_scale=(1.12, 1.04), bot_scale=(0.88, 0.90), bevel=0.04)
    a.add_slab((0.0, -0.14, 0.03), (0.26, 0.26, 0.16), band=0, bot_scale=(1.14, 1.08), bevel=0.02)  # Crisp white medic coat tails
    for sx in (-1.0, 1.0):
        a.add_slab((sx * 0.14, 0.56, 0.03), (0.055, 0.10, 0.11), band=0, rot=(8, 0, sx * -14))
    m.add_slab((0.0, 0.26, 0.17), (0.16, 0.20, 0.07), band=1, bevel=0.02)  # Compact back trauma pack
    m.add_slab((0.0, 0.04, 0.0), (0.24, 0.04, 0.16), band=1)
    # Glowing emerald medic cross on chest & shoulder band!
    g.add_slab((0.11, 0.38, -0.165), (0.055, 0.018, 0.018), band=1)
    g.add_slab((0.11, 0.38, -0.165), (0.018, 0.055, 0.018), band=1)
    g.add_slab((0.26, 0.42, 0.0), (0.025, 0.06, 0.10), band=1)
    save_torso("foenx", a, m, g)


def build_orbital_gauntlet_meshes():
    """Generate Phase 7 Heavy Metal modular orbital gauntlet setpieces (<3000 verts each, reusing ship_trim)."""
    # 1. ROTATING OCTAGONAL KEARNY-FUCHIDA HYPER-DRIVE RING (origin at 0,0,0; spawned at Jumpship midship)
    kfm, kfg = ObjBuilder(), ObjBuilder()
    kf_out = [(math.cos(a * math.pi / 4.0 + math.pi / 8.0) * 16.8, math.sin(a * math.pi / 4.0 + math.pi / 8.0) * 16.8, 0.0) for a in range(9)]
    kf_in  = [(math.cos(a * math.pi / 4.0 + math.pi / 8.0) * 15.1, math.sin(a * math.pi / 4.0 + math.pi / 8.0) * 15.1, 0.0) for a in range(9)]
    kfm.add_tube(kf_out, 1.45, sides=6, band=1, cap=False)
    kfg.add_tube(kf_in,  0.98, sides=6, band=1, cap=False)
    for k in range(4):
        ang = k * math.pi / 2.0 + math.pi / 4.0
        kfm.add_strut((math.cos(ang) * 7.6, math.sin(ang) * 7.6, 0.0),
                      (math.cos(ang) * 16.4, math.sin(ang) * 16.4, 0.0), w=1.05, h=1.05, band=1)
    for k in range(8):
        ang = k * math.pi / 4.0 + math.pi / 8.0
        kfm.add_slab((math.cos(ang) * 17.6, math.sin(ang) * 17.6, 0.0), (1.15, 0.95, 1.55), band=1, rot=(0, 0, math.degrees(ang)), bevel=0.2)
        kfg.add_slab((math.cos(ang) * 14.3, math.sin(ang) * 14.3, 0.0), (0.65, 0.45, 0.85), band=1, rot=(0, 0, math.degrees(ang)))
    kfm.save(MESH_DIR / "orb_kf_ring_m.obj")
    kfg.save(MESH_DIR / "orb_kf_ring_g.obj")

    # 2. OCTAGONAL SLINGSHOT BOOST GATE (11.8m clear bore, bolted gunmetal frame, hazard clamp struts, cyan chevrons)
    gt, gtm, gtg = ObjBuilder(), ObjBuilder(), ObjBuilder()
    for k in range(8):
        ang = k * math.pi / 4.0
        ca, sa = math.cos(ang), math.sin(ang)
        deg = math.degrees(ang)
        # Main octagonal outer armor segment + inner beveled flange
        gt.add_slab((ca * 6.9, sa * 6.9, 0.0), (0.85, 2.95, 1.35), band=0, rot=(0, 0, deg), bevel=0.18)
        gtm.add_slab((ca * 7.55, sa * 7.55, 0.0), (0.38, 1.35, 1.55), band=1, rot=(0, 0, deg), bevel=0.08)
        # Corner bolted gusset plates at vertices
        vang = ang + math.pi / 8.0
        gtm.add_slab((math.cos(vang) * 7.25, math.sin(vang) * 7.25, 0.0), (0.82, 0.82, 1.65), band=1, rot=(0, 0, math.degrees(vang)), bevel=0.12)
        # Glowing cyan inner energy coil segments lining the aperture
        gtg.add_slab((ca * 5.75, sa * 5.75, 0.0), (0.28, 2.25, 0.65), band=1, rot=(0, 0, deg))
    # 4 heavy diagonal yellow-black hazard clamp struts + glowing inner chevrons
    for k in range(4):
        ang = k * math.pi / 2.0 + math.pi / 4.0
        ca, sa = math.cos(ang), math.sin(ang)
        gt.add_slab((ca * 5.65, sa * 5.65, 0.0), (0.95, 0.55, 0.95), band=3, rot=(0, 0, math.degrees(ang)), bevel=0.08)
        gtg.add_slab((ca * 4.85, sa * 4.85, 0.0), (0.35, 0.72, 0.42), band=1, rot=(0, 0, math.degrees(ang)))
    gt.save(MESH_DIR / "orb_gate.obj")
    gtm.save(MESH_DIR / "orb_gate_m.obj")
    gtg.save(MESH_DIR / "orb_gate_g.obj")

    # 3. SPIKED CRIMSON CORPORATE PROXIMITY MINE (8-spike faceted naval mine + front/back crimson glare eyes)
    mn, mng = ObjBuilder(), ObjBuilder()
    # Heavy 3-tier faceted octagonal iron sphere core (radius ~1.45m)
    mn.add_faceted_cyl((0.0, -0.55, 0.0), 1.45, 1.45, 1.10, sides=8, band=0, cap=False)
    mn.add_faceted_cyl((0.0,  0.55, 0.0), 1.45, 0.88, 0.65, sides=8, band=0, cap=True)
    mn.add_faceted_cyl((0.0, -1.20, 0.0), 0.88, 1.45, 0.65, sides=8, band=0, cap=True)
    mn.add_faceted_cyl((0.0, -0.18, 0.0), 1.62, 1.62, 0.36, sides=8, band=2, cap=True)  # Riveted rust-iron weld belt
    # 8 razor-sharp perimeter armor spikes + 2 polar spikes
    for k in range(8):
        ang = k * math.pi / 4.0 + math.pi / 8.0
        ca, sa = math.cos(ang), math.sin(ang)
        mn.add_spike((ca * 1.30, sa * 1.30, 0.0), (ca * 2.65, sa * 2.65, 0.0), radius=0.28, sides=4, band=1)
    for sy in (-1.0, 1.0):
        mn.add_spike((0.0, sy * 1.10, 0.0), (0.0, sy * 2.40, 0.0), radius=0.26, sides=4, band=1)
    # Front (+Z) and rear (-Z) recessed armored collars + blazing crimson sensor eyes!
    for sz in (-1.0, 1.0):
        mn.add_faceted_cyl((0.0, 0.0, sz * 1.15), 0.82, 0.70, 0.42, sides=8, band=2, rot=(sz * 90, 0, 0))
        mng.add_faceted_cyl((0.0, 0.0, sz * 1.42), 0.56, 0.44, 0.28, sides=8, band=1, rot=(sz * 90, 0, 0))
        mng.add_slab((0.0, 0.0, sz * 1.66), (0.34, 0.34, 0.14), band=1)
    mn.save(MESH_DIR / "orb_mine.obj")
    mng.save(MESH_DIR / "orb_mine_g.obj")

    # 4. SHATTERED DERELICT CORPORATE DREADNOUGHT HULL RIBCAGE (28m long canyon framing silhouette)
    wk, wkm, wkg = ObjBuilder(), ObjBuilder(), ObjBuilder()
    # 5 massive shattered armor bulkhead arch ribs with jagged torn breaks
    for rz, rscale, gap in ((-12.0, 1.0, 0), (-6.0, 1.08, 1), (0.0, 0.96, 2), (6.5, 1.04, 0), (12.5, 0.90, 1)):
        for k in range(6):
            if (k == 2 and gap == 1) or (k == 3 and gap == 2):
                continue  # Torn blast holes in the hull skeleton!
            ang = (k / 6.0) * 2.0 * math.pi + 0.3
            ca, sa = math.cos(ang), math.sin(ang)
            wk.add_slab((ca * 5.2 * rscale, sa * 4.4 * rscale, rz), (0.85, 2.35 * rscale, 1.25),
                        band=(2 if (k + gap) % 3 == 0 else 0), rot=(0, 0, math.degrees(ang)), bevel=0.16)
    # Jagged torn armor hull slabs + twisted exposed steel girders spanning the wreckage
    wk.add_slab((-4.8, -1.2, -3.5), (0.65, 3.2, 7.8), band=0, rot=(0, 6, -12), bevel=0.14)
    wk.add_slab(( 4.5,  1.8,  4.2), (0.65, 2.9, 6.8), band=2, rot=(0, -8, 16), bevel=0.14)
    wk.add_slab(( 0.2, -4.6, -1.0), (4.4, 0.72, 11.2), band=0, rot=(4, 0, 6), bevel=0.15)
    for gx, gy in ((-4.2, 3.4), (4.4, 3.0), (-3.8, -3.6), (4.2, -3.2), (0.0, 4.6)):
        wkm.add_strut((gx, gy, -13.5), (gx * 0.92, gy * 1.06, 13.5), w=0.38, h=0.38, band=1)
    # Broken diagonal cross-trusses & jagged protruding steel spines
    wkm.add_strut((-4.2, 3.4, -9.0), ( 4.2, -3.2,  1.5), w=0.30, h=0.30, band=1)
    wkm.add_strut(( 4.4, 3.0, -3.0), (-3.8, -3.6,  8.5), w=0.30, h=0.30, band=1)
    wkm.add_strut((-4.0, 2.5,  5.0), (-7.8,  6.2, 10.2), w=0.34, h=0.34, band=1)
    # Glowing amber damaged plasma conduits & sparking hull breaches
    wkg.add_strut((-3.4, 0.8, -8.5), (-3.0, 1.2,  2.5), w=0.22, h=0.22, band=1)
    wkg.add_slab(( 3.4, -0.8,  1.2), (0.75, 0.75, 1.35), band=1, rot=(12, 18, 25))
    wkg.add_slab((-1.8,  3.2, -4.5), (0.65, 0.65, 0.95), band=1, rot=(-15, 22, 10))
    wk.save(MESH_DIR / "orb_wreck.obj")
    wkm.save(MESH_DIR / "orb_wreck_m.obj")
    wkg.save(MESH_DIR / "orb_wreck_g.obj")

    # 5. ARMORED INDUSTRIAL ORBITAL FREIGHTER (24m heavy tug + 8 glowing amber plasma cargo pods, facing -Z)
    fr, frm, frg = ObjBuilder(), ObjBuilder(), ObjBuilder()
    # Chunky beveled armored tractor cab at front (z = -11.5..-4.5)
    fr.add_slab((0.0, 0.3, -8.2), (3.4, 2.5, 3.4), band=0, top_scale=(0.82, 0.86), bevel=0.32)
    fr.add_slab((0.0, 2.6, -7.8), (2.4, 0.95, 2.1), band=0, top_scale=(0.76, 0.78), bevel=0.18)  # Armored bridge cupola
    fr.add_slab((0.0, -1.6, -11.4), (3.1, 0.65, 0.45), band=3)  # Front yellow-black ram bumper
    frg.add_slab((0.0, 2.75, -9.8), (1.75, 0.42, 0.25), band=1)  # Blazing amber cab viewport slit
    for sx in (-1.0, 1.0):
        fr.add_slab((sx * 4.0, -0.4, -7.8), (0.95, 1.85, 2.4), band=2, bevel=0.18)  # Flanking armor sponsons
        frm.add_strut((sx * 1.4, 0.0, -5.0), (sx * 1.4, 0.0, 11.8), w=0.45, h=0.45, band=1)  # Twin tow spine girders
        frm.add_strut((sx * 1.4, 1.4, -5.0), (sx * 1.4, 1.4, 11.8), w=0.28, h=0.28, band=1)
    # 4 pairs of giant glowing amber plasma cargo pods along the spine (z = -2.2..+9.8)
    for cz in (-2.0, 1.8, 5.6, 9.4):
        frm.add_slab((0.0, 0.2, cz), (3.6, 1.65, 0.35), band=1)  # Cross-clamp bulkhead
        for sx in (-1.0, 1.0):
            fr.add_slab((sx * 2.85, 0.1, cz), (1.25, 1.45, 1.50), band=0, bevel=0.15)  # Pod armor ribs
            frg.add_slab((sx * 3.15, 0.1, cz), (1.05, 1.10, 1.15), band=1)  # Glowing amber plasma cargo core!
    # Stern drive block + twin glowing thruster bells
    fr.add_slab((0.0, 0.2, 12.2), (3.1, 2.1, 1.1), band=0, bevel=0.22)
    for sx in (-1.5, 1.5):
        frm.add_faceted_cyl((sx, 0.1, 13.6), 1.05, 0.82, 1.5, sides=8, band=1, rot=(90, 0, 0))
        frg.add_faceted_cyl((sx, 0.1, 14.4), 0.72, 0.50, 0.6, sides=8, band=1, rot=(90, 0, 0))
    fr.save(MESH_DIR / "orb_freighter.obj")
    frm.save(MESH_DIR / "orb_freighter_m.obj")
    frg.save(MESH_DIR / "orb_freighter_g.obj")

    # 6. TWIN JUMPSHIP APPROACH PYLONS & CONVERGING CYAN MAGNETIC TRACTOR RINGS (centered at z = -10.5!)
    py, pyg = ObjBuilder(), ObjBuilder()
    for sx in (-1.0, 1.0):
        # Towering beveled gunmetal pylon tower at x = +-13.0
        py.add_slab((sx * 13.0, -0.5, 0.0), (2.2, 10.5, 2.8), band=0, top_scale=(0.76, 0.78), bevel=0.35)
        py.add_slab((sx * 14.8, -5.5, 0.0), (1.5, 5.2, 3.5), band=2, bevel=0.25)  # Outer heavy buttress
        py.add_slab((sx * 12.2,  8.8, 0.0), (2.0, 0.85, 2.4), band=3)  # Top hazard collar
        py.add_slab((sx * 12.2, -8.8, 0.0), (2.0, 0.85, 2.4), band=3)  # Bottom hazard collar
        py.add_slab((sx * 10.6,  0.0, 0.0), (0.85, 4.4, 4.4), band=1, bevel=0.22)  # Emitter dish housing
        # Glowing electric-cyan octagonal magnetic tractor emitter ring facing inward (+-X)
        t_ring = [(sx * 9.6, math.cos(a * math.pi / 4.0) * 3.8, math.sin(a * math.pi / 4.0) * 3.8) for a in range(9)]
        pyg.add_tube(t_ring, 0.42, sides=6, band=1, cap=False)
        # Twin converging cyan tractor energy beams shooting from emitter ring straight into Jumpship hangar mouth (z = -14.5)!
        pyg.add_strut((sx * 9.5,  2.2, -1.6), (sx * 5.2,  2.8, -14.6), w=0.24, h=0.24, band=1)
        pyg.add_strut((sx * 9.5, -2.2, -1.6), (sx * 5.2, -2.8, -14.6), w=0.24, h=0.24, band=1)
        pyg.add_slab((sx * 12.8, 10.4, 0.0), (0.65, 0.65, 0.65), band=1)  # Pylon tip nav beacon
    py.save(MESH_DIR / "orb_pylons.obj")
    pyg.save(MESH_DIR / "orb_pylons_g.obj")

    # 7. FACETED GOLDEN-OCHRE PLANETARY RING BAND (local to S.orb_planet_ent R=42; inner/outer bands + Cassini gap)
    pr = ObjBuilder()
    segs = 32
    for r_in, r_out, band in ((54.0, 69.0, 2), (73.0, 90.0, 1)):
        for i in range(segs):
            a0 = (i / segs) * 2.0 * math.pi
            a1 = ((i + 1) / segs) * 2.0 * math.pi
            p0 = (math.cos(a0) * r_in,  0.0, math.sin(a0) * r_in)
            p1 = (math.cos(a1) * r_in,  0.0, math.sin(a1) * r_in)
            p2 = (math.cos(a1) * r_out, 0.0, math.sin(a1) * r_out)
            p3 = (math.cos(a0) * r_out, 0.0, math.sin(a0) * r_out)
            # Double-sided crisp ring quads so visible from above and below!
            pr.add_flat_quad(p0, p1, p2, p3, band=band, out_hint=(0.0,  1.0, 0.0))
            pr.add_flat_quad(p0, p3, p2, p1, band=band, out_hint=(0.0, -1.0, 0.0))
    pr.save(MESH_DIR / "orb_planet_ring.obj")

    # 8. HIGH-SPEED PLASMA STAR-STREAK BLADE (windshield parallax streaks along Z)
    sk = ObjBuilder()
    sk.add_slab((0.0, 0.0, 0.0), (0.055, 0.055, 5.5), band=1, top_scale=(0.35, 0.85), bot_scale=(0.35, 0.85))
    sk.save(MESH_DIR / "orb_streak_g.obj")


def build_jumpship_carrier_meshes():
    """Generate Phase 8 Heavy Metal full-hull Jumpship & 3-section Dropship meshes (<2500 verts each)."""
    # 1. STANDARD OCTAGONAL HAZARD BLAST BULKHEAD ARCHWAY (clear bore x=-3.6..+3.6, y=0..5.2)
    ar, arm, arg = ObjBuilder(), ObjBuilder(), ObjBuilder()
    for sx in (-1.0, 1.0):
        ar.add_slab((sx * 4.25, 2.55, 0.0), (0.68, 2.55, 0.92), band=0, bevel=0.10)
        ar.add_slab((sx * 3.68, 2.30, 0.0), (0.18, 2.25, 1.04), band=3)  # Yellow-black hazard inner jam!
        ar.add_strut((sx * 4.05, 4.95, 0.0), (sx * 2.55, 5.85, 0.0), w=0.58, h=0.90, band=3)
        arm.add_faceted_cyl((sx * 4.65, 1.40, 0.58), 0.16, 0.14, 2.8, sides=6, band=1)  # Hydraulic blast pistons
        arg.add_slab((sx * 4.20, 4.35, 0.55), (0.16, 0.55, 0.08), band=1)
        arg.add_slab((sx * 4.20, 4.35, -0.55), (0.16, 0.55, 0.08), band=1)
    ar.add_slab((0.0, 5.95, 0.0), (2.95, 0.42, 0.96), band=0, bevel=0.08)
    arg.add_slab((0.0, 5.56, 0.55), (2.10, 0.12, 0.08), band=1)
    arg.add_slab((0.0, 5.56, -0.55), (2.10, 0.12, 0.08), band=1)
    ar.save(MESH_DIR / "js_arch.obj")
    arm.save(MESH_DIR / "js_arch_m.obj")
    arg.save(MESH_DIR / "js_arch_g.obj")

    # 2. COLOSSAL 16m-TALL x 14m-WIDE MECH-TRANSIT BLAST GATE (connects Heavy Mech Bay -> Dropship Hangar!)
    mg, mgm, mgg = ObjBuilder(), ObjBuilder(), ObjBuilder()
    for sx in (-1.0, 1.0):
        mg.add_slab((sx * 8.45, 7.20, 0.0), (1.45, 7.20, 1.85), band=0, bevel=0.22)  # Towering steel buttress
        mg.add_slab((sx * 7.15, 6.80, 0.0), (0.42, 6.80, 2.05), band=3)  # Giant yellow-black hazard chamfer!
        mg.add_strut((sx * 8.00, 13.8, 0.0), (sx * 4.80, 16.4, 0.0), w=1.25, h=1.85, band=0)
        mg.add_strut((sx * 7.10, 13.4, 0.0), (sx * 4.40, 15.6, 0.0), w=0.45, h=2.05, band=3)
        mgm.add_faceted_cyl((sx * 9.35, 2.0, 1.15), 0.38, 0.34, 10.5, sides=8, band=1)  # Massive hydraulic gate rams
        mgm.add_faceted_cyl((sx * 9.35, 2.0, -1.15), 0.38, 0.34, 10.5, sides=8, band=1)
        for by in (4.5, 9.5, 13.8):
            mgg.add_slab((sx * 8.15, by, 1.05), (0.36, 0.85, 0.16), band=1)
            mgg.add_slab((sx * 8.15, by, -1.05), (0.36, 0.85, 0.16), band=1)
    mg.add_slab((0.0, 16.5, 0.0), (5.50, 0.95, 1.95), band=0, bevel=0.18)
    mg.add_slab((0.0, 15.5, 0.0), (4.60, 0.38, 2.08), band=3)
    mgg.add_slab((0.0, 16.4, 1.08), (3.80, 0.28, 0.16), band=1)
    mgg.add_slab((0.0, 16.4, -1.08), (3.80, 0.28, 0.16), band=1)
    mg.save(MESH_DIR / "js_mech_gate.obj")
    mgm.save(MESH_DIR / "js_mech_gate_m.obj")
    mgg.save(MESH_DIR / "js_mech_gate_g.obj")

    # 3. BOW SHUTTLE HANGAR GLOWING CYAN FORCEFIELD MOUTH & OVERHEAD RAIL CRANE (z = +45.4)
    ff, ffg = ObjBuilder(), ObjBuilder()
    for sx in (-1.0, 1.0):
        ff.add_slab((sx * 9.20, 4.40, 0.0), (1.15, 4.40, 1.25), band=0, bevel=0.16)
        ff.add_slab((sx * 8.10, 4.10, 0.0), (0.32, 4.10, 1.38), band=3)
        ff.add_strut((sx * 8.80, 7.80, 0.0), (sx * 6.20, 9.10, 0.0), w=0.85, h=1.20, band=0)
    ff.add_slab((0.0, 9.10, 0.0), (6.80, 0.55, 1.25), band=0, bevel=0.12)
    ff.add_slab((0.0, 0.22, 0.0), (8.20, 0.22, 1.35), band=3)
    # Glowing cyan energy forcefield emitter ribs + translucent-feel perimeter plasma arc!
    ffg.add_slab((0.0, 4.45, 0.0), (7.85, 4.05, 0.12), band=1)  # Blazing electric-cyan forcefield barrier wall!
    ff.save(MESH_DIR / "js_forcefield.obj")
    ffg.save(MESH_DIR / "js_forcefield_g.obj")

    sc = ObjBuilder()
    sc.add_slab((0.0, 8.35, 0.0), (9.80, 0.36, 0.52), band=3, bevel=0.06)  # Overhead yellow-black shuttle rail crane!
    sc.add_slab((3.40, 7.85, 0.0), (0.85, 0.42, 0.72), band=1, bevel=0.05)  # Winch carriage
    sc.add_strut((3.40, 7.60, 0.0), (3.40, 5.40, 0.0), w=0.08, h=0.08, band=1)
    for sx in (-1.0, 1.0):
        sc.add_slab((sx * 9.5, 1.15, -3.5), (1.15, 1.15, 1.45), band=2, bevel=0.08)  # Industrial fuel tank crate
        sc.add_slab((sx * 9.4, 0.68,  3.2), (0.95, 0.68, 1.10), band=3, bevel=0.06)  # Hazard cargo container
    sc.save(MESH_DIR / "js_sh_crane.obj")

    # 4. PANORAMIC OBSERVATION ROOM 3-BAY ARMORED VIEWPORT FRAME + BENCHES (local along Z, facing -X!)
    ow, owm = ObjBuilder(), ObjBuilder()
    ow.add_slab((0.0, 0.62, 0.0), (0.45, 0.62, 6.20), band=0, bevel=0.08)  # Lower armored knee-wall
    ow.add_slab((0.0, 5.85, 0.0), (0.45, 0.65, 6.20), band=0, bevel=0.08)  # Upper window lintel
    for pz in (-5.95, -2.00, 2.00, 5.95):
        ow.add_slab((0.0, 3.25, pz), (0.48, 2.65, 0.34), band=0, bevel=0.08)  # Heavy beveled window mullions
        owm.add_strut((0.36, 1.25, pz), (0.36, 5.20, pz), w=0.09, h=0.09, band=1)
    for bz in (-3.2, 3.2):
        ow.add_slab((2.85, 0.48, bz), (0.62, 0.14, 1.85), band=2, bevel=0.04)  # Viewing benches facing space!
        for lz in (-1.4, 1.4):
            owm.add_slab((2.85, 0.24, bz + lz), (0.48, 0.24, 0.14), band=1)
    ow.save(MESH_DIR / "js_obs_window.obj")
    owm.save(MESH_DIR / "js_obs_window_m.obj")

    # 5. PERSONALIZED PILOT QUARTERS KIT (Steel Double Bunk + Locker & Crew CRT Desk!)
    bk, bkm = ObjBuilder(), ObjBuilder()
    bk.add_slab((0.0, 0.42, 0.0), (1.08, 0.16, 0.56), band=0, bevel=0.03)  # Lower bunk steel frame
    bk.add_slab((0.0, 0.58, 0.0), (0.98, 0.10, 0.48), band=2, bevel=0.02)  # Lower mattress
    bk.add_slab((0.0, 1.56, 0.0), (1.08, 0.14, 0.56), band=0, bevel=0.03)  # Upper bunk frame
    bk.add_slab((0.0, 1.70, 0.0), (0.98, 0.09, 0.48), band=2, bevel=0.02)  # Upper mattress
    for sx in (-1.02, 1.02):
        for sz in (-0.50, 0.50):
            bkm.add_strut((sx, 0.0, sz), (sx, 2.15, sz), w=0.05, h=0.05, band=1)
    bk.add_slab((1.72, 1.12, 0.0), (0.46, 1.12, 0.48), band=0, bevel=0.04)  # Bolted pilot gear locker!
    bkm.add_slab((1.72, 1.18, 0.49), (0.36, 0.92, 0.03), band=1)
    bk.save(MESH_DIR / "js_bunk.obj")
    bkm.save(MESH_DIR / "js_bunk_m.obj")

    dk, dkg = ObjBuilder(), ObjBuilder()
    dk.add_slab((0.0, 0.78, 0.0), (0.92, 0.08, 0.46), band=0, bevel=0.02)  # Steel desk top
    for sx in (-0.78, 0.78):
        dk.add_slab((sx, 0.38, 0.0), (0.14, 0.38, 0.42), band=0)
    dk.add_slab((-0.26, 1.12, -0.14), (0.34, 0.26, 0.22), band=0, bevel=0.03)  # Retro CRT monitor housing
    dk.add_slab(( 0.36, 1.10, -0.14), (0.28, 0.24, 0.20), band=0, bevel=0.03)
    dkg.add_slab((-0.26, 1.13,  0.09), (0.26, 0.18, 0.03), band=1)  # Glowing CRT display #1
    dkg.add_slab(( 0.36, 1.11,  0.07), (0.20, 0.16, 0.03), band=1)  # Glowing CRT display #2
    dkg.add_slab(( 0.72, 1.16, -0.05), (0.12, 0.14, 0.12), band=1)  # Warm cabin desk lamp!
    dk.save(MESH_DIR / "js_cabin_desk.obj")
    dkg.save(MESH_DIR / "js_cabin_desk_g.obj")

    # 6. HEAVY METAL CATHEDRAL JUKEBOX & INDUSTRIAL HYDRO-POOL (Leisure Deck!)
    jb, jbg = ObjBuilder(), ObjBuilder()
    jb.add_slab((0.0, 1.08, 0.0), (0.68, 1.08, 0.48), band=2, top_scale=(0.86, 0.90), bevel=0.08)
    jb.add_slab((0.0, 2.26, 0.0), (0.52, 0.22, 0.42), band=1, top_scale=(0.62, 0.80), bevel=0.05)
    jbg.add_slab((0.0, 1.48, 0.50), (0.44, 0.46, 0.04), band=1)  # Glowing Heavy Metal equalizer window!
    for sx in (-0.56, 0.56):
        jbg.add_slab((sx, 1.18, 0.48), (0.07, 0.92, 0.05), band=1)  # Neon side tubes!
    jb.save(MESH_DIR / "js_jukebox.obj")
    jbg.save(MESH_DIR / "js_jukebox_g.obj")

    pl, plm, plw = ObjBuilder(), ObjBuilder(), ObjBuilder()
    # Sunken riveted steel hydro-pool coping curb (outer 12.8x8.0m, inner water 10.6x5.8m)
    for sz in (-3.45, 3.45):
        pl.add_slab((0.0, 0.24, sz), (6.40, 0.24, 0.55), band=0, bevel=0.06)
        pl.add_slab((0.0, 0.49, sz), (6.10, 0.04, 0.22), band=3)  # Hazard edge strip
    for sx in (-5.85, 5.85):
        pl.add_slab((sx, 0.24, 0.0), (0.55, 0.24, 2.95), band=0, bevel=0.06)
        pl.add_slab((sx, 0.49, 0.0), (0.22, 0.04, 2.75), band=3)
    # Poolside steel deck couches on north deck edge
    for cx in (-3.2, 3.2):
        pl.add_slab((cx, 0.42, 4.95), (1.65, 0.28, 0.65), band=2, bevel=0.05)
        pl.add_slab((cx, 0.88, 5.45), (1.65, 0.36, 0.16), band=2, bevel=0.04)
    # Twin brushed-brass pool entry ladders dipping into the glowing turquoise water!
    for lx in (-3.8, 3.8):
        for dx in (-0.36, 0.36):
            plm.add_strut((lx + dx, 0.20, -2.95), (lx + dx, 1.38, -2.95), w=0.05, h=0.05, band=1)
            plm.add_strut((lx + dx, 1.38, -2.95), (lx + dx, 1.38, -3.55), w=0.05, h=0.05, band=1)
            plm.add_strut((lx + dx, 1.38, -3.55), (lx + dx, 0.45, -3.55), w=0.05, h=0.05, band=1)
        plm.add_strut((lx - 0.36, 0.72, -2.95), (lx + 0.36, 0.72, -2.95), w=0.04, h=0.04, band=1)
    # Glowing electric-turquoise water surface inside the curb
    plw.add_slab((0.0, 0.26, 0.0), (5.30, 0.06, 2.90), band=1)
    pl.save(MESH_DIR / "js_pool_deck.obj")
    plm.save(MESH_DIR / "js_pool_deck_m.obj")
    plw.save(MESH_DIR / "js_pool_water.obj")

    # 7. COLOSSAL 36m DROPSHIP DOCKING COLLAR PIT, HYDRAULIC CLAMP ARMS, 10m MECH RAMP & LAUNCH HATCH!
    dc, dcm, dcg = ObjBuilder(), ObjBuilder(), ObjBuilder()
    # Octagonal raised armored docking pit collar (R=17.5m) with gap facing +Z for the 10m Mech Loading Ramp!
    for k in range(8):
        ang = k * math.pi / 4.0
        if abs(math.sin(ang) - 1.0) < 0.25:
            continue  # Leave +Z side open for the unbroken 10m Mech-Transit Loading Ramp!
        ca, sa = math.cos(ang), math.sin(ang)
        dc.add_slab((ca * 17.5, 0.75, sa * 17.5), (1.35, 0.75, 7.6), band=0, rot=(0, -math.degrees(ang), 0), bevel=0.14)
        dc.add_slab((ca * 16.3, 1.52, sa * 16.3), (0.48, 0.08, 7.2), band=3, rot=(0, -math.degrees(ang), 0))
    # 4 towering articulated hydraulic docking clamp arms & ribbed fuel umbilical hoses reaching up to grip the 36m Dropship!
    for k in range(4):
        ang = k * math.pi / 2.0 + math.pi / 4.0
        ca, sa = math.cos(ang), math.sin(ang)
        dc.add_slab((ca * 18.8, 7.5, sa * 18.8), (1.65, 7.5, 1.65), band=0, bevel=0.22)  # Heavy clamp tower base
        dcm.add_strut((ca * 18.4, 14.5, sa * 18.4), (ca * 15.2, 22.8, sa * 15.2), w=0.85, h=0.85, band=1)  # Upper hydraulic elbow
        dcm.add_strut((ca * 15.2, 22.8, sa * 15.2), (ca * 11.4, 21.0, sa * 11.4), w=0.72, h=0.72, band=1)  # Clamping claw gripping dome
        dcm.add_strut((ca * 18.2,  9.5, sa * 18.2), (ca * 13.5, 11.8, sa * 13.5), w=0.45, h=0.45, band=2)  # Ribbed fuel umbilical hose
    # Colossal 10m-wide armored Mech Loading Ramp descending from Dropship (+Z = +10.5..+18.5 -> world z = -41.5..-33.5)!
    dc.add_slab((0.0, 0.85, 14.2), (4.85, 0.28, 4.65), band=0, rot=(10, 0, 0), bevel=0.08)
    for sx in (-4.95, 4.95):
        dc.add_slab((sx, 1.15, 14.2), (0.36, 0.42, 4.75), band=3, rot=(10, 0, 0))  # Hazard ramp rails
        dcg.add_slab((sx * 0.96, 0.22, 18.8), (0.48, 0.14, 1.65), band=1)  # Live emerald/amber boarding clearance beacons!
    dc.save(MESH_DIR / "js_ds_collar.obj")
    dcm.save(MESH_DIR / "js_ds_collar_m.obj")
    dcg.save(MESH_DIR / "js_ds_collar_g.obj")

    # Giant 32m Circular Overhead Launch Silo Blast Hatch (y = 36.5m directly above docked 36m Dropship!)
    lh, lhm = ObjBuilder(), ObjBuilder()
    lh_ring = [(math.cos(a * math.pi / 6.0) * 16.5, 0.0, math.sin(a * math.pi / 6.0) * 16.5) for a in range(13)]
    lh.add_tube(lh_ring, 1.55, sides=6, band=0, cap=False)
    for k in range(6):
        ang = k * math.pi / 3.0
        lhm.add_strut((math.cos(ang) * 4.5, 0.6, math.sin(ang) * 4.5), (math.cos(ang) * 16.2, 0.6, math.sin(ang) * 16.2), w=0.85, h=0.65, band=1)
    lh.add_faceted_cyl((0.0, 0.4, 0.0), 4.6, 4.6, 0.9, sides=8, band=3)  # Central hazard iris lock hub
    lh.save(MESH_DIR / "js_launch_hatch.obj")
    lhm.save(MESH_DIR / "js_launch_hatch_m.obj")

    # 8. STERN MAIN K-F HYPER-DRIVE ENGINE ROOM (17m Towering Electric-Cyan Plasma Core + Spinning Brass Rings!)
    ke, kem, keg, ker = ObjBuilder(), ObjBuilder(), ObjBuilder(), ObjBuilder()
    ke.add_faceted_cyl((0.0, 0.0, 0.0), 5.2, 3.8, 3.6, sides=8, band=0)  # Massive bolted lower reactor pedestal
    ke.add_faceted_cyl((0.0, 14.0, 0.0), 3.8, 5.2, 3.6, sides=8, band=0)  # Upper containment crown
    ke.add_faceted_cyl((0.0, 3.55, 0.0), 4.2, 4.2, 0.35, sides=8, band=3)  # Hazard collar ring
    for k in range(4):
        ang = k * math.pi / 2.0 + math.pi / 4.0
        ca, sa = math.cos(ang), math.sin(ang)
        kem.add_faceted_cyl((ca * 6.8, 0.0, sa * 6.8), 1.05, 1.05, 14.5, sides=8, band=1)  # 4 heavy coolant manifold columns
        kem.add_strut((ca * 3.8, 1.8, sa * 3.8), (ca * 6.8, 2.4, sa * 6.8), w=0.55, h=0.55, band=2)
        kem.add_strut((ca * 3.8, 13.5, sa * 3.8), (ca * 6.8, 12.8, sa * 6.8), w=0.55, h=0.55, band=2)
    keg.add_faceted_cyl((0.0, 3.6, 0.0), 2.15, 2.15, 10.6, sides=8, band=1)  # Towering blazing electric-cyan plasma core!
    # Separately rotating 3 concentric brass/chrome induction rings (origin at core center y = 0!)
    for ry, rad in ((-2.4, 4.1), (0.0, 4.7), (2.4, 4.1)):
        rpts = [(math.cos(a * math.pi / 6.0) * rad, ry, math.sin(a * math.pi / 6.0) * rad) for a in range(13)]
        ker.add_tube(rpts, 0.34, sides=6, band=2, cap=False)
    ke.save(MESH_DIR / "js_kf_engine.obj")
    kem.save(MESH_DIR / "js_kf_engine_m.obj")
    keg.save(MESH_DIR / "js_kf_engine_g.obj")
    ker.save(MESH_DIR / "js_kf_rings_m.obj")

    # 9. DROPSHIP INTERNAL AFT FUSION ENGINE ROOM & RAISED UPPER RE-ENTRY BRIDGE RAMP/BALCONY!
    dfe, dfem, dfeg = ObjBuilder(), ObjBuilder(), ObjBuilder()
    dfe.add_faceted_cyl((0.0, 0.0, 0.0), 3.4, 2.6, 2.2, sides=8, band=0)  # Lower fusion base
    dfe.add_faceted_cyl((0.0, 8.2, 0.0), 2.6, 3.4, 2.4, sides=8, band=0)  # Upper reactor shroud
    dfe.add_faceted_cyl((0.0, 2.15, 0.0), 2.85, 2.85, 0.30, sides=8, band=3)
    for sx in (-4.4, 4.4):
        dfem.add_faceted_cyl((sx, 0.0, 0.0), 1.35, 1.35, 9.2, sides=8, band=1)  # Twin chrome coolant turbine drums
        dfem.add_strut((sx * 0.55, 2.2, 0.0), (sx, 2.6, 0.0), w=0.45, h=0.45, band=2)
        dfem.add_strut((sx * 0.55, 7.6, 0.0), (sx, 7.2, 0.0), w=0.45, h=0.45, band=2)
    dfeg.add_faceted_cyl((0.0, 2.2, 0.0), 1.45, 1.45, 6.1, sides=8, band=1)  # Blazing orange Dropship Fusion Core!
    dfe.save(MESH_DIR / "ds_fusion_eng.obj")
    dfem.save(MESH_DIR / "ds_fusion_eng_m.obj")
    dfeg.save(MESH_DIR / "ds_fusion_eng_g.obj")

    # Dropship Upper Re-Entry Command Bridge Overlook Deck (y=3.0m, z=-17.6..-12.2) + Wide Gentle Central Walk-Up Ramp (z=-6.2..-12.2)!
    br = ObjBuilder()
    br.add_slab((0.0, 2.85, -14.9), (6.40, 0.24, 2.75), band=0, bevel=0.06)  # Elevated Bridge balcony floor (y=3.0m!)
    br.add_slab((0.0, 1.50, -9.20), (3.40, 0.18, 3.35), band=0, rot=(-26.5, 0, 0), bevel=0.04)  # Gentle central walk-up ramp!
    for sx in (-6.10, 6.10):
        br.add_slab((sx, 1.45, -14.9), (0.38, 1.45, 2.55), band=0)  # Support stanchions
        br.add_slab((sx, 3.45, -14.9), (0.14, 0.45, 2.65), band=3)  # Balcony hazard safety rail
    for sx in (-3.55, 3.55):
        br.add_slab((sx, 1.95, -9.20), (0.14, 0.36, 3.35), band=3, rot=(-26.5, 0, 0))  # Ramp hazard guard rails
    br.save(MESH_DIR / "ds_bridge_ramp.obj")


def build_planet_and_drop_meshes():
    """Phase 9 Heavy Metal Planetary Battlefield Setpieces, Contract Props & Atmospheric Hell-Drop FX."""
    # 1. OCTAGONAL HOT-LZ BLAST PAD (30m armored landing apron + 8 hazard blast deflectors + 8 emerald landing beacons!)
    lzp, lzpm, lzpg = ObjBuilder(), ObjBuilder(), ObjBuilder()
    lzp.add_faceted_cyl((0.0, 0.0, 0.0), 14.8, 13.8, 0.34, sides=8, band=0)
    lzp.add_faceted_cyl((0.0, 0.34, 0.0), 13.8, 13.5, 0.08, sides=8, band=3)  # Yellow-black octagonal hazard rim!
    # Central touchdown "H" markings flush on top of deck
    for sx in (-3.2, 3.2):
        lzp.add_slab((sx, 0.43, 0.0), (0.65, 0.03, 5.2), band=3)
    lzp.add_slab((0.0, 0.43, 0.0), (3.2, 0.03, 0.65), band=3)
    for k in range(8):
        ang = k * math.pi / 4.0 + math.pi / 8.0
        ca, sa = math.cos(ang), math.sin(ang)
        yaw = math.degrees(math.atan2(ca, sa))
        # Angled steel exhaust blast deflectors & glowing perimeter landing strobes!
        lzp.add_slab((ca * 15.0, 0.72, sa * 15.0), (2.45, 0.24, 1.15), band=3, rot=(28.0, yaw, 0.0), bevel=0.05)
        lzpm.add_slab((ca * 13.2, 0.58, sa * 13.2), (0.45, 0.32, 0.45), band=2)
        lzpg.add_faceted_cyl((ca * 13.2, 0.88, sa * 13.2), 0.36, 0.28, 0.42, sides=6, band=1)
    lzp.save(MESH_DIR / "pl_lz_pad.obj")
    lzpm.save(MESH_DIR / "pl_lz_pad_m.obj")
    lzpg.save(MESH_DIR / "pl_lz_pad_g.obj")

    # 2. TWIN-BARREL CORPORATE ANTI-AIR FLAK TURRET (Octagonal ferrocrete bunker + pitched twin autocannons + ruby optic!)
    aa, aam, aag = ObjBuilder(), ObjBuilder(), ObjBuilder()
    aa.add_faceted_cyl((0.0, 0.0, 0.0), 3.35, 2.65, 2.15, sides=8, band=0)     # Armored ferrocrete bunker base
    aa.add_faceted_cyl((0.0, 2.15, 0.0), 2.72, 2.72, 0.28, sides=8, band=3)    # Hazard turret ring
    aa.add_slab((0.0, 3.15, 0.15), (1.55, 0.88, 1.75), band=0, top_scale=(0.84, 0.86), bevel=0.14)  # Gun-house
    for sx in (-1.0, 1.0):
        aa.add_slab((sx * 1.82, 3.05, 0.25), (0.46, 0.66, 0.92), band=3, bevel=0.08)  # Twin rotary ammo drums
        aam.add_strut((sx * 0.78, 3.25, -0.55), (sx * 0.78, 5.45, -3.15), w=0.34, h=0.34, band=2)  # Pitched AA barrels!
        aam.add_strut((sx * 0.78, 5.12, -2.76), (sx * 0.78, 5.62, -3.35), w=0.50, h=0.50, band=1)  # Colinear muzzle brakes!
    aag.add_faceted_cyl((0.0, 3.25, -1.62), 0.36, 0.36, 0.24, sides=8, band=1, rot=(-90, 0, 0))  # Ruby AA radar eye!
    aa.save(MESH_DIR / "pl_aa_turret.obj")
    aam.save(MESH_DIR / "pl_aa_turret_m.obj")
    aag.save(MESH_DIR / "pl_aa_turret_g.obj")

    # 3. CZECH-HEDGEHOG RIVETED STEEL BARRICADES & REFINERY FUEL PIT RIG
    bar, barm = ObjBuilder(), ObjBuilder()
    for ox in (-1.85, 1.85):
        bar.add_slab((ox, 1.05, 0.0), (0.22, 1.45, 0.22), band=0, rot=(38, 18, 22))
        bar.add_slab((ox, 1.05, 0.0), (0.22, 1.45, 0.22), band=0, rot=(-38, -22, 34))
        bar.add_slab((ox, 1.05, 0.0), (0.22, 1.45, 0.22), band=3, rot=(14, 48, -42))
        barm.add_slab((ox, 1.05, 0.0), (0.42, 0.42, 0.42), band=2, bevel=0.05)  # Riveted center gusset plate
    bar.save(MESH_DIR / "pl_barricade.obj")
    barm.save(MESH_DIR / "pl_barricade_m.obj")

    fr, frm = ObjBuilder(), ObjBuilder()
    for sx in (-3.35, 3.35):
        fr.add_slab((sx, 0.42, 0.0), (0.28, 0.42, 3.65), band=3)
        fr.add_slab((0.0, 0.42, sx), (3.65, 0.42, 0.28), band=3)
    frm.add_faceted_cyl((-3.85, 0.0, -2.2), 0.85, 0.85, 3.6, sides=8, band=2)  # Chrome refinery cracking drum
    frm.add_faceted_cyl((-3.85, 0.0,  1.8), 0.72, 0.72, 2.9, sides=8, band=2)
    frm.add_tube([(-3.85, 3.2, -2.2), (-1.5, 3.2, -2.2), (-1.5, 1.2, -1.2)], 0.22, sides=6, band=1)
    fr.save(MESH_DIR / "pl_fuel_rig.obj")
    frm.save(MESH_DIR / "pl_fuel_rig_m.obj")

    # 4. PATROL UPLINK RELAY TOWER (Tripod legs + armored telemetry cabinet + tilted dish + glowing cyan plasma spire!)
    pb, pbm, pbg = ObjBuilder(), ObjBuilder(), ObjBuilder()
    for k in range(3):
        ang = k * (2.0 * math.pi / 3.0)
        pb.add_strut((math.cos(ang) * 2.15, 0.0, math.sin(ang) * 2.15), (0.0, 2.65, 0.0), w=0.28, h=0.28, band=0)
    pb.add_slab((0.0, 3.05, 0.0), (0.88, 0.78, 0.88), band=0, bevel=0.08)      # Telemetry cabinet
    pb.add_slab((0.0, 2.42, 0.0), (0.96, 0.16, 0.96), band=3)                  # Hazard collar
    pbm.add_faceted_cyl((0.0, 3.80, 0.0), 0.24, 0.16, 1.85, sides=6, band=2)   # Upper chrome mast
    pbm.add_faceted_cyl((0.0, 4.55, -0.55), 0.22, 1.35, 0.48, sides=8, band=2, rot=(-38, 0, 0))  # Parabolic radar dish!
    pbg.add_faceted_cyl((0.0, 5.55, 0.0), 0.34, 0.06, 2.35, sides=6, band=1)   # Glowing cyan/emerald plasma spire!
    pbg.add_slab((0.0, 3.05, -0.90), (0.52, 0.34, 0.06), band=1)               # Telemetry CRT screen
    pb.save(MESH_DIR / "pl_beacon.obj")
    pbm.save(MESH_DIR / "pl_beacon_m.obj")
    pbg.save(MESH_DIR / "pl_beacon_g.obj")

    # 5. ARMORED CORPORATE VIP ESCAPE POD (Octagonal lifeboat + 4 hydraulic landing struts + gold porthole + emerald beacon!)
    vp, vpm, vpg = ObjBuilder(), ObjBuilder(), ObjBuilder()
    vp.add_faceted_cyl((0.0, 0.65, 0.0), 1.65, 2.35, 1.15, sides=8, band=0)    # Scorched lower heatshield cone
    vp.add_faceted_cyl((0.0, 1.80, 0.0), 2.38, 2.38, 0.36, sides=8, band=3)    # Yellow-black hazard equator band!
    vp.add_faceted_cyl((0.0, 2.16, 0.0), 2.35, 1.35, 1.75, sides=8, band=0)    # Upper octagonal armored hull
    for k in range(4):
        ang = k * math.pi / 2.0 + math.pi / 4.0
        ca, sa = math.cos(ang), math.sin(ang)
        vpm.add_strut((ca * 1.75, 1.25, sa * 1.75), (ca * 2.65, 0.08, sa * 2.65), w=0.24, h=0.24, band=2)
        vpm.add_slab((ca * 2.68, 0.08, sa * 2.68), (0.42, 0.08, 0.42), band=0)
    vpm.add_faceted_cyl((0.0, 2.65, -2.02), 0.56, 0.56, 0.22, sides=8, band=2, rot=(-72, 0, 0))  # Brass porthole bezel
    vpg.add_faceted_cyl((0.0, 2.65, -2.10), 0.40, 0.40, 0.18, sides=8, band=1, rot=(-72, 0, 0))  # Warm gold porthole!
    vpg.add_faceted_cyl((0.0, 3.92, 0.0), 0.48, 0.32, 0.65, sides=8, band=1)                     # Pulsing rescue beacon!
    vp.save(MESH_DIR / "pl_vip_pod.obj")
    vpm.save(MESH_DIR / "pl_vip_pod_m.obj")
    vpg.save(MESH_DIR / "pl_vip_pod_g.obj")

    # 6. ATMOSPHERIC HELL-DROP SETPIECES (Storm Cloud-Break Ring + Windshield Plasma Ribbons + Spiked Flak Airbursts!)
    dcr = ObjBuilder()
    for k in range(12):
        ang = k * (2.0 * math.pi / 12.0)
        rad = 28.0 + (k % 3) * 5.5
        cx, cz = math.cos(ang) * rad, math.sin(ang) * rad
        dcr.add_slab((cx, (k % 2) * 1.8, cz), (7.8, 2.2, 5.4), band=1, rot=(0, k * 30.0, 0), bevel=0.65)
    dcr.save(MESH_DIR / "drop_cloud_ring.obj")

    dpg = ObjBuilder()
    # Blazing plasma bow-shock ribbons framing the left/right/lower edges of the 3-pane Upper Bridge windshield!
    for sx in (-1.0, 1.0):
        dpg.add_blade((sx * 4.4, 15.6, -15.8), length=5.6, width=0.85, thick=0.18, band=1, rot=(18, sx * -28, sx * 24))
        dpg.add_blade((sx * 5.2, 17.4, -15.6), length=4.8, width=0.68, thick=0.16, band=1, rot=(-14, sx * -32, sx * -18))
    dpg.add_slab((0.0, 13.8, -16.8), (3.8, 0.22, 0.45), band=1, bevel=0.08)
    dpg.save(MESH_DIR / "drop_plasma_g.obj")

    dfk, dfkg = ObjBuilder(), ObjBuilder()
    dfkg.add_faceted_cyl((0.0, -0.75, 0.0), 0.85, 0.85, 1.50, sides=6, band=1)  # Incandescent flak airburst core
    for dx, dy, dz in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1), (0.7, 0.7, 0.7), (-0.7, -0.7, 0.7)):
        dfk.add_spike((dx * 0.45, dy * 0.45, dz * 0.45), (dx * 1.95, dy * 1.95, dz * 1.95), radius=0.22, band=0)
    dfk.save(MESH_DIR / "drop_flak.obj")
    dfkg.save(MESH_DIR / "drop_flak_g.obj")


def build_phase10_frontier_combat_and_nuke_meshes():
    """Phase 10 Infinite Streaming Terrain Tiles, Biome Landmarks, Projectiles & 3D Mushroom Cloud Nukes."""
    # 1. SEAMLESS UV-TILED GROUND SLAB (1x1x1 unit box, 8x8 subdivided +Y deck, exact 24x24 UV repeats -> 10m tiling at 240m scale!)
    gt = ObjBuilder()
    sub = 8
    rep = 24.0
    for gz in range(sub):
        z0, z1 = -0.5 + gz / sub, -0.5 + (gz + 1) / sub
        v0, v1 = (gz / sub) * rep, ((gz + 1) / sub) * rep
        for gx in range(sub):
            x0, x1 = -0.5 + gx / sub, -0.5 + (gx + 1) / sub
            u0, u1 = (gx / sub) * rep, ((gx + 1) / sub) * rep
            gt.add_flat_quad(
                (x0, 0.5, z1), (x1, 0.5, z1), (x1, 0.5, z0), (x0, 0.5, z0),
                uvs=((u0, v1), (u1, v1), (u1, v0), (u0, v0)), out_hint=(0.0, 1.0, 0.0)
            )
    # Perimeter side skirts so scaled {240, 0.5, 240} AABB is watertight [-0.5..+0.5]
    gt.add_flat_quad((-0.5, -0.5,  0.5), ( 0.5, -0.5,  0.5), ( 0.5,  0.5,  0.5), (-0.5,  0.5,  0.5), uvs=((0, 0), (rep, 0), (rep, 0.2), (0, 0.2)), out_hint=(0, 0, 1))
    gt.add_flat_quad(( 0.5, -0.5, -0.5), (-0.5, -0.5, -0.5), (-0.5,  0.5, -0.5), ( 0.5,  0.5, -0.5), uvs=((0, 0), (rep, 0), (rep, 0.2), (0, 0.2)), out_hint=(0, 0, -1))
    gt.add_flat_quad((-0.5, -0.5, -0.5), (-0.5, -0.5,  0.5), (-0.5,  0.5,  0.5), (-0.5,  0.5, -0.5), uvs=((0, 0), (rep, 0), (rep, 0.2), (0, 0.2)), out_hint=(-1, 0, 0))
    gt.add_flat_quad(( 0.5, -0.5,  0.5), ( 0.5, -0.5, -0.5), ( 0.5,  0.5, -0.5), ( 0.5,  0.5,  0.5), uvs=((0, 0), (rep, 0), (rep, 0.2), (0, 0.2)), out_hint=(1, 0, 0))
    gt.save(MESH_DIR / "pl_ground_tile.obj")

    # 2. SEAMLESS 4.2KM OUTER HORIZON SKIRT + DISTANT UNDULATING MOUNTAIN RIM (r = 345m -> 2100m, zero tabletop cutoff!)
    hs = ObjBuilder()
    nsec = 28
    rings = [
        (345.0,  lambda k: -0.08),
        (880.0,  lambda k: 0.4),
        (1480.0, lambda k: 22.0 + 14.0 * math.sin(k * 1.7) + 8.0 * math.cos(k * 2.9)),
        (2100.0, lambda k: 68.0 + 34.0 * math.sin(k * 1.3 + 0.6) + 18.0 * math.cos(k * 3.1)),
    ]
    for ri in range(len(rings) - 1):
        r0, hfn0 = rings[ri]
        r1, hfn1 = rings[ri + 1]
        for k in range(nsec):
            a0 = (k / nsec) * 2.0 * math.pi
            a1 = ((k + 1) / nsec) * 2.0 * math.pi
            p00 = (math.cos(a0) * r0, hfn0(k),       math.sin(a0) * r0)
            p10 = (math.cos(a1) * r0, hfn0(k + 1),   math.sin(a1) * r0)
            p11 = (math.cos(a1) * r1, hfn1(k + 1),   math.sin(a1) * r1)
            p01 = (math.cos(a0) * r1, hfn1(k),       math.sin(a0) * r1)
            uvs = ((p00[0] / 10.0, p00[2] / 10.0), (p10[0] / 10.0, p10[2] / 10.0),
                   (p11[0] / 10.0, p11[2] / 10.0), (p01[0] / 10.0, p01[2] / 10.0))
            hs.add_flat_quad(p00, p10, p11, p01, uvs=uvs, out_hint=(0.0, 1.0, 0.0))
    hs.save(MESH_DIR / "pl_horizon_skirt.obj")

    # 3. NATURAL CANYON MESA & ROCK RIDGE COVER FORMATIONS (Unit-centered [-0.5..+0.5] so spawn_mesh(solid=true) matches AABB!)
    ms = ObjBuilder()
    ms.add_faceted_cyl((0.0, -0.50, 0.0), 0.50, 0.42, 0.48, sides=8, band=0)
    ms.add_faceted_cyl((0.0, -0.02, 0.0), 0.44, 0.34, 0.34, sides=8, band=2)
    ms.add_faceted_cyl((0.0,  0.32, 0.0), 0.35, 0.29, 0.18, sides=8, band=0)
    ms.save(MESH_DIR / "pl_mesa.obj")

    rg = ObjBuilder()
    rg.add_slab((0.0, -0.18, 0.0), (0.50, 0.32, 0.46), band=0, top_scale=(0.68, 0.72), bevel=0.06)
    rg.add_slab((-0.16, 0.24, 0.02), (0.28, 0.26, 0.30), band=2, top_scale=(0.48, 0.58), rot=(0, 8, -6), bevel=0.04)
    rg.add_slab(( 0.18, 0.20, -0.03), (0.25, 0.22, 0.28), band=0, top_scale=(0.50, 0.60), rot=(0, -10, 5), bevel=0.04)
    rg.save(MESH_DIR / "pl_ridge.obj")

    # 4. BIOME SIGNATURE LANDMARK SETPIECES (Offshore Oilrig, Eldritch/Cryo Obelisk, Lava Smelter, Scrapyard Gantry Crane)
    rig, rigm = ObjBuilder(), ObjBuilder()
    for sx in (-4.8, 4.8):
        for sz in (-4.8, 4.8):
            rig.add_faceted_cyl((sx, -2.0, sz), 0.72, 0.65, 8.2, sides=6, band=0)
    rig.add_slab((0.0, 6.2, 0.0), (6.2, 0.55, 6.2), band=0, bevel=0.12, front_band=3, back_band=3)
    for k in range(4):
        ang = k * math.pi / 2.0 + math.pi / 4.0
        rigm.add_strut((math.cos(ang) * 2.2, 6.6, math.sin(ang) * 2.2), (math.cos(ang) * 0.55, 16.5, math.sin(ang) * 0.55), w=0.32, h=0.32, band=2)
    rigm.add_faceted_cyl((0.0, 6.6, 0.0), 0.42, 0.34, 10.5, sides=6, band=1)
    rig.save(MESH_DIR / "pl_oilrig.obj")
    rigm.save(MESH_DIR / "pl_oilrig_m.obj")

    ob, obg = ObjBuilder(), ObjBuilder()
    ob.add_faceted_cyl((0.0, 0.0, 0.0), 3.6, 2.8, 1.8, sides=6, band=0)
    ob.add_faceted_cyl((0.0, 1.8, 0.0), 2.1, 0.45, 14.2, sides=6, band=2)
    for k in range(3):
        ang = k * (2.0 * math.pi / 3.0)
        ca, sa = math.cos(ang), math.sin(ang)
        obg.add_strut((ca * 1.85, 2.4, sa * 1.85), (ca * 0.62, 13.8, sa * 0.62), w=0.22, h=0.22, band=1)
    obg.add_faceted_cyl((0.0, 16.0, 0.0), 0.68, 0.08, 2.2, sides=6, band=1)
    ob.save(MESH_DIR / "pl_obelisk.obj")
    obg.save(MESH_DIR / "pl_obelisk_g.obj")

    sm, smm, smg = ObjBuilder(), ObjBuilder(), ObjBuilder()
    sm.add_faceted_cyl((0.0, 0.0, 0.0), 4.6, 3.8, 5.2, sides=8, band=0)
    sm.add_faceted_cyl((0.0, 5.2, 0.0), 3.95, 3.95, 0.42, sides=8, band=3)
    smg.add_faceted_cyl((0.0, 5.4, 0.0), 3.3, 3.3, 0.35, sides=8, band=1)  # Molten glowing crucible pool!
    for sx in (-3.6, 3.6):
        smm.add_faceted_cyl((sx, 0.0, -2.4), 0.88, 0.72, 11.5, sides=6, band=2)
        smm.add_strut((sx, 9.5, -2.4), (0.0, 6.2, 0.0), w=0.44, h=0.44, band=1)
    sm.save(MESH_DIR / "pl_smelter.obj")
    smm.save(MESH_DIR / "pl_smelter_m.obj")
    smg.save(MESH_DIR / "pl_smelter_g.obj")

    gc, gcm = ObjBuilder(), ObjBuilder()
    for sx in (-5.6, 5.6):
        gc.add_strut((sx, 0.0, -3.2), (sx * 0.82, 13.5, 0.0), w=0.72, h=0.72, band=0)
        gc.add_strut((sx, 0.0,  3.2), (sx * 0.82, 13.5, 0.0), w=0.72, h=0.72, band=0)
    gc.add_slab((0.0, 13.8, 0.0), (7.2, 0.68, 1.35), band=3, bevel=0.10)  # Hazard overhead bridge girder
    gcm.add_strut((0.0, 13.2, 0.0), (0.0, 7.6, 0.0), w=0.24, h=0.24, band=2)
    gcm.add_slab((0.0, 6.4, 0.0), (2.2, 1.25, 1.45), band=1, bevel=0.08)   # Suspended heavy salvage container
    gc.save(MESH_DIR / "pl_gantry_crane.obj")
    gcm.save(MESH_DIR / "pl_gantry_crane_m.obj")

    # 5. TRAVELING PLASMA BOLTS, ARCING MORTAR SHELLS & PULSING GROUND DANGER RINGS
    pbol = ObjBuilder()
    pbol.add_faceted_cyl((0.0, 0.0, -1.25), 0.06, 0.34, 0.95, sides=6, band=1, rot=(90, 0, 0))
    pbol.add_faceted_cyl((0.0, 0.0, -0.30), 0.34, 0.08, 1.55, sides=6, band=1, rot=(90, 0, 0))
    pbol.save(MESH_DIR / "proj_plasma_g.obj")

    pmor = ObjBuilder()
    pmor.add_faceted_cyl((0.0, 0.0, -0.85), 0.12, 0.42, 0.75, sides=8, band=3, rot=(90, 0, 0))
    pmor.add_faceted_cyl((0.0, 0.0, -0.10), 0.42, 0.34, 1.05, sides=8, band=0, rot=(90, 0, 0))
    for k in range(4):
        ang = k * math.pi / 2.0
        pmor.add_slab((math.cos(ang) * 0.48, math.sin(ang) * 0.48, 0.72), (0.08, 0.32, 0.38), band=1, rot=(0, 0, math.degrees(ang)))
    pmor.save(MESH_DIR / "proj_mortar.obj")

    drng = ObjBuilder()
    for rad, thk in ((0.96, 0.07), (0.56, 0.05), (0.20, 0.04)):
        rpts = [(math.cos(a * math.pi / 8.0) * rad, 0.08, math.sin(a * math.pi / 8.0) * rad) for a in range(17)]
        drng.add_tube(rpts, thk, sides=4, band=1, cap=False)
    drng.save(MESH_DIR / "fx_danger_ring_g.obj")

    # 6. SIGNATURE 3D MUSHROOM CLOUD, SUPERSONIC SHOCKWAVE RING & MOLTEN SLAG CRATER!
    nstem = ObjBuilder()
    nstem.add_faceted_cyl((0.0,  0.0, 0.0), 3.4, 1.65, 5.5, sides=10, band=1)   # Flared incandescent base skirt
    nstem.add_faceted_cyl((0.0,  5.5, 0.0), 1.65, 1.45, 5.5, sides=10, band=1)  # Rising thermal column
    nstem.add_faceted_cyl((0.0, 11.0, 0.0), 1.45, 3.85, 5.0, sides=10, band=1)  # Upper anvil flare
    mring = [(math.cos(a * math.pi / 6.0) * 3.1, 7.6, math.sin(a * math.pi / 6.0) * 3.1) for a in range(13)]
    nstem.add_tube(mring, 0.55, sides=6, band=1, cap=False)                     # Mid-stem Mach condensation collar!
    nstem.save(MESH_DIR / "nuke_stem_g.obj")

    ncap = ObjBuilder()
    ncap.add_faceted_cyl((0.0, 0.0, 0.0), 4.2, 8.6, 2.4, sides=12, band=1)      # Underside vortex roll
    ncap.add_faceted_cyl((0.0, 2.4, 0.0), 8.6, 9.2, 2.8, sides=12, band=1)      # Equatorial fireball crown
    ncap.add_faceted_cyl((0.0, 5.2, 0.0), 9.2, 5.4, 2.2, sides=12, band=1)      # Upper billow dome
    ncap.add_faceted_cyl((0.0, 7.4, 0.0), 5.4, 1.2, 1.1, sides=12, band=1)      # Crown cap
    ncap.save(MESH_DIR / "nuke_cap_g.obj")

    nwav = ObjBuilder()
    wpts = [(math.cos(a * math.pi / 10.0) * 1.0, 0.25, math.sin(a * math.pi / 10.0) * 1.0) for a in range(21)]
    nwav.add_tube(wpts, 0.09, sides=5, band=1, cap=False)
    nwav.save(MESH_DIR / "nuke_wave_g.obj")

    ncr, ncrg = ObjBuilder(), ObjBuilder()
    for k in range(10):
        ang = k * (2.0 * math.pi / 10.0)
        ca, sa = math.cos(ang), math.sin(ang)
        ncr.add_slab((ca * 6.8, 0.55, sa * 6.8), (2.4, 0.65, 1.45), band=0, rot=(-22, math.degrees(math.atan2(ca, sa)), 0), bevel=0.14)
    ncrg.add_faceted_cyl((0.0, 0.03, 0.0), 5.9, 5.6, 0.14, sides=10, band=1)    # Glowing molten orange glassed slag pool!
    ncr.save(MESH_DIR / "nuke_crater.obj")
    ncrg.save(MESH_DIR / "nuke_crater_g.obj")


def build_phase11_specialist_and_tactical_meshes():
    """Phase 11 Specialist Enemy Torsos, Boss Shield Pylons, Hazard Silos, Precision Salvage & Kinetic Contract Setpieces."""
    # 1. CORPORATE LOCUST BERSERKER TORSO (Forward-swept twin-blade assassin on digit legs; flush waist y=-2.20..0.0!)
    la, lm, lg = ObjBuilder(), ObjBuilder(), ObjBuilder()
    la.add_slab((0.0, -0.82, 0.05), (1.05, 1.38, 1.08), band=0, top_scale=(1.18, 1.15), bot_scale=(0.78, 0.78), bevel=0.10)
    la.add_slab((0.0, 0.52, -0.35), (1.68, 0.92, 2.05), band=2, top_scale=(0.76, 0.84), bot_scale=(0.90, 0.92), rot=(12, 0, 0), bevel=0.14, front_band=3)
    la.add_slab((0.0, 1.12, -1.75), (0.92, 0.46, 0.95), band=0, top_scale=(0.68, 0.72), bevel=0.08)  # Razor beak cowl
    for sx in (-1.0, 1.0):
        la.add_slab((sx * 1.82, 0.98, -0.10), (0.62, 0.48, 1.35), band=1, rot=(8, 0, sx * -18), bevel=0.08)
        lm.add_blade((sx * 1.15, 1.48, 0.85), length=2.45, width=0.52, thick=0.10, band=0, rot=(-142, sx * 12, 0))  # Swept dorsal fins!
        lm.add_faceted_cyl((sx * 0.72, 0.55, 1.95), 0.28, 0.38, 0.58, sides=6, band=2, rot=(90, 0, 0))
        lg.add_faceted_cyl((sx * 0.72, 0.55, 2.22), 0.20, 0.20, 0.14, sides=6, band=1, rot=(90, 0, 0))
        lg.add_slab((sx * 0.42, 1.12, -2.62), (0.32, 0.12, 0.12), band=1, rot=(0, sx * -16, sx * -10))  # Twin slanted assassin eyes!
    la.save(MESH_DIR / "torso_enemy_locust.obj")
    lm.save(MESH_DIR / "torso_enemy_locust_m.obj")
    lg.save(MESH_DIR / "torso_enemy_locust_g.obj")

    # 2. CORPORATE SHADOW ECM SNIPER TORSO (Narrow stealth recon hull + dorsal rotating ECM radome saucer dish!)
    sha, shm, shg = ObjBuilder(), ObjBuilder(), ObjBuilder()
    sha.add_slab((0.0, -0.82, 0.0), (1.12, 1.38, 1.12), band=0, top_scale=(1.16, 1.16), bot_scale=(0.80, 0.80), bevel=0.10)
    sha.add_slab((0.0, 0.68, 0.0), (1.82, 1.28, 1.72), band=0, top_scale=(0.84, 0.88), bevel=0.14, front_band=3)
    sha.add_slab((0.0, 1.78, -0.68), (0.95, 0.55, 0.98), band=2, bevel=0.08)  # Sniper optics hood
    # Iconic Dorsal ECM Radome Saucer Dish + twin antenna masts!
    shm.add_faceted_cyl((0.0, 2.02, 0.55), 0.28, 0.24, 0.72, sides=6, band=2)
    sha.add_faceted_cyl((0.0, 2.68, 0.55), 1.45, 2.15, 0.34, sides=10, band=1)
    sha.add_faceted_cyl((0.0, 3.02, 0.55), 2.15, 0.85, 0.32, sides=10, band=0)
    shg.add_faceted_cyl((0.0, 2.82, 0.55), 2.18, 2.18, 0.12, sides=10, band=1)  # Glowing violet-crimson ECM rim!
    shg.add_faceted_cyl((0.32, 1.78, -1.62), 0.28, 0.28, 0.18, sides=8, band=1, rot=(-90, 0, 0))  # Asymmetric sniper scope lens!
    for sx in (-1.0, 1.0):
        shm.add_strut((sx * 1.18, 1.85, 0.95), (sx * 1.35, 3.45, 1.15), w=0.09, h=0.09, band=2)
    sha.save(MESH_DIR / "torso_enemy_shadow.obj")
    shm.save(MESH_DIR / "torso_enemy_shadow_m.obj")
    shg.save(MESH_DIR / "torso_enemy_shadow_g.obj")

    # 3. CORPORATE BOSS SHIELD GENERATOR PYLON (9m armored capacitor obelisk + glowing emitter ring)
    sp, spm, spg = ObjBuilder(), ObjBuilder(), ObjBuilder()
    sp.add_faceted_cyl((0.0, 0.0, 0.0), 2.45, 1.95, 1.25, sides=8, band=0)
    sp.add_faceted_cyl((0.0, 1.25, 0.0), 2.02, 2.02, 0.28, sides=8, band=3)     # Hazard collar
    sp.add_slab((0.0, 3.85, 0.0), (1.25, 2.35, 1.25), band=0, top_scale=(0.76, 0.76), bevel=0.12)
    for k in range(4):
        ang = k * math.pi / 2.0 + math.pi / 4.0
        ca, sa = math.cos(ang), math.sin(ang)
        spm.add_strut((ca * 1.85, 1.35, sa * 1.85), (ca * 0.95, 6.45, sa * 0.95), w=0.22, h=0.22, band=2)
    iring = [(math.cos(a * math.pi / 6.0) * 1.65, 7.35, math.sin(a * math.pi / 6.0) * 1.65) for a in range(13)]
    spm.add_tube(iring, 0.22, sides=6, band=1, cap=False)
    spg.add_faceted_cyl((0.0, 6.35, 0.0), 0.72, 0.72, 2.15, sides=8, band=1)    # Blazing plasma capacitor core!
    sp.save(MESH_DIR / "pl_shield_pylon.obj")
    spm.save(MESH_DIR / "pl_shield_pylon_m.obj")
    spg.save(MESH_DIR / "pl_shield_pylon_g.obj")

    # 4. SHOOTABLE INDUSTRIAL CRYO-NITROGEN / PROMETHIUM HAZARD SILO (6.5m caged pressure tank)
    cs, csg = ObjBuilder(), ObjBuilder()
    cs.add_faceted_cyl((0.0, 0.0, 0.0), 2.15, 1.95, 0.85, sides=8, band=3)      # Hazard base pad
    cs.add_faceted_cyl((0.0, 5.45, 0.0), 1.75, 1.15, 0.85, sides=8, band=0)     # Armored dome cap
    for k in range(4):
        ang = k * math.pi / 2.0
        cs.add_strut((math.cos(ang) * 1.82, 0.75, math.sin(ang) * 1.82),
                     (math.cos(ang) * 1.72, 5.55, math.sin(ang) * 1.72), w=0.22, h=0.22, band=2)
    csg.add_faceted_cyl((0.0, 0.85, 0.0), 1.56, 1.56, 4.65, sides=10, band=1)   # Glowing pressurized fluid cylinder!
    cs.save(MESH_DIR / "pl_cryo_silo.obj")
    csg.save(MESH_DIR / "pl_cryo_silo_g.obj")

    # 5. PRECISION HEADSHOT / DOUBLE-LEG INTACT CHASSIS SALVAGE CRATE (Gold glowing vault!)
    sc = ObjBuilder()
    sc.add_slab((0.0, 1.05, 0.0), (1.65, 1.05, 1.25), band=1, top_scale=(0.90, 0.90), bevel=0.10)
    sc.add_faceted_cyl((0.0, 2.12, 0.0), 0.45, 0.25, 0.85, sides=6, band=1)
    sc.save(MESH_DIR / "pl_salvage_crate_g.obj")

    # 6. ARMORED CORPORATE CONVOY BULLION CRAWLER (14m tracked heavy transport facing -Z)
    cc, ccg = ObjBuilder(), ObjBuilder()
    cc.add_slab((0.0, 1.55, 0.0), (2.45, 1.15, 5.85), band=0, top_scale=(0.86, 0.94), bevel=0.18, front_band=3)
    cc.add_slab((0.0, 3.05, -2.65), (1.85, 0.68, 1.85), band=2, top_scale=(0.78, 0.82), bevel=0.12)  # Armored driver cab
    for sx in (-1.0, 1.0):
        cc.add_slab((sx * 2.65, 0.85, 0.0), (0.65, 0.85, 6.35), band=2, bevel=0.12)                  # Heavy armored tread pods
    ccg.add_slab((0.0, 3.12, -4.48), (1.35, 0.26, 0.12), band=1)                                     # Crimson cab visor
    ccg.add_slab((0.0, 2.05,  2.15), (1.65, 0.72, 2.45), band=1)                                     # Glowing bullion vault core!
    cc.save(MESH_DIR / "pl_convoy_crawler.obj")
    ccg.save(MESH_DIR / "pl_convoy_crawler_g.obj")

    # 7. SEISMIC THUMPER DRILL RIG (15m friendly defense extractor with glowing sonic core)
    th, thg = ObjBuilder(), ObjBuilder()
    th.add_faceted_cyl((0.0, 0.0, 0.0), 4.2, 3.6, 1.4, sides=8, band=3)         # Hazard octagonal foundation
    for k in range(4):
        ang = k * math.pi / 2.0 + math.pi / 4.0
        ca, sa = math.cos(ang), math.sin(ang)
        th.add_strut((ca * 3.3, 1.2, sa * 3.3), (ca * 1.2, 13.8, sa * 1.2), w=0.45, h=0.45, band=0)
    th.add_slab((0.0, 14.2, 0.0), (1.95, 0.85, 1.95), band=2, bevel=0.12)
    thg.add_faceted_cyl((0.0, 1.4, 0.0), 1.15, 1.15, 11.8, sides=8, band=1)     # Reciprocating glowing cyan sonic hammer!
    th.save(MESH_DIR / "pl_thumper.obj")
    thg.save(MESH_DIR / "pl_thumper_g.obj")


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
    paint_bar_floor_sheet(TEX_DIR / "bar_floor.png")
    paint_npc_atlas(TEX_DIR / "npc_atlas.png")
    paint_cockpit_trim_sheet(TEX_DIR / "cockpit_trim.png")
    paint_ship_trim_sheet(TEX_DIR / "ship_trim.png")
    paint_neon_sign(TEX_DIR / "neon_jens.png",       "J.E.N.S.",   "COLD FUSION ON TAP", (255,  52, 178), ( 48, 238, 255), ( 56, 232, 255))
    paint_neon_sign(TEX_DIR / "neon_nonukes.png",    "NO NUKES",   "INDOORS!",           (255,  72,  46), (255, 148,  48), (255,  64,  48))
    paint_neon_sign(TEX_DIR / "sign_coreunit.png",   "COREUNIT",   "COMMAND CARRIER",    ( 48, 238, 255), (255, 186,  48), ( 48, 238, 255))
    paint_neon_sign(TEX_DIR / "sign_mechbay.png",    "MECH BAY",   "HEAVY HANGAR",       (255, 186,  48), ( 48, 238, 255), (255, 168,  38))
    paint_neon_sign(TEX_DIR / "sign_dropship.png",   "DROPSHIP",   "LAUNCH SILO",        (255,  78,  48), (255, 192,  48), (255,  78,  48))
    paint_neon_sign(TEX_DIR / "sign_quarters.png",   "CREW DECK",  "PILOT CABINS",       ( 48, 238, 255), (255, 186,  48), ( 48, 238, 255))
    paint_neon_sign(TEX_DIR / "sign_mercmunch.png",  "MERC-MUNCH", "SHIP CANTINA",       (255,  76,  64), ( 48, 238, 255), ( 48, 238, 255))
    paint_neon_sign(TEX_DIR / "sign_hydropool.png",  "HYDRO-POOL", "LEISURE DECK",       ( 48, 245, 225), (255,  92, 198), ( 48, 245, 225))
    paint_neon_sign(TEX_DIR / "sign_corpnuke.png",   "CORP ASSET", "DO NOT NUKE!",       (255,  64,  52), ( 48, 238, 255), (255,  72,  52))

    # 2. Build all Heavy Metal Hard-Surface Multi-Material Mechs, Cockpits, Rusty Reactor Bar, 7 Characters, Spacecraft & Battlefields!
    build_hard_surface_leg_meshes()
    build_five_heavy_metal_torsos_and_arms()
    build_five_heavy_metal_cockpits()
    build_rusty_reactor_bar_and_ship_meshes()
    build_heavy_metal_spacecraft_meshes()
    build_heavy_metal_bar_characters()
    build_orbital_gauntlet_meshes()
    build_jumpship_carrier_meshes()
    build_planet_and_drop_meshes()
    build_phase10_frontier_combat_and_nuke_meshes()
    build_phase11_specialist_and_tactical_meshes()

    objs = sorted(MESH_DIR.glob("*.obj"))
    pngs = sorted(TEX_DIR.glob("*.png"))
    print(f"Generated {len(objs)} Heavy Metal hard-surface .obj meshes and {len(pngs)} .png albedo/normal textures.")


if __name__ == "__main__":
    main()

