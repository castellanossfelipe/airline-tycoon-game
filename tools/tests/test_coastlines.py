import csv
import functools
import json
import math
import os
from pathlib import Path

import pytest

import build_coastlines

ROOT = Path(__file__).resolve().parents[2]
OUTPUT = ROOT / "App/Resources/World/coastlines.json"
KEEP = ROOT / "data/coast_keep.csv"
# What the JBGeo tests expect of the culling rule: exported from here, never edited by hand.
FIXTURE = ROOT / "Packages/JBCore/Tests/Fixtures/coastline_views.json"

EARTH_KM = 6371
GLOBE_RADIUS_PT = 390 / 2 - 8
# The rule, as the file states it. A point is drawn when its feature is FEATURE_KM * FULL_ZOOM / zoom
# (about 0.9 pt), until FULL_ZOOM, from where the finest detail is drawn. An island appears when it
# is ISLAND_PT across and has ISLAND_POINTS points, and at FULL_ZOOM whatever its size. The third
# value of a point is a step: 0 is FULL_ZOOM, ZOOM_STEPS is zoom 1, in equal ratios.
FULL_ZOOM = 6
ZOOM_STEPS = 19
FEATURE_KM = 5
ISLAND_PT = 3
ISLAND_POINTS = 6
FADE_FACTOR = 1.2
DETAIL = {"fullZoom": FULL_ZOOM, "zoomSteps": ZOOM_STEPS, "featureKm": FEATURE_KM,
          "islandPt": ISLAND_PT, "islandPoints": ISLAND_POINTS, "fadeFactor": FADE_FACTOR}
# At full zoom a small ring keeps finer features, and the islands about a keep place keep every
# point of the source.
SMALL_ISLAND_KM = 50
SMALL_ISLAND_FEATURE_KM = 2
KEEP_ALL_POINTS_KM = 200


def zoom_of(step):
    return FULL_ZOOM ** ((ZOOM_STEPS - step) / ZOOM_STEPS)


def first_zoom_from(zoom):
    """The first step zoom at or after `zoom`, and never past FULL_ZOOM."""
    return next((zoom_of(step) for step in range(ZOOM_STEPS, -1, -1) if zoom_of(step) >= zoom - 1e-9),
                FULL_ZOOM)


def feature_km(zoom, across_km, near_keep):
    """The smallest feature drawn at this zoom of a ring this size; 0 is every point."""
    if zoom >= FULL_ZOOM:
        if near_keep and across_km <= KEEP_ALL_POINTS_KM:
            return 0
        if near_keep or across_km < SMALL_ISLAND_KM:
            return SMALL_ISLAND_FEATURE_KM
    return FEATURE_KM * FULL_ZOOM / min(zoom, FULL_ZOOM)


SAMPLE_ZOOMS = [1, 2, 3, 6]
# How far any source point may be from the line drawn at each sample zoom: a guard against losing
# whole stretches of coast, not a promise of accuracy.
FARTHEST_KM = {1: 300, 2: 300, 3: 220, 6: 100}


def load():
    return json.loads(OUTPUT.read_text())


def points():
    return [point[:2] for line in load()["lines"] for point in line]


# Geometry of the tests' own, so the build script is not checked against itself.

def vector(lon, lat):
    lon, lat = math.radians(lon), math.radians(lat)
    return (math.cos(lat) * math.cos(lon), math.cos(lat) * math.sin(lon), math.sin(lat))


def dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def angle(a, b):
    c = cross(a, b)
    return math.atan2(math.sqrt(dot(c, c)), dot(a, b))


def angle_to_segment(p, a, b):
    normal = cross(a, b)
    length = math.sqrt(dot(normal, normal))
    if length > 1e-12 and dot(cross(normal, a), p) >= 0 and dot(cross(b, normal), p) >= 0:
        return abs(math.asin(max(-1, min(1, dot(p, normal) / length))))
    return min(angle(p, a), angle(p, b))


def angle_to_line(p, line):
    return min(angle_to_segment(p, a, b) for a, b in zip(line, line[1:]))


