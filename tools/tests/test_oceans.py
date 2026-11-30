import json
import struct

import pytest

import build_oceans

# The layout, as landmask.bin: magic, version, columns, rows (little-endian), then one byte to a
# cell, row by row from the south, each from 180 W.
HEADER = struct.Struct("<4sHHH")
COLUMNS, ROWS = 360, 180
NONE, ATLANTIC, PACIFIC, INDIAN, ARCTIC, SOUTHERN, UNSET = 0, 1, 2, 3, 4, 5, 255


def cell(data, lat, lon):
    row = min(int((lat + 90) // 1), ROWS - 1)
    column = int((lon + 180) // 1) % COLUMNS
    return data[HEADER.size + row * COLUMNS + column]


# The rules, on made-up seas.

def square(west, south, east, north):
    return [[west, south], [east, south], [east, north], [west, north], [west, south]]


def sea(name, *rings, featurecla="sea"):
    return {"type": "Feature", "properties": {"name": name, "featurecla": featurecla},
            "geometry": {"type": "Polygon", "coordinates": list(rings)}}


def build(tmp_path, features, table):
    source = tmp_path / "marine.geojson"
    source.write_text(json.dumps({"type": "FeatureCollection", "features": features}))
    names = tmp_path / "ocean_names.csv"
    names.write_text("name,ocean\n" + "".join(f"{name},{ocean}\n" for name, ocean in table.items()))
    output = tmp_path / "oceans.bin"
    build_oceans.build(source, names, output)
    return output.read_bytes()


def test_a_cell_whose_centre_is_in_a_sea_reads_that_seas_ocean(tmp_path):
    seas = [sea("West", square(-180, -90, 0, 90)), sea("East", square(0, -90, 180, 90))]
    data = build(tmp_path, seas, {"West": "pacific", "East": "indian"})
    assert HEADER.unpack_from(data) == (b"JBOC", 1, COLUMNS, ROWS)
    assert len(data) == HEADER.size + COLUMNS * ROWS
    assert [cell(data, 0, -90), cell(data, 0, 90)] == [PACIFIC, INDIAN]
    assert [cell(data, -89.5, -179.5), cell(data, 89.5, 179.5)] == [PACIFIC, INDIAN]


def test_a_sea_missing_from_the_table_fails_the_build_by_name(tmp_path):
    seas = [sea("West", square(-180, -90, 0, 90)), sea("New Sea", square(0, -90, 180, 90))]
    with pytest.raises(ValueError, match="New Sea"):
        build(tmp_path, seas, {"West": "pacific"})
    assert not (tmp_path / "oceans.bin").exists()


def test_a_cell_in_no_sea_takes_the_nearest_seas_ocean(tmp_path):
    # Land from 10 W to 10 E: each side is nearer its own sea.
    seas = [sea("West", square(-180, -90, -10, 90)), sea("East", square(10, -90, 180, 90))]
    data = build(tmp_path, seas, {"West": "pacific", "East": "indian"})
    assert [cell(data, 0.5, -9.5), cell(data, 0.5, -0.5)] == [PACIFIC, PACIFIC]
    assert [cell(data, 0.5, 0.5), cell(data, 0.5, 9.5)] == [INDIAN, INDIAN]
    assert UNSET not in data[HEADER.size:]


def test_the_nearest_sea_may_be_across_the_antimeridian(tmp_path):
    seas = [sea("West", square(-180, -90, -170, 90)), sea("Far", square(100, -90, 110, 90))]
    data = build(tmp_path, seas, {"West": "pacific", "Far": "indian"})
    assert cell(data, 0.5, 179.5) == PACIFIC


def test_a_degree_of_longitude_is_shorter_away_from_the_equator(tmp_path):
    # From 60.5 N 0.5 E: 8 degrees east is about 440 km, 5 degrees north about 560 km.
    seas = [sea("North", square(-1, 65, 2, 66)), sea("East", square(8, 60, 9, 61))]
    data = build(tmp_path, seas, {"North": "arctic", "East": "atlantic"})
    assert cell(data, 60.5, 0.5) == ATLANTIC


def test_seas_equally_near_give_the_lower_value(tmp_path):
    # One cell of land at 0.5 E, with a sea on each side of it.
    for west, east in (("indian", "pacific"), ("pacific", "indian")):
        seas = [sea("West", square(-180, -90, 0, 90)), sea("East", square(1, -90, 180, 90))]
        data = build(tmp_path, seas, {"West": west, "East": east})
        assert cell(data, 0.5, 0.5) == PACIFIC


def test_an_unnamed_water_area_has_no_say(tmp_path):
    seas = [sea("West", square(-180, -90, 0, 90)), sea(None, square(0, -90, 180, 90))]
    data = build(tmp_path, seas, {"West": "pacific"})
    assert set(data[HEADER.size:]) == {PACIFIC}
