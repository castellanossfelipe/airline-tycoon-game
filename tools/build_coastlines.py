#!/usr/bin/env python3
"""Build App/Resources/World/coastlines.json from Natural Earth. Standard library only.

Continuous detail (issue #15, replacing the levels of Systems Detail 16.6): every point carries the
zoom it first appears at. Points are ordered by weighted Visvalingam: smallest triangle with its
neighbours last to appear, sharp tips counting for less, so narrow inlets and headlands come late
instead of drawing as hairlines. Sizes are measured on the sphere, not in flat longitude and latitude.
"""
import csv
import heapq
import json
import math
import urllib.request
from pathlib import Path

import manifest

ROOT = Path(__file__).resolve().parents[1]
BASE_URL = ("https://raw.githubusercontent.com/nvkelso/natural-earth-vector/"
            "v5.1.2/geojson/")
SOURCES = ["ne_10m_coastline.geojson", "ne_10m_minor_islands_coastline.geojson"]
CACHE = ROOT / "tools/cache"
KEEP = ROOT / "data/coast_keep.csv"
OUTPUT = ROOT / "App/Resources/World/coastlines.json"

EARTH_KM = 6371
# The globe's radius at zoom 1 on a 390 pt wide screen.
GLOBE_RADIUS_PT = 187
# A point appears when its feature, the side of a square of twice its weighted triangle, is
# FEATURE_KM * FULL_ZOOM / zoom: a constant 0.9 pt. From FULL_ZOOM the finest detail is all there. [tune]
FEATURE_KM = 5
FULL_ZOOM = 6
# Zooms are written as steps down from FULL_ZOOM (0) to zoom 1 (ZOOM_STEPS), in equal ratios of
# about 10%. Most points are late ones, so counting down keeps the file small.
ZOOM_STEPS = 19
# An island appears when it is ISLAND_PT across and has ISLAND_POINTS points, counting the closing
# repeat, so that it reads as a shape; at FULL_ZOOM it appears whatever its size. [tune]
ISLAND_PT = 3
ISLAND_POINTS = 6
# The shell fades an island in over this factor of zoom, ending where it appears. [tune]
FADE_FACTOR = 1.2
DETAIL = {"fullZoom": FULL_ZOOM, "zoomSteps": ZOOM_STEPS, "featureKm": FEATURE_KM,
          "islandPt": ISLAND_PT, "islandPoints": ISLAND_POINTS, "fadeFactor": FADE_FACTOR}
# How much a sharp tip is discounted and a straight run favoured, as in Mapshaper. [tune]
SHARP_WEIGHT = 0.7
KEEP_KM = 30
# The finest detail does not treat every ring alike, or small islands thinner than FEATURE_KM
# turn to spikes. A ring under SMALL_ISLAND_KM across keeps features of SMALL_ISLAND_FEATURE_KM.
# A ring near a keep place keeps every source point if under KEEP_ALL_POINTS_KM across, and
# features of SMALL_ISLAND_FEATURE_KM if larger. What is finer than FEATURE_KM appears at
# FULL_ZOOM. [tune]
SMALL_ISLAND_KM = 50
SMALL_ISLAND_FEATURE_KM = 2
KEEP_ALL_POINTS_KM = 200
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


def finest_feature_km(vectors, near_keep):
    """The smallest feature kept of this ring at all; 0 is every point."""
    if near_keep and not is_across(vectors, KEEP_ALL_POINTS_KM):
        return 0
    if near_keep or not is_across(vectors, SMALL_ISLAND_KM):
        return SMALL_ISLAND_FEATURE_KM
    return FEATURE_KM


def step_from(zoom):
    """The first step at or after this zoom, counted up from zoom 1, and never past FULL_ZOOM."""
    if zoom <= 1:
        return 0
    return min(ZOOM_STEPS, math.ceil(ZOOM_STEPS * math.log(zoom) / math.log(FULL_ZOOM) - 1e-9))


def island_step(ring, drawn, across):
    """The step an island appears at. `drawn` is the step of each of its points, or None; `across`
    is the angle between its two farthest-apart points."""
    by_size = step_from(ISLAND_PT / (GLOBE_RADIUS_PT * across)) if across else ZOOM_STEPS
    places = set()
    for step, i in sorted((step, i) for i, step in enumerate(drawn) if step is not None):
        places.add((round(ring[i][0], 2), round(ring[i][1], 2)))
        # The closing repeat is the last of the ISLAND_POINTS.
        if len(places) == ISLAND_POINTS - 1:
            return max(by_size, step)
    return ZOOM_STEPS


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


def farthest_apart(vectors):
    """The indices of the two points of a ring farthest from each other.

    Neighbouring points are taken in blocks, each inside a circle. Two blocks are compared point
    by point only if their circles reach farther apart than the best pair found so far.
    """
    blocks = []
    for start in range(0, len(vectors), 64):
        part = vectors[start:start + 64]
        total = tuple(sum(v[axis] for v in part) for axis in range(3))
        length = math.sqrt(dot(total, total))
        middle = tuple(value / length for value in total) if length else part[0]
        blocks.append((middle, max(angle(middle, v) for v in part), start, part))
    pairs = sorted(((angle(a[0], b[0]) + a[1] + b[1], i, j)
                    for i, a in enumerate(blocks) for j, b in enumerate(blocks[i:], i)), reverse=True)
    best, found = -1.0, (0, 0)
    for reach, i, j in pairs:
        if reach <= best:
            break
        for first, (x, y, z) in enumerate(blocks[i][3], blocks[i][2]):
            # The smallest dot product is the widest angle.
            dots = [x * u + y * v + z * w for u, v, w in blocks[j][3]]
            second = dots.index(min(dots))
            apart = angle((x, y, z), blocks[j][3][second])
            if apart > best:
                best, found = apart, (first, blocks[j][2] + second)
    return set(found)