def farthest_pair(vectors):
    """The two points farthest apart, and the angle between them. Points go in blocks of
    neighbours, and two blocks are compared only if they could hold a wider pair."""
    blocks = []
    for start in range(0, len(vectors), 64):
        part = vectors[start:start + 64]
        total = [sum(v[axis] for v in part) for axis in range(3)]
        length = math.sqrt(dot(total, total))
        middle = tuple(value / length for value in total) if length else part[0]
        blocks.append((middle, max(angle(middle, v) for v in part), part))
    pairs = sorted(((angle(a[0], b[0]) + a[1] + b[1], i, j)
                    for i, a in enumerate(blocks) for j, b in enumerate(blocks[i:], i)), reverse=True)
    best = (0.0, vectors[0], vectors[0])
    for reach, i, j in pairs:
        if reach <= best[0]:
            break
        for v in blocks[i][2]:
            w = min(blocks[j][2], key=lambda other: dot(v, other))
            apart = angle(v, w)
            if apart > best[0]:
                best = (apart, v, w)
    return best[1], best[2], best[0]


def km_between(a, b):
    return EARTH_KM * angle(vector(*a), vector(*b))


def coasts(lines):
    """The chunks joined back into coasts: a coast goes on until it comes back to its start."""
    found, current = [], []
    for line in lines:
        if current:
            assert line[0][:2] == current[-1][:2], "a chunk does not start where the last one ended"
            current = current + line[1:]
        else:
            current = list(line)
        if len(current) >= 4 and current[0][:2] == current[-1][:2]:
            found.append(current)
            current = []
    assert not current, "the last coast does not close"
    return found


def appears(coast):
    """The zoom a coast appears at: that of its earliest point."""
    return zoom_of(max(point[2] for point in coast))


def at_zoom(coast, zoom):
    """The points of a coast drawn at this zoom. A coast still fading in has the points it will
    appear with."""
    upto = max(zoom, appears(coast))
    return [(lon, lat) for lon, lat, step in coast if zoom_of(step) <= upto]


def whole(chunks):
    return chunks[0] + [point for chunk in chunks[1:] for point in chunk[1:]]


# Made-up sources for the build.

def circle(lon, lat, across_km, count=24, wiggle_deg=0.0, waves=0):
    """A closed ring about a place, `across_km` wide; `wiggle_deg` makes its coast ragged."""
    ring = []
    for i in range(count):
        t = 2 * math.pi * i / count
        radius = math.degrees(across_km / 2 / EARTH_KM) + wiggle_deg * math.sin(waves * t)
        ring.append([lon + radius * math.cos(t) / math.cos(math.radians(lat)),
                     lat + radius * math.sin(t)])
    return ring + [ring[0]]


def build(tmp_path, lines, keep=(), name="out", more_lines=()):
    sources = []
    for number, group in enumerate((lines, more_lines)):
        source = tmp_path / f"{name}{number}.geojson"
        features = [{"type": "Feature", "geometry": {"type": "LineString", "coordinates": line}}
                    for line in group]
        source.write_text(json.dumps({"type": "FeatureCollection", "features": features}))
        sources.append(source)
    keep_file = tmp_path / f"{name}.csv"
    keep_file.write_text("name,lat,lon,source,note\n"
                         + "".join(f"p,{lat},{lon},test,\n" for lon, lat in keep))
    output = tmp_path / f"{name}.json"
    build_coastlines.build(sources, keep_file, output)
    return output


def built_coasts(tmp_path, lines, keep=()):
    return coasts(json.loads(build(tmp_path, lines, keep).read_text())["lines"])


# The format.

def test_output_is_valid_json_with_source_scale_rule_and_lines():
    data = load()
    assert data["source"]
    assert data["scale"] == "10m"
    assert data["detail"] == DETAIL
    assert isinstance(data["lines"], list)


def test_every_point_is_lon_lat_and_appearance_step():
    lines = load()["lines"]
    assert lines
    for line in lines:
        for point in line:
            assert len(point) == 3
            assert type(point[2]) is int and 0 <= point[2] <= ZOOM_STEPS
    # The whole range is in use: nearly continuous, not a few levels.
    assert {point[2] for line in lines for point in line} == set(range(ZOOM_STEPS + 1))


def test_all_coordinates_in_range():
    assert points(), "no coordinates to check"
    for lon, lat in points():
        assert -180 <= lon <= 180
        assert -90 <= lat <= 90


def test_coordinates_are_rounded_to_two_decimals():
    for lon, lat in points():
        assert lon == round(lon, 2)
        assert lat == round(lat, 2)


def test_every_line_has_at_least_two_points():
    lines = load()["lines"]
    assert lines
    assert all(len(line) >= 2 for line in lines)


def test_no_chunk_has_more_than_64_points():
    assert max(len(line) for line in load()["lines"]) <= 64


