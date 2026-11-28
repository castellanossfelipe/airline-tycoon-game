#!/usr/bin/env python3
"""Build App/Resources/World/coastlines.json from Natural Earth. Standard library only.

Three nested levels of detail (Systems Detail 16.6): every point carries the lowest level that
draws it. Sizes and tolerances are angles on the sphere, not flat longitude and latitude.
"""
import csv
import json
import math
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BASE_URL = ("https://raw.githubusercontent.com/nvkelso/natural-earth-vector/"
            "v5.1.2/geojson/")
SOURCES = ["ne_10m_coastline.geojson", "ne_10m_minor_islands_coastline.geojson"]
CACHE = ROOT / "tools/cache"
KEEP = ROOT / "data/coast_keep.csv"
OUTPUT = ROOT / "App/Resources/World/coastlines.json"

EARTH_KM = 6371
# The zoom each level is drawn from, up to the next, and how far its coast may stray. [tune]
LEVELS = [{"minZoom": 0, "toleranceDeg": 0.15},
          {"minZoom": 3, "toleranceDeg": 0.05},
          {"minZoom": 6, "toleranceDeg": 0.02}]
# The smallest island each level draws, in km across; the last level draws them all. [tune]
SMALLEST_KM = [50, 10, 0]
KEEP_KM = 30
CHUNK_POINTS = 64
# Pieces of one coast end this close together. At the antimeridian they do not meet exactly.
JOIN_KM = 1


def vector(point):
    lon, lat = math.radians(point[0]), math.radians(point[1])
    return (math.cos(lat) * math.cos(lon), math.cos(lat) * math.sin(lon), math.sin(lat))


def dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def angle(a, b):
    c = cross(a, b)
    return math.atan2(math.sqrt(dot(c, c)), dot(a, b))


def distances_to_segment(vectors, a, b):
    """The angle from each of `vectors` to the great-circle segment from `a` to `b`."""
    normal = cross(a, b)
    length = math.sqrt(dot(normal, normal))
    if length < 1e-12:
        return [angle(v, a) for v in vectors]
    nx, ny, nz = (value / length for value in normal)
    # A point is beside the segment when it is on b's side of a and on a's side of b.
    ax, ay, az = cross((nx, ny, nz), a)
    bx, by, bz = cross(b, (nx, ny, nz))
    asin = math.asin
    return [abs(asin(max(-1.0, min(1.0, x * nx + y * ny + z * nz))))
            if x * ax + y * ay + z * az >= 0 and x * bx + y * by + z * bz >= 0
            else min(angle((x, y, z), a), angle((x, y, z), b))
            for x, y, z in vectors]


def farthest(vectors, start, end, a, b):
    """The index strictly between `start` and `end` farthest from segment a-b, and its angle."""
    distances = distances_to_segment(vectors[start + 1:end], a, b)
    distance = max(distances)
    return start + 1 + distances.index(distance), distance


def join(lines):
    """Joins open pieces end to end until every coast is a closed ring."""
    rings = [line for line in lines if line[0] == line[-1]]
    pieces = sorted(line for line in lines if line[0] != line[-1])
    limit = JOIN_KM / EARTH_KM

    def meet(a, b):
        return angle(vector(a), vector(b)) <= limit

    while pieces:
        ring = pieces.pop(0)
        while not meet(ring[0], ring[-1]):
            end = vector(ring[-1])
            gap, index, turned = min(
                (angle(end, vector(piece[-1 if turned else 0])), index, turned)
                for index, piece in enumerate(pieces) for turned in (False, True))
            if gap > limit:
                raise ValueError(f"a coast stops at {ring[-1]} and nothing carries it on")
            piece = pieces.pop(index)
            if turned:
                piece = piece[::-1]
            ring = ring + (piece[1:] if piece[0] == ring[-1] else piece)
        if ring[0] != ring[-1]:
            ring = ring + [ring[0]]
        rings.append(ring)
    return rings


def is_across(vectors, km):
    """Whether any two of the points are at least `km` apart."""
    limit = math.cos(km / EARTH_KM)
    for index, (x, y, z) in enumerate(vectors):
        # A big ring is found out at once; only a small one is compared all through.
        if any(x * u + y * v + z * w <= limit for u, v, w in vectors[:index]):
            return True
    return False


def is_near(vectors, places, km):
    limit = km / EARTH_KM
    for place in places:
        # No segment of a coast is long enough to come near from this far off.
        if min(angle(place, v) for v in vectors) > limit + math.radians(5):
            continue
        if any(distances_to_segment([place], a, b)[0] <= limit
               for a, b in zip(vectors, vectors[1:])):
            return True
    return False


