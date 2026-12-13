"""One source of truth for the surveyed road graph, cross-section and ranging mesh."""

from solid import *
import solid as g
from loader import rock, lamp, amber, steel, och, black
from shapely import LineString, Point, union_all, segmentize
from PIL import Image, ImageFilter

nodes = [
    (-68, 0),
    (-46, 0),
    (-10, 0),
    (26, 0),
    (65, 0),
    (-10, 23),
    (26, 23),
    (65, 23),
    (31, -21),
]
# The last bore is excluded from routing but included in the scan mesh.
edges = [(0, 1), (1, 2), (2, 3), (3, 4), (1, 5), (5, 6), (2, 6), (6, 7), (2, 8)]


def road(i):
    a, b = edges[i]
    x, z = nodes[a]
    u, v = nodes[b]
    return [
        (x + (u - x) * t, z + (v - z) * (0.5 - 0.5 * cos(t * pi)))
        for t in (j / 40 for j in range(41))
    ]


def h(x):
    return 0.021 * x + 0.46 * sin(0.055 * x)


def build(l):
    begin(l)
    bores = union_all(
        [LineString(road(i)).buffer(4.75) for i in range(len(edges))]
        + [
            Point(x + dx, z).buffer(r)
            for (x, z), dx, r in [
                (nodes[0], 0, 9),
                (nodes[4], 2, 10.5),
                (nodes[7], 3, 10.7),
                (nodes[2], 0, 7.7),
                (nodes[8], 0, 6),
            ]
        ]
    )
    outline = bores.buffer(2).buffer(-2).simplify(0.19, preserve_topology=True)
    survey = segmentize(outline, 1.58)
    group("floor")
    for t in constrained_delaunay_triangles(survey).geoms:
        a, b, c = list(t.exterior.coords)[:3]
        # split into narrow strips on slopes to avoid long chords
        for i in range(math.floor(t.bounds[0] / 4), math.floor(t.bounds[2] / 4) + 1):
            from shapely import box as clip

            part = t.intersection(clip(i * 4, -50, i * 4 + 4, 55))
            if part.area < 1e-7:
                continue
            pp = [(x, h(x), z) for x, z in list(part.exterior.coords)[:-1]]
            face(pp, "aca9a3", [Y] * len(pp))
    group("rock")
    for loop in [survey.exterior, *survey.interiors]:
        points = list(loop.coords)[:-1]
        rows = []
        for i, p in enumerate(points):
            dx, dz = unit(sub(points[(i + 1) % len(points)], points[i - 1]))
            nx, nz = dz, -dx
            if not outline.contains(Point(p[0] + nx * 0.25, p[1] + nz * 0.25)):
                nx, nz = -nx, -nz
            row = []
            for j, (height, inset) in enumerate(
                [
                    (-0.35, 0),
                    (0.38, 0.12),
                    (1.2, -0.12),
                    (2, -0.1),
                    (2.9, -0.08),
                    (3.86, 0.02),
                    (4.65, 0.18),
                    (5.16, 0.52),
                    (5.68, 1.33),
                    (6.1, 2.52),
                    (6.41, 3.8),
                    (6.8, 4.62),
                ]
            ):
                r = inset + random.uniform(-0.272, 0.272)
                x = p[0] + nx * r + random.uniform(-0.21, 0.21)
                z = p[1] + nz * r + random.uniform(-0.21, 0.21)
                row.append((x, h(x) + height + random.uniform(-0.23, 0.23), z))
            rows.append(row)
        for i, B in enumerate(rows):
            A = rows[i - 1]
            for j in range(len(A) - 1):
                for P in [[A[j], B[j], B[j + 1]], [A[j], B[j + 1], A[j + 1]]]:
                    face(
                        P,
                        tone(
                            "b5b2ae",
                            random.uniform(0.91, 1.03) * (0.65 if j == 0 else 1),
                        ),
                    )
    # Flat cap above the vaulted profile closes larger turnout chambers.
    for t in constrained_delaunay_triangles(survey).geoms:
        face([(x, 6.32 + h(x), z) for x, z in list(t.exterior.coords)[:3]], "827f79")
    group("works")
    for k in range(len(edges)):
        path = road(k)

        def loc(i, z, y):
            x, t = path[i]
            u, v = unit(sub(path[min(40, i + 1)], path[max(0, i - 1)]))
            return x - v * z, h(x - v * z) + y, t + u * z

        for z, y, r, c in [
            (-2.41, 4.971, 0.492, "8f8067"),
            (3.96, 3.69, 0.122, steel),
            (3.95, 3.326, 0.083, och),
            (3.93, 3.00, 0.041, black),
            (-4.084, 2.047, 0.063, steel),
        ]:
            if l == 2 and r < 0.1:
                continue
            # Keep runs at the outside wall. Do not span the turnout.
            if r < 0.2:
                if k in [4, 6, 8]:
                    continue
                if k in [0, 1, 2, 3]:
                    z = -abs(z)
                    if k == 2:
                        continue
                if k in [5, 7]:
                    continue
            route = [loc(i, z, y) for i in range(0, 41, 4)]
            if r < 0.2 and k in [1, 3]:
                if k == 1:
                    route[-1] = loc(40, z - 0.6, y)
                    route.append(loc(40, -8, y))
                if k == 3:
                    route[0] = loc(0, z - 0.6, y)
                    route.insert(0, loc(0, -7, y))
                
            if k == 0:
                route.insert(0, (-77.24, h(-77.24) + y, z))
            if k in [3, 7]:
                route.append((75.65, h(75.65) + y, z + nodes[edges[k][1]][1]))
            if k in [4, 6, 8]:
                if r < 0.2:
                    continue
                route = [add(p, (0, 0.59, 0)) for p in route]
            tube(route, r, c, 12 if r > 0.25 else 6)
        for i in range(2, 40, 5):
            a = loc(i, -2.41, 4.971 + (0.59 if k in [4, 6, 8] else 0))
            rod(
                a,
                add(a, mul(unit(sub(loc(i + 1, 0, 0), loc(i, 0, 0))), 0.088)),
                0.513,
                steel,
                12,
                False,
            )
            tube([loc(i, -2.41, 5.4), loc(i, -2.41, 6.35)], 0.036, steel, 6)
            if i % 10 == 2 and k not in [4, 6, 8]:
                for z in [-3.61, 3.61]:
                    if (
                        outline.boundary.distance(
                            Point(loc(i, z, 0)[0], loc(i, z, 0)[2])
                        )
                        > 1.82
                    ):
                        continue
                    s = z / abs(z)
                    tube(
                        [
                            loc(i, 4.318 * s, 0.06),
                            loc(i, 4.315 * s, 4.136),
                            loc(i, 3.79 * s, 4.92),
                            loc(i, 2.461 * s, 5.76),
                            loc(i, 0.011 * s, 6.247),
                        ],
                        0.088,
                        steel,
                        7,
                    )
                    tube(
                        [loc(i, 4.252 * s, 0.549), loc(i, 4.252 * s, 1.214)],
                        0.095,
                        och,
                        6,
                    )
                    tube(
                        [loc(i, 4.252 * s, 0.79), loc(i, 4.252 * s, 0.935)],
                        0.098,
                        lamp,
                        6,
                    )
                a = loc(i, 1.45, 5.087)
                rod(a, add(a, (0, 1.35, 0)), 0.033, steel, 5)
                box(*a, 1.413, 0.18, 0.473, black, 0.03)
                box(*add(a, (0, -0.102, 0)), 1.28, 0.071, 0.392, lamp)
            if l != 2 and k not in [4, 6, 8]:
                for j in range(7):
                    z = random.choice([-1, 1]) * random.uniform(3.92, 4.62)
                    x, y, t = loc(i + j % 4, z, 0.03)
                    if outline.boundary.distance(Point(x, t)) < 1.38:
                        rock((x + random.random(), y, t), random.uniform(0.041, 0.277))
    # Pole lights and haul stop markers in the two end chambers
    for z in [0, 23]:
        for d in [-1, 1]:
            x = 68.76
            box(x, h(x) + 1.62, z + 3.485 * d, 0.184, 3.24, 0.177, steel)
            for i in range(6):
                box(
                    x,
                    h(x) + 0.482 + i * 0.34,
                    z + 3.485 * d,
                    0.211,
                    0.337,
                    0.206,
                    och if i % 2 else black,
                )
            box(x, h(x) + 3.31, z + 3.485 * d, 0.34, 0.45, 0.611, black, 0.03)
            box(x - 0.17, h(x) + 3.31, z + 3.485 * d, 0.067, 0.32, 0.49, lamp)
    for j in range([420, 220, 95][l]):
        x = random.uniform(70.1, 74.9)
        z = random.uniform(-5, 5)
        rock(
            (x, h(x) + random.uniform(0.08, 1.05) * (x - 70.1) - 0.054 * abs(z), z),
            random.uniform(0.43, 1.22),
        )
    for x, z in [(74.8, 23), (29, -21)]:
        for i in [-1, 1]:
            box(x, h(x) + 1.2, z + 3.01 * i, 0.369, 2.4, 0.353, och)
            box(x, h(x) + 2.446, z + 3.01 * i, 0.282, 0.226, 0.251, amber)
        for y in [0.49, 1.03, 1.55]:
            box(x, y + h(x), z, 0.161, 0.132, 6.04, steel)
        for i in range(-5, 6):
            box(
                x - 0.092,
                h(x) + 1.4,
                z + 0.51 * i,
                0.09,
                0.41,
                0.511,
                och if i % 2 else black,
            )
    for i in range(17):
        box(
            69.54 + i * 0.262, h(72.22 + i * 0.262) + 0.06, 23, 0.146, 0.11, 5.76, black
        )
    if l == 0:
        data = {
            "nodes": nodes,
            "edges": [
                {"a": a, "b": b, "path": road(k)} for k, (a, b) in enumerate(edges)
            ],
            "walls": [
                list(loop.coords) for loop in [survey.exterior, *survey.interiors]
            ],
        }
        (out / "survey.json").write_text(json.dumps(data, separators=(",", ":")))
    return {name: save(name + str(l), data) for name, data in g.parts.items()}