def assert_chunk_ends_appear_with_their_coast(lines):
    start = 0
    for coast in coasts(lines):
        first = max(point[2] for point in coast)
        seen = 0
        while seen < len(coast) - 1:
            chunk = lines[start]
            assert chunk[0][2] == first
            assert chunk[-1][2] == first
            seen += len(chunk) - 1
            start += 1
    assert start == len(lines)


def test_chunks_of_one_coast_share_end_points_drawn_whenever_the_coast_is(tmp_path):
    # Ragged by less than zoom 1 minds and more than zoom 6 does, so zoom 1 has long gaps.
    ragged = circle(10, 20, 600, count=3000, wiggle_deg=0.05, waves=300)
    # Given in two pieces, as coasts cut at a junction or the antimeridian are.
    output = build(tmp_path, [ragged[:1500], ragged[1499:]])
    lines = json.loads(output.read_text())["lines"]
    assert len(coasts(lines)) == 1
    assert len(lines) > 1
    assert all(len(line) <= 64 for line in lines)
    assert_chunk_ends_appear_with_their_coast(lines)
    assert_chunk_ends_appear_with_their_coast(load()["lines"])


def test_a_coast_cut_at_the_antimeridian_is_one_ring(tmp_path):
    east = [[180, -16.001], [179.7, -16.2], [180, -16.4]]
    west = [[-180, -16.4], [-179.7, -16.2], [-180, -16.0]]
    assert len(built_coasts(tmp_path, [east, west])) == 1


ZOOM_GRID = [1 + step / 4 for step in range(37)]


def test_points_drawn_only_grow_as_zoom_grows():
    for coast in coasts(load()["lines"]):
        drawn = [at_zoom(coast, zoom) for zoom in ZOOM_GRID]
        for before, after in zip(drawn, drawn[1:]):
            remaining = iter(after)
            assert all(point in remaining for point in before)


# What each zoom keeps.

def weighted_area_km2(a, point, b):
    """The area of the triangle a point makes with its neighbours, weighted as Mapshaper does:
    down to 0.3 of itself at a sharp tip, up to 1.7 where the line runs straight."""
    u = tuple(x - y for x, y in zip(a, point))
    v = tuple(x - y for x, y in zip(b, point))
    lengths = math.sqrt(dot(u, u) * dot(v, v))
    cosine = dot(u, v) / lengths if lengths else 1
    area = math.sqrt(dot(cross(u, v), cross(u, v))) / 2
    return area * (1 - 0.7 * cosine) * EARTH_KM ** 2


def ragged_ring_with_inlets():
    """An island about 1,500 km across with a ragged coast and narrow, deep inlets."""
    ring = []
    for i in range(3000):
        t = 2 * math.pi * i / 3000
        radius = 6.7 + 0.25 * math.sin(23 * t) + 0.06 * math.sin(211 * t) + 0.02 * math.sin(997 * t)
        if i % 250 in (100, 101):
            radius -= 0.8
        ring.append([10 + radius * math.cos(t) / math.cos(math.radians(20)), 20 + radius * math.sin(t)])
    return ring + [ring[0]]


def ragged_island(across_km, count, keep_free_lon=10):
    """A ragged island about `across_km` wide, its points more than rounding apart."""
    ring = []
    for i in range(count):
        t = 2 * math.pi * i / count
        radius = math.degrees(across_km / 2 / EARTH_KM) * (1 + 0.06 * math.sin(7 * t) + 0.04 * math.sin(17 * t))
        ring.append([keep_free_lon + radius * math.cos(t), radius * math.sin(t)])
    return ring + [ring[0]]


def assert_no_spikes(tmp_path, source, zoom, across_km, keep=()):
    # Areas are measured where the points were before rounding.
    exact = {(round(lon, 2), round(lat, 2)): vector(lon, lat) for lon, lat in source}
    lines = json.loads(build(tmp_path, [source], keep=keep).read_text())["lines"]
    chunk_ends = {tuple(line[end][:2]) for line in lines for end in (0, -1)}
    ends = farthest_pair([vector(lon, lat) for lon, lat in source])[:2]
    ring_ends = {point for point, where in exact.items() if where in ends}
    assert len(ring_ends) == 2
    [coast] = coasts(lines)
    line = at_zoom(coast, zoom)
    smallest = feature_km(zoom, across_km, bool(keep)) ** 2 / 2
    areas = []
    for a, point, b in zip(line, line[1:], line[2:]):
        if point in chunk_ends or point in ring_ends:
            continue
        areas.append(weighted_area_km2(exact[a], exact[point], exact[b]))
        assert areas[-1] >= smallest, point
    return areas