def effective_areas(vectors, pinned):
    """For each point of a ring, the weighted area it must be dropped at (Visvalingam), in
    steradians. `vectors` is the ring without its closing repeat; it is taken as a loop.

    Each point's value is at least that of the one dropped before it, so keeping everything at or
    above a threshold only adds points as the threshold falls. Pinned points and the last three are never dropped.
    """
    count = len(vectors)
    before = [(i - 1) % count for i in range(count)]
    after = [(i + 1) % count for i in range(count)]

    def weighted_area(i):
        (ax, ay, az), (x, y, z), (bx, by, bz) = vectors[before[i]], vectors[i], vectors[after[i]]
        u = (ax - x, ay - y, az - z)
        v = (bx - x, by - y, bz - z)
        lengths = math.sqrt(dot(u, u) * dot(v, v))
        cosine = dot(u, v) / lengths if lengths else 1
        normal = cross(u, v)
        return math.sqrt(dot(normal, normal)) / 2 * (1 - SHARP_WEIGHT * cosine)

    current = [math.inf if i in pinned else weighted_area(i) for i in range(count)]
    waiting = [(area, i) for i, area in enumerate(current) if area < math.inf]
    heapq.heapify(waiting)
    effective = [math.inf] * count
    left, last = count, 0.0
    while waiting and left > 3:
        area, i = heapq.heappop(waiting)
        # Entries that a neighbour's removal has overtaken are skipped.
        if effective[i] < math.inf or area != current[i]:
            continue
        last = max(last, area)
        effective[i] = last
        left -= 1
        a, b = before[i], after[i]
        after[a], before[b] = b, a
        for neighbour in (a, b):
            if neighbour not in pinned:
                current[neighbour] = weighted_area(neighbour)
                heapq.heappush(waiting, (current[neighbour], neighbour))
    return effective


def chunk_ring(ring, keep, always=()):
    """The ring's drawn points as [lon, lat, step down from FULL_ZOOM], cut into chunks that share
    their ends.

    The two points farthest apart, so a long thin island keeps its length, and the points in
    `always` appear with the ring. A chunk may only end on a point that appears with the ring;
    where two such points are too far apart for one chunk, a point between them is pinned, a chunk
    ends there, and the ring is simplified again.
    """
    vectors = [vector(point) for point in ring[:-1]]
    count = len(vectors)
    closed = vectors + vectors[:1]
    finest = finest_feature_km(closed, is_near(closed, keep, KEEP_KM))
    least = (finest / EARTH_KM) ** 2 / 2
    ends_apart = sorted(farthest_apart(vectors))
    across = angle(vectors[ends_apart[0]], vectors[ends_apart[-1]])
    always = {index % count for index in always} | set(ends_apart)

    def step_of_point(area):
        if area < least:
            return None
        feature = math.sqrt(2 * area) * EARTH_KM
        return step_from(FEATURE_KM * FULL_ZOOM / feature) if feature else ZOOM_STEPS

    between = set()
    while True:
        areas = effective_areas(vectors, always | between)
        own = [step_of_point(area) for area in areas]
        first = island_step(ring, own, across)
        # Nothing appears before its ring does.
        steps = [None if step is None else max(step, first) for step in own]
        # The ring is written from its most prominent point, so no tip is held as an end.
        start = max((i for i in range(count) if steps[i] == first), key=lambda i: (areas[i], -i))
        drawn = [(start + step) % count for step in range(count)
                 if steps[(start + step) % count] is not None] + [start]
        ends = [position for position, i in enumerate(drawn) if steps[i] == first]
        added = set()
        for a, b in zip(ends, ends[1:]):
            if b - a >= CHUNK_POINTS:
                # The most prominent point in the middle half of the gap.
                quarter = (b - a) // 4
                added.add(max(drawn[a + quarter:b - quarter], key=lambda i: areas[i]))
        if not added:
            break
        between |= added
    points = [[round(ring[i][0], 2), round(ring[i][1], 2), ZOOM_STEPS - steps[i]] for i in drawn]
    chunks, position = [], 0
    while position < len(points) - 1:
        window = [end for end in ends if position < end < position + CHUNK_POINTS]
        # A pinned point has to be a chunk's end, not lie inside one.
        end = next((end for end in window if drawn[end] in between), window[-1])
        chunks.append(points[position:end + 1])
        position = end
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
            "scale": "10m", "detail": DETAIL,
            "lines": [chunk for ring in rings for chunk in ring]}
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(json.dumps(data, separators=(",", ":")) + "\n")


def main():
    for name in SOURCES:
        if not (CACHE / name).exists():
            CACHE.mkdir(parents=True, exist_ok=True)
            urllib.request.urlretrieve(BASE_URL + name, CACHE / name)
    build([CACHE / name for name in SOURCES], KEEP, OUTPUT)
    manifest.update(OUTPUT)


if __name__ == "__main__":
    main()