def ring_level(vectors, keep):
    """The coarsest level that draws this ring."""
    if is_near(vectors, keep, KEEP_KM):
        return 0
    return next(level for level, km in enumerate(SMALLEST_KM) if km == 0 or is_across(vectors, km))


def nearest_points(rings, places):
    """For each ring, the points that are the nearest of all the source to a keep place. A place
    with no coast within KEEP_KM has none."""
    found = {}
    limit = KEEP_KM / EARTH_KM
    vectors = [[vector(point) for point in ring] for ring in rings]
    for place in places:
        # The larger the dot product, the nearer; ties go to the ring that sorts first.
        _, _, index, ring = max((dot(place, v), rings[r], i, r)
                                for r, line in enumerate(vectors) for i, v in enumerate(line))
        if angle(place, vectors[ring][index]) <= limit:
            found.setdefault(ring, set()).add(index)
    return found


def simplify(vectors, first, anchors):
    """The lowest level that draws each point of a ring, None for points no level draws.

    The anchors are drawn from the ring's first level, `first`. Between them each level adds the
    points it needs to stay within its tolerance, so the levels are nested.
    """
    levels = [None] * len(vectors)
    for index in anchors:
        levels[index] = first
    for level in range(first, len(LEVELS)):
        tolerance = math.radians(LEVELS[level]["toleranceDeg"])
        kept = [index for index, value in enumerate(levels) if value is not None]
        spans = list(zip(kept, kept[1:]))
        while spans:
            start, end = spans.pop()
            if end - start < 2:
                continue
            index, distance = farthest(vectors, start, end, vectors[start], vectors[end])
            if distance > tolerance:
                levels[index] = level
                spans += [(start, index), (index, end)]
    return levels


def anchors_of(vectors):
    """Four positions that make a ring: the ends, the point farthest from them, and the point
    farthest from the line between those two."""
    last = len(vectors) - 1
    opposite = max(range(1, last), key=lambda i: angle(vectors[0], vectors[i]))
    anchors = {0, opposite, last}
    sides = [farthest(vectors, start, end, vectors[0], vectors[opposite])
             for start, end in ((0, opposite), (opposite, last)) if end - start > 1]
    if sides:
        anchors.add(max(sides, key=lambda side: side[1])[0])
    return anchors


def chunk_ring(ring, keep, always=()):
    """The ring's drawn points as [lon, lat, level], cut into chunks that share their ends.

    A chunk may only end on a point every level of the ring draws. Where two such points are too
    far apart for one chunk, another anchor goes between them and the ring is simplified again.
    """
    vectors = [vector(point) for point in ring]
    first = ring_level(vectors, keep)
    # The points in `always` are drawn from the ring's first level, like the other anchors.
    anchors = anchors_of(vectors) | set(always)
    while True:
        levels = simplify(vectors, first, anchors)
        drawn = [index for index, level in enumerate(levels) if level is not None]
        ends = [position for position, index in enumerate(drawn) if levels[index] == first]
        added = {drawn[(a + b) // 2] for a, b in zip(ends, ends[1:]) if b - a >= CHUNK_POINTS}
        if not added:
            break
        anchors |= added
    points = [[round(ring[i][0], 2), round(ring[i][1], 2), levels[i]] for i in drawn]
    chunks, start = [], 0
    while start < len(points) - 1:
        end = max(position for position in ends if start < position < start + CHUNK_POINTS)
        chunks.append(points[start:end + 1])
        start = end
    return chunks


def read_keep(path):
    with path.open() as file:
        return [vector((float(row["lon"]), float(row["lat"]))) for row in csv.DictReader(file)]


def build(sources, keep, output):
    lines = [[tuple(point) for point in feature["geometry"]["coordinates"]]
             for source in sources
             for feature in json.loads(source.read_text())["features"]]
    places = read_keep(keep)
    joined = join(lines)
    nearest = nearest_points(joined, places)
    # Sorted, so the output does not depend on the order of the source; a ring's chunks stay together.
    rings = sorted(chunk_ring(ring, places, nearest.get(number, ())) for number, ring in enumerate(joined))
    data = {"source": "Natural Earth ne_10m_coastline and ne_10m_minor_islands_coastline v5.1.2"
                      " (public domain)",
            "scale": "10m", "levels": LEVELS,
            "lines": [chunk for ring in rings for chunk in ring]}
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(json.dumps(data, separators=(",", ":")) + "\n")


def main():
    for name in SOURCES:
        if not (CACHE / name).exists():
            CACHE.mkdir(parents=True, exist_ok=True)
            urllib.request.urlretrieve(BASE_URL + name, CACHE / name)
    build([CACHE / name for name in SOURCES], KEEP, OUTPUT)


if __name__ == "__main__":
    main()