@pytest.mark.parametrize("zoom", SAMPLE_ZOOMS)
def test_no_spike_at_sample_zooms(tmp_path, zoom):
    assert len(assert_no_spikes(tmp_path, ragged_ring_with_inlets(), zoom, across_km=1500)) > 20


@pytest.mark.parametrize("zoom", [3, 6])
def test_no_spike_on_a_small_island(tmp_path, zoom):
    areas = assert_no_spikes(tmp_path, ragged_island(40, 60), zoom, across_km=40)
    assert len(areas) > 3
    if zoom == 6:
        # Finer than the 5 km a large ring keeps.
        assert min(areas) < FEATURE_KM ** 2 / 2


def test_the_build_and_the_tests_share_the_rule():
    assert (build_coastlines.SMALL_ISLAND_KM, build_coastlines.SMALL_ISLAND_FEATURE_KM,
            build_coastlines.KEEP_ALL_POINTS_KM) == (SMALL_ISLAND_KM, SMALL_ISLAND_FEATURE_KM, KEEP_ALL_POINTS_KM)
    assert build_coastlines.DETAIL == DETAIL


@pytest.mark.parametrize("across_km, count", [(40, 60), (150, 200)])
def test_an_island_near_a_keep_place_keeps_every_point(tmp_path, across_km, count):
    source = ragged_island(across_km, count)
    [coast] = built_coasts(tmp_path, [source], keep=[(10, 0)] if across_km < 60 else [source[0]])
    assert set(at_zoom(coast, 6)) == {(round(lon, 2), round(lat, 2)) for lon, lat in source}


def test_a_keep_place_island_over_200_km_keeps_2_km_features(tmp_path):
    source = ragged_island(260, 350)
    [coast] = built_coasts(tmp_path, [source], keep=[source[0]])
    assert len(at_zoom(coast, 6)) < len(source)
    areas = assert_no_spikes(tmp_path, source, 6, across_km=260, keep=[source[0]])
    assert len(areas) > 20
    assert min(areas) < FEATURE_KM ** 2 / 2


def distinct(points):
    return len({tuple(point) for point in points})


def test_islands_of_10_to_30_km_have_a_shape_at_zoom_6():
    counts = []
    for ring, chunks in source_rings():
        if 10 <= length_km(ring) < 30:
            counts.append(distinct(at_zoom(whole(chunks), 6)))
    assert len(counts) > 1_000
    # A few have little more than this in the source itself. On 28 Nov 2026: fewest 3, and 13 of
    # 1,817 under 5.
    assert min(counts) >= 3
    assert sum(count < 5 for count in counts) <= len(counts) / 100


def bermuda_coast():
    def span_of(coast):
        return min(km_between(keep_places()["Bermuda"], point[:2]) for point in coast)

    return max((c for c in coasts(load()["lines"]) if span_of(c) < 10), key=len)


def test_bermuda_has_a_shape_at_zoom_6():
    assert distinct(at_zoom(bermuda_coast(), 6)) >= 30


def test_bermuda_is_not_drawn_at_zoom_1():
    assert appears(bermuda_coast()) / FADE_FACTOR >= 1


@functools.cache
def source_rings():
    """The real source, joined and chunked ring by ring, as the build does it."""
    sources = [build_coastlines.CACHE / name for name in build_coastlines.SOURCES]
    assert all(path.exists() for path in sources), "run tools/build_coastlines.py to fetch the source"
    lines = [[tuple(p) for p in feature["geometry"]["coordinates"]]
             for path in sources for feature in json.loads(path.read_text())["features"]]
    rings = build_coastlines.join(lines)
    places = build_coastlines.read_keep(KEEP)
    nearest = build_coastlines.nearest_points(rings, places)
    return [(ring, build_coastlines.chunk_ring(ring, places, nearest.get(number, ())))
            for number, ring in enumerate(rings)]


def is_within(points, line, limit):
    """Whether every point is within the angle `limit` of the line. Segments are filed in cubes
    of space, so each point is measured only against those that could be close enough."""
    size = 2 * math.sin(limit / 2)
    cubes = {}
    for a, b in zip(line, line[1:]):
        spans = [range(math.floor((min(a[i], b[i]) - size) / size),
                       math.floor((max(a[i], b[i]) + size) / size) + 1) for i in range(3)]
        for x in spans[0]:
            for y in spans[1]:
                for z in spans[2]:
                    cubes.setdefault((x, y, z), []).append((a, b))
    return all(any(angle_to_segment(p, a, b) <= limit
                   for a, b in cubes.get(tuple(math.floor(value / size) for value in p), ()))
               for p in points)


