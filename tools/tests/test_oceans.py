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