def texture():
    # Tileable multiscale fracture/noise field. Packed relief derivatives in RG, value in B.
    rng = np.random.default_rng(42)
    n = 512

    def noise(k):
        a = rng.uniform(-1, 1, (k, k)).astype("float32")
        return np.array(
            Image.fromarray(np.tile(a, (3, 3))).resize(
                (3 * n, 3 * n), Image.Resampling.BICUBIC
            )
        )[n : 2 * n, n : 2 * n]

    a = sum(noise(2**i) * 0.79 ** (i - 2) for i in range(2, 10))
    b = noise(6) + 0.61 * noise(17) + 0.18 * noise(48)
    c = np.abs(b + 0.11 * a)
    a = (
        a * 0.76
        + np.minimum(c * 2, 1)
        + 0.44 * noise(512)
        - np.maximum(0.074 - c, 0) * 7
    )
    tex = np.stack(
        [128 + (a - np.roll(a, 1, axis=i)) * 98 for i in [0, 1]] + [137 + a * 41], 2
    )
    Image.fromarray(np.clip(tex, 0, 255).astype("uint8")).save(
        out / "strata.jpg", quality=94, subsampling=0
    )


if __name__ == "__main__":
    texture()
    (out / "mine.json").write_text(json.dumps([build(i) for i in range(3)], indent=2))