def test_a_rebuild_gives_the_committed_chunks():
    rings = source_rings()
    assert [chunk for chunks in sorted(chunks for _, chunks in rings) for chunk in chunks] == load()["lines"]


def test_no_source_point_is_far_from_the_line_at_sample_zooms():
    for ring, chunks in source_rings():
        coast = whole(chunks)
        source = [vector(*point) for point in ring]
        for zoom in SAMPLE_ZOOMS:
            if appears(coast) > zoom:
                continue
            line = [vector(*point) for point in at_zoom(coast, zoom)]
            assert is_within(source, line, FARTHEST_KM[zoom] / EARTH_KM), (zoom, ring[0])


# Rounding can move a point 0.8 km, so on an island under this size it alone could take off 30%.
SMALLEST_MEASURED_KM = 6


def length_km(points):
    return farthest_pair([vector(*point) for point in points])[2] * EARTH_KM


def test_no_island_is_drawn_under_70_percent_of_its_length():
    measured = 0
    for ring, chunks in source_rings():
        full = length_km(ring)
        if full < SMALLEST_MEASURED_KM:
            continue
        coast = whole(chunks)
        for zoom in SAMPLE_ZOOMS:
            if appears(coast) <= zoom:
                assert length_km(at_zoom(coast, zoom)) >= 0.7 * full, (zoom, ring[0])
        measured += 1
    assert measured > 1_000


def test_new_ireland_keeps_its_length_at_zoom_1():
    def is_new_ireland(points):
        return (all(150.5 <= p[0] <= 153.2 and -5 <= p[1] <= -2.4 for p in points)
                and length_km([p[:2] for p in points]) > 200)

    [(source, _)] = [(ring, chunks) for ring, chunks in source_rings() if is_new_ireland(ring)]
    [coast] = [c for c in coasts(load()["lines"]) if is_new_ireland(c)]
    assert appears(coast) == 1
    assert length_km(at_zoom(coast, 1)) >= 0.99 * length_km(source)


# When an island appears.

def size_zoom(across_km):
    """The zoom at which this many km are ISLAND_PT points on screen."""
    return ISLAND_PT * EARTH_KM / (GLOBE_RADIUS_PT * across_km)


@pytest.mark.parametrize("across_km", [200, 90, 60, 30, 20, 5])
def test_an_island_appears_when_it_is_3_pt_across(tmp_path, across_km):
    [coast] = built_coasts(tmp_path, [circle(-40, 30, across_km)])
    if across_km >= 20:
        assert appears(coast) == first_zoom_from(size_zoom(across_km))
    else:
        # Under 17 km it would be past zoom 6, where every island is drawn.
        assert appears(coast) == FULL_ZOOM
    assert at_zoom(coast, 6)


def test_a_sliver_waits_until_it_has_six_points(tmp_path):
    # 150 km long and 3 km wide: long enough for zoom 1, but little more than two ends there.
    sliver = [[10 + 0.675 * math.cos(2 * math.pi * i / 40), 0.0135 * math.sin(2 * math.pi * i / 40)]
              for i in range(40)]
    [coast] = built_coasts(tmp_path, [sliver + [sliver[0]]])
    assert appears(coast) > first_zoom_from(size_zoom(150))
    assert distinct(at_zoom(coast, appears(coast))) >= ISLAND_POINTS - 1


def test_no_island_is_drawn_with_fewer_than_6_points_before_zoom_6():
    early = 0
    for coast in coasts(load()["lines"]):
        if appears(coast) < FULL_ZOOM:
            # Six points with the closing repeat: five different places.
            assert distinct(at_zoom(coast, appears(coast))) >= ISLAND_POINTS - 1, coast[0]
            early += 1
    assert early > 1_000


def test_no_island_appears_before_it_is_3_pt_across_and_all_by_zoom_6():
    rings = source_rings()
    assert len(rings) == len(coasts(load()["lines"]))
    for ring, chunks in rings:
        coast = whole(chunks)
        assert appears(coast) >= min(FULL_ZOOM, first_zoom_from(size_zoom(max(length_km(ring), 0.001)))), ring[0]
        assert appears(coast) <= FULL_ZOOM
        assert at_zoom(coast, FULL_ZOOM)


