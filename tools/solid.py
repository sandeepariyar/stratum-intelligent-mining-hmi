"""Parametric small-mesh toolkit. Metres, X forward, Y up, Z port/starboard."""

import math, json, struct, zlib, random
from math import sin, cos, pi, sqrt, tau
from pathlib import Path
import numpy as np
from shapely import Polygon, constrained_delaunay_triangles
from functools import lru_cache
from collections import defaultdict

root = Path(__file__).resolve().parents[1]
out = root / "assets"


def add(a, b):
    return tuple(x + y for x, y in zip(a, b))


def sub(a, b):
    return tuple(x - y for x, y in zip(a, b))


def mul(a, f):
    return tuple(x * f for x in a)


def length(a):
    return sqrt(sum(x * x for x in a))


def unit(a):
    return mul(a, 1 / max(1e-10, length(a)))


def cross(a, b):
    x, y, z = a
    u, v, w = b
    return (y * w - z * v, z * u - x * w, x * v - y * u)


X = (1, 0, 0)
Y = (0, 1, 0)
Z = (0, 0, 1)


@lru_cache(None)
def rgb(c):
    if type(c) != str:
        return c
    n = int(c.strip("#"), 16)
    return ((n >> 16) & 255, (n >> 8) & 255, n & 255, 0)


def tone(c, f):
    return tuple(min(255, max(0, int(t * f))) for t in rgb(c)[:3]) + (rgb(c)[3],)


def begin(lod):
    global L, parts, ids
    L = lod
    parts = defaultdict(lambda: [[], []])
    ids = defaultdict(dict)
    random.seed(912)


def group(name):
    global verts, faces, cache
    verts, faces = parts[name]
    cache = ids[name]


def vertex(p, n, c):
    v = tuple(round(x, 5) for x in p) + tuple(round(x, 4) for x in n) + rgb(c)
    if v not in cache:
        cache[v] = len(verts)
        verts.append(v)
    return cache[v]


def face(P, c, N=None):
    if N is None:
        norm = unit(cross(sub(P[1], P[0]), sub(P[2], P[0])))
        if length(norm) < 0.01:
            return
        N = [norm] * len(P)
    idx = [
        vertex(p, n, c[i] if isinstance(c, list) else c)
        for i, (p, n) in enumerate(zip(P, N))
    ]
    for i in range(2, len(idx)):
        faces.append((idx[0], idx[i - 1], idx[i]))


def bridge(A, B, c):
    for i in range(len(A)):
        face([A[i - 1], A[i], B[i], B[i - 1]], c)


def plate(P, z, w, c, b=0.018, axis=2):
    """Bevel both perimeter edges of a laser-cut profile. P is counterclockwise."""
    if not Polygon(P).exterior.is_ccw:
        P = P[::-1]
    b = min(w * 0.38, b)
    if L == 2 and b < 0.026:
        b = 0

    def map3(p, k):
        x, y = p
        return [(k, x, y), (y, k, x), (x, y, k)][axis]

    A = [map3(p, z - w / 2 + b) for p in P]
    B = [map3(p, z + w / 2 - b) for p in P]
    bridge(A, B, c)
    Q = P
    if b:
        Q = []
        for i, p in enumerate(P):
            u, v = unit(sub(p, P[i - 1])), unit(sub(P[(i + 1) % len(P)], p))
            a = unit(add(u, v))
            Q.append(
                add(p, mul((-a[1], a[0]), b / max(0.56, a[0] * u[0] + a[1] * u[1])))
            )
        bridge(B, [map3(p, z + w / 2) for p in Q], tone(c, 1.08))
        bridge([map3(p, z - w / 2) for p in Q], A, tone(c, 1.08))
    poly = Polygon(Q)
    polys = (
        [Q]
        if poly.equals(poly.convex_hull)
        else [
            list(t.exterior.coords)[:-1][::-1]
            for t in constrained_delaunay_triangles(poly).geoms
        ]
    )
    for T in polys:
        if not Polygon(T).exterior.is_ccw:
            T = T[::-1]
        face([map3(p, z + w / 2) for p in T], c)
        face([map3(p, z - w / 2) for p in T[::-1]], c)


def box(x, y, z, a, h, d, c, b=0):
    plate(
        [
            (x - a / 2, y - h / 2),
            (x + a / 2, y - h / 2),
            (x + a / 2, y + h / 2),
            (x - a / 2, y + h / 2),
        ],
        z,
        d,
        c,
        min(b, a * 0.32, h * 0.32),
    )


def basis(axis):
    u = unit(cross(axis, Y if abs(axis[1]) < 0.9 else Z))
    return u, cross(axis, u)


def ring(p, axis, r, n):
    u, v = basis(axis)
    return [
        add(p, add(mul(u, r * cos(i * tau / n)), mul(v, r * sin(i * tau / n))))
        for i in range(n)
    ]


def rod(a, b, r, c, n=0, cap=True):
    axis = unit(sub(b, a))
    n = n or ([24, 16, 10][L] if r > 0.09 else [10, 7, 5][L])
    A = ring(a, axis, r, n)
    B = ring(b, axis, r, n)
    for i in range(n):
        U = unit(sub(A[i - 1], a))
        V = unit(sub(A[i], a))
        face([A[i - 1], A[i], B[i], B[i - 1]], c, [U, V, V, U] if n > 6 else None)
    if cap:
        face(B, c)
        face(A[::-1], c)


def tube(P, r, c, n=0):
    for a, b in zip(P, P[1:]):
        rod(a, b, r, c, n, False)


def turn(p, profile, c, n=0):
    # Lathe, Z axle. Profile runs from negative to positive Z on outside.
    n = n or [64, 40, 24][L]
    for (z, r), (t, s) in zip(profile, profile[1:]):
        if max(r, s) <= 0:
            continue

        def arc(u, h, R):
            return add(p, (R * cos(u), R * sin(u), h))

        def normal(u):
            return unit(((t - z) * cos(u), (t - z) * sin(u), r - s))

        for i in range(n):
            u = i * tau / n
            v = (i + 1) * tau / n
            face(
                [arc(u, z, r), arc(v, z, r), arc(v, t, s), arc(u, t, s)],
                c,
                [normal(u), normal(v), normal(v), normal(u)],
            )


def save(name, groupdata):
    V, F = groupdata
    v = np.asarray(V)
    f = np.array(F, dtype="<u4")
    # 3 floats plus signed normal bytes incl padding, baked sRGB+finish.
    a = np.empty(len(v), dtype=[("p", "<3f4"), ("n", "4i1"), ("c", "4u1")])
    a["p"] = v[:, :3]
    a["n"][:, :3] = np.rint(v[:, 3:6] * 127)
    a["n"][:, 3] = 0
    a["c"] = v[:, 6:10]
    data = struct.pack("<II", len(v), len(f) * 3) + a.tobytes() + f.tobytes()
    target = out / (name + ".bin")
    target.write_bytes(struct.pack(">I", len(data)) + zlib.compress(data, 6))
    return [len(v), len(f), target.stat().st_size]
