"""Blender background AO bake for trusted local loader.py output only."""

import sys, math, pickle
from mathutils import Vector
from mathutils.bvhtree import BVHTree

src, dst = sys.argv[-2:]
data = pickle.load(open(src, "rb"))
samples = [
    Vector(
        (
            math.cos(i * 2.39996) * math.sqrt(1 - z * z),
            z,
            math.sin(i * 2.39996) * math.sqrt(1 - z * z),
        )
    )
    for i in range(42)
    for z in [(i + 0.5) / 21 - 1]
]
for lod in data:
    vs = []
    fs = []

    def include(name, x=0, z=0, s=1):
        v, f = lod[name]
        i = len(vs)
        vs.extend((a[0] + x, a[1] + (0.916 if z else 0), a[2] * s + z) for a in v)
        fs.extend((a + i, b + i, c + i) for a, b, c in f)

    for name in lod:
        if name not in ["tyre", "ore"]:
            include(name)
    for x in [-1.95, 1.95]:
        for s in [-1, 1]:
            include("tyre", x, s * 1.147, s)
    scene = BVHTree.FromPolygons(vs, fs, all_triangles=True)
    for name, (V, F) in lod.items():
        local = (
            BVHTree.FromPolygons([v[:3] for v in V], F, all_triangles=True)
            if name in ["tyre", "ore"]
            else scene
        )
        for i, v in enumerate(V):
            if v[-1] == 255:
                continue
            n = Vector(v[3:6])
            p = Vector(v[:3]) + n * 0.008
            occ = 0.0
            for d in samples:
                t = n.dot(d)
                if t <= 0:
                    continue
                dist = local.ray_cast(p, d, 0.63)[3]
                if dist is not None:
                    occ += t * (1 - dist / 0.63)
            f = 1 - 0.062 * min(10, occ)
            V[i] = v[:6] + tuple(round(c * f) for c in v[6:9]) + v[9:]
    print("Baked", len(vs), "vertices including 4 wheels", flush=True)
pickle.dump(data, open(dst, "wb"))