@pytest.mark.parametrize("edge_km", [29, 31], ids=["near", "far"])
def test_an_island_near_a_keep_point_appears_like_any_other(tmp_path, edge_km):
    # The island is 2 km across, and the keep point `edge_km` east of its eastern end.
    keep = (math.degrees((1 + edge_km) / EARTH_KM), 0)
    [coast] = built_coasts(tmp_path, [circle(0, 0, 2)], keep=[keep])
    assert appears(coast) == FULL_ZOOM


def keep_places():
    with KEEP.open() as file:
        return {row["name"]: (float(row["lon"]), float(row["lat"])) for row in csv.DictReader(file)}


def test_keep_list_has_the_fifteen_places():
    assert set(keep_places()) == {
        "Bermuda", "Nassau", "Guam", "Wake", "Midway", "Canton", "Johnston", "Kwajalein",
        "Tarawa", "Iwo Jima", "Ascension", "Santa Maria", "Lajes", "Cocos", "Malta"}


@pytest.mark.parametrize("name", sorted(keep_places()))
def test_keep_list_islands_are_there_from_zoom_6(name):
    place = vector(*keep_places()[name])
    # Only coasts that come near are worth measuring.
    near = [coast for coast in coasts(load()["lines"])
            if min(angle(place, vector(lon, lat)) for lon, lat, _ in coast) < math.radians(2)]
    lines = [[vector(*p) for p in at_zoom(coast, 6)] for coast in near]
    closest = min((angle_to_line(place, line) for line in lines if len(line) > 1), default=math.inf)
    assert closest * EARTH_KM <= 5


@pytest.mark.parametrize("name", sorted(keep_places()))
def test_keep_list_islands_have_every_source_point_from_zoom_6(name):
    place = vector(*keep_places()[name])
    near = [(ring, chunks) for ring, chunks in source_rings()
            if min(angle(place, vector(*p)) for p in ring) * EARTH_KM <= 5
            and length_km(ring) < KEEP_ALL_POINTS_KM]
    assert near
    for ring, chunks in near:
        assert set(at_zoom(whole(chunks), 6)) == {(round(lon, 2), round(lat, 2)) for lon, lat in ring}


def test_source_point_nearest_a_keep_place_is_drawn_whenever_its_coast_is(tmp_path):
    # Ragged by far less than zoom 1 minds, so zoom 1 drops nearly every point.
    source = circle(10, 0, 600, count=2000, wiggle_deg=0.01, waves=200)
    for index in (137, 861, 1444):
        lon, lat = source[index]
        # Just outside the island, beside that point.
        keep = (lon + (lon - 10) * 0.001, lat + lat * 0.001)
        [coast] = built_coasts(tmp_path, [source], keep=[keep])
        assert (round(lon, 2), round(lat, 2)) in at_zoom(coast, 1)


@pytest.mark.parametrize("name", sorted(keep_places()))
def test_no_keep_list_island_collapses_to_one_spot(name):
    place = vector(*keep_places()[name])

    def distance(coast):
        return min(angle(place, vector(lon, lat)) for lon, lat, _ in coast)

    nearest = min(coasts(load()["lines"]), key=distance)
    assert len(set(at_zoom(nearest, 6))) > 1


@pytest.mark.parametrize("across_km", [0.2, 3, 12, 60])
def test_no_island_ring_has_fewer_than_four_points(tmp_path, across_km):
    # 0.2 km collapses to one place when rounded; the ring keeps its points all the same.
    [coast] = built_coasts(tmp_path, [circle(-40.001, 30.001, across_km, count=3)])
    assert len(at_zoom(coast, appears(coast))) >= 4
    for built in coasts(load()["lines"]):
        assert len(at_zoom(built, appears(built))) >= 4


def inside(point, ring):
    x, y = point
    odd = False
    for (x1, y1), (x2, y2) in zip(ring, ring[1:]):
        if (y1 > y) != (y2 > y) and x < x1 + (y - y1) / (y2 - y1) * (x2 - x1):
            odd = not odd
    return odd


def segments_cross(a, b, c, d):
    def side(p, q, r):
        return (q[0] - p[0]) * (r[1] - p[1]) - (q[1] - p[1]) * (r[0] - p[0])
    return side(a, b, c) * side(a, b, d) < 0 and side(c, d, a) * side(c, d, b) < 0


@pytest.mark.parametrize("zoom", SAMPLE_ZOOMS)
def test_long_island_is_separate_from_connecticut(zoom):
    long_island_point, connecticut_point = (-73.1, 40.8), (-72.8, 41.5)

    def in_the_sound(p):
        return -73.6 <= p[0] <= -72.0 and 40.9 <= p[1] <= 41.5

    found = coasts(load()["lines"])
    # The coast that reaches from Brooklyn to Montauk.
    [long_island] = [c for c in found
                     if -74.1 < min(p[0] for p in c) < -73.9 and -72.0 < max(p[0] for p in c) < -71.8
                     and 40.5 < min(p[1] for p in c) < 40.7]
    # North America: the longest coast that passes along the Sound.
    mainland = max((c for c in found if any(in_the_sound(p) for p in c)), key=len)
    assert long_island is not mainland
    island, shore = at_zoom(long_island, zoom), at_zoom(mainland, zoom)
    assert not set(island) & set(shore)
    assert not inside(connecticut_point, island)
    # Zoom 1 may cut the island down to a few points, and its middle with it.
    if zoom > 1:
        assert inside(long_island_point, island)
    near = [(c, d) for c, d in zip(shore, shore[1:]) if in_the_sound(c) or in_the_sound(d)]
    assert near, "there is a mainland shore to compare with"
    assert not any(segments_cross(a, b, c, d) for a, b in zip(island, island[1:]) for c, d in near)


# Budgets.

def bounding_circle(line):
    """The middle of a chunk and the angle from there to its farthest point."""
    vectors = [vector(point[0], point[1]) for point in line]
    total = [sum(v[axis] for v in vectors) for axis in range(3)]
    length = math.sqrt(dot(total, total))
    middle = tuple(value / length for value in total)
    return middle, max(angle(middle, v) for v in vectors)


def can_touch_screen(circle_of_chunk, lon, lat, zoom):
    """Whether a chunk's circle can show on a 390 x 844 screen centred on lon, lat.

    Near side: some of the circle is within 90 degrees of the centre. Screen: the circle's middle,
    projected, is no farther from the screen rectangle than the circle's straight-line radius,
    since projecting never pulls two places farther apart.
    """
    middle, reach = circle_of_chunk
    radius = (390 / 2 - 8) * zoom
    centre = vector(lon, lat)
    if angle(centre, middle) > math.pi / 2 + reach:
        return False
    lo, la = math.radians(lon), math.radians(lat)
    east = (-math.sin(lo), math.cos(lo), 0)
    north = (-math.sin(la) * math.cos(lo), -math.sin(la) * math.sin(lo), math.cos(la))
    beyond_x = max(abs(radius * dot(middle, east)) - 390 / 2, 0)
    beyond_y = max(abs(radius * dot(middle, north)) - 844 / 2, 0)
    return math.hypot(beyond_x, beyond_y) <= radius * 2 * math.sin(reach / 2)


def farthest_touching(reach, zoom):
    """No chunk circle of angular radius `reach` can touch the screen from farther than this angle
    from the centre of the view."""
    radius = (390 / 2 - 8) * zoom
    # How far from the middle of the screen its projected middle may be, in globe radii.
    out = math.hypot(390 / 2, 844 / 2) / radius + 2 * math.sin(reach / 2)
    # Past 90 degrees the projected middle comes back towards the screen.
    if out >= 1 or out >= math.cos(reach):
        return math.pi / 2 + reach
    return math.asin(out)


def chunks_at(lines, circles, zoom):
    """(circle, points stroked, whether fading) of every chunk with something to draw at this zoom."""
    found = []
    for line, circle_of_chunk in zip(lines, circles):
        first = appears(line)
        if zoom > first / FADE_FACTOR:
            upto = max(zoom, first)
            found.append((circle_of_chunk, sum(zoom_of(point[2]) <= upto for point in line), zoom < first))
    return found


def worst_view(lines, circles, zoom):
    """The most points stroked at this zoom over centres every 5 degrees: every drawn point of
    each chunk that can touch the screen, fading or not. Returns (points, lat, lon)."""
    chunks = [(c, count) for c, count, _ in chunks_at(lines, circles, zoom)]
    # A quick first pass, only for speed. It must let through everything the exact test would.
    limits = [math.cos(farthest_touching(reach, zoom)) for (_, reach), _ in chunks]
    worst = (0, 0, 0)
    for lat in range(-90, 91, 5):
        for lon in range(-180, 180, 5):
            view = vector(lon, lat)
            near = [(c, n) for (c, n), limit in zip(chunks, limits) if dot(view, c[0]) >= limit]
            # Only a view that could beat the worst so far needs the exact test.
            if sum(n for _, n in near) > worst[0]:
                total = sum(n for c, n in near if can_touch_screen(c, lon, lat, zoom))
                worst = max(worst, (total, lat, lon))
    return worst


@functools.cache
def file_chunks():
    lines = load()["lines"]
    return lines, [bounding_circle(line) for line in lines]


@pytest.mark.parametrize("zoom", [1, 2.5, 6, 10])
def test_stroked_point_rule_never_drops_a_point_on_screen(zoom):
    line = [[lon, lat, 0] for lon, lat in circle(10, 40, 900, count=40)]
    chunk = bounding_circle(line)
    radius = (390 / 2 - 8) * zoom
    for lat in range(-80, 81, 5):
        for lon in range(-80, 101, 5):
            lo, la = math.radians(lon), math.radians(lat)
            east = (-math.sin(lo), math.cos(lo), 0)
            north = (-math.sin(la) * math.cos(lo), -math.sin(la) * math.sin(lo), math.cos(la))
            shows = any(dot(v, vector(lon, lat)) >= 0 and abs(radius * dot(v, east)) <= 195
                        and abs(radius * dot(v, north)) <= 422
                        for v in (vector(p[0], p[1]) for p in line))
            assert can_touch_screen(chunk, lon, lat, zoom) or not shows


# Every half zoom. 12,000 is still the target, to be settled on the phone. 16,000 is a regression guard.
@pytest.mark.parametrize("zoom", [1 + step / 2 for step in range(19)])
def test_worst_view_stays_within_the_point_budget(zoom):
    count, lat, lon = worst_view(*file_chunks(), zoom)
    print(f"zoom {zoom}: worst view {count} points, centre {lat} {lon}")
    assert count <= 16_000  # [tune]


# (latitude, longitude, zoom) of the views the Swift rule is checked on: heavy views at several
# zooms, the antimeridian, the poles, either side of zoom 6 and the closest zoom.
FIXTURE_VIEWS = [
    (70, 170, 1), (80, 85, 1.5), (55, 145, 2.5), (80, 25, 3), (65, 10, 5.1), (60, 15, 5.5),
    (65, 5, 6), (65, 10, 6), (40, -40, 1), (40.7, -74, 2.99), (40.7, -74, 5.99), (40.7, -74, 6),
    (-16, 180, 4), (90, 0, 3), (-90, 0, 1), (19.28, 166.64, 10)]


def drawn_in_view(lines, circles, lat, lon, zoom):
    """The chunks and points this view strokes, and how many of those points are fading."""
    drawn = [(count, fading) for circle_of_chunk, count, fading in chunks_at(lines, circles, zoom)
             if can_touch_screen(circle_of_chunk, lon, lat, zoom)]
    return {"lat": lat, "lon": lon, "zoom": zoom, "chunks": len(drawn),
            "points": sum(count for count, _ in drawn),
            "fading": sum(count for count, fading in drawn if fading)}


def test_culling_fixture_is_current():
    """Run with EXPORT_FIXTURES=1 to write the fixture after the coastline or the rule changes."""
    views = [drawn_in_view(*file_chunks(), *view) for view in FIXTURE_VIEWS]
    assert any(view["fading"] for view in views)
    expected = {"note": "Exported by tools/tests/test_coastlines.py. Never edit by hand.",
                "width": 390, "height": 844, "globeRadius": 390 / 2 - 8, "views": views}
    if os.environ.get("EXPORT_FIXTURES"):
        FIXTURE.parent.mkdir(parents=True, exist_ok=True)
        FIXTURE.write_text(json.dumps(expected, indent=1) + "\n")
    assert FIXTURE.exists(), "export it with EXPORT_FIXTURES=1"
    assert json.loads(FIXTURE.read_text()) == expected


def test_file_is_under_2_mb():
    assert OUTPUT.stat().st_size < 2 * 1024 * 1024


def test_build_is_deterministic(tmp_path):
    big = circle(10, 20, 300, count=200, wiggle_deg=0.05, waves=20)
    first = [big[:101], circle(-5, 0, 40)]
    second = [circle(30, 30, 5)]
    # The second run sees the same lines in another order: the output must not care.
    pieces = [big[100:]]
    one = build(tmp_path, first + pieces, name="a", more_lines=second)
    two = build(tmp_path, (first + pieces)[::-1], name="b", more_lines=second)
    assert one.read_bytes() == two.read_bytes()


@pytest.mark.parametrize("city", [(-17.45, 14.69), (18.42, -33.92), (151.21, -33.87)],
                         ids=["Dakar", "Cape Town", "Sydney"])
def test_lon_lat_order_not_swapped(city):
    assert min(km_between(city, point) for point in points()) < 200
