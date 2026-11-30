import csv
import hashlib
import json
import math
import struct
from pathlib import Path

import pytest

import build_wind
import extract_wind_source

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "data/wind_ncep_600hpa.csv"
OUTPUT = ROOT / "App/Resources/World/wind.bin"

# The layout, as oceans.bin: magic, version, columns, rows (little-endian), then u and v in km/h as
# two Float32 to a cell, row by row from the south, each from 180 W.
HEADER = struct.Struct("<4sHHH")
CELL = struct.Struct("<ff")
COLUMNS, ROWS = 72, 36


def cell(row, column):
    return CELL.unpack_from(OUTPUT.read_bytes(), HEADER.size + (row * COLUMNS + column) * CELL.size)


def source_rows():
    lines = [line for line in SOURCE.read_text(encoding="utf-8").splitlines()
             if not line.startswith("#")]
    return list(csv.DictReader(lines))


def source_nodes():
    return {(float(row["lat"]), float(row["lon"])): (float(row["u_ms"]), float(row["v_ms"]))
            for row in source_rows()}


# The built file.

def test_the_file_is_a_header_and_two_floats_for_every_five_degree_cell():
    data = OUTPUT.read_bytes()
    assert HEADER.unpack_from(data) == (b"JBWD", 1, COLUMNS, ROWS)
    assert len(data) == HEADER.size + COLUMNS * ROWS * CELL.size
    assert len(data) < 50_000


def test_no_cell_is_nan_or_infinite_and_every_value_is_within_200_kmh():
    values = [value for row in range(ROWS) for column in range(COLUMNS) for value in cell(row, column)]
    assert all(math.isfinite(value) and abs(value) <= 200 for value in values)


def test_build_is_deterministic_and_matches_the_committed_file(tmp_path):
    one, two = tmp_path / "one.bin", tmp_path / "two.bin"
    build_wind.build(SOURCE, one)
    build_wind.build(SOURCE, two)
    assert one.read_bytes() == two.read_bytes() == OUTPUT.read_bytes()


def test_the_build_script_updates_only_its_own_manifest_entry(tmp_path, monkeypatch):
    stale = {"version": 1, "sha256": "stale"}
    (tmp_path / "manifest.json").write_text(json.dumps({"files": {"oceans.bin": stale}}))
    monkeypatch.setattr(build_wind, "OUTPUT", tmp_path / "wind.bin")
    build_wind.main()
    own = {"version": 1, "sha256": hashlib.sha256((tmp_path / "wind.bin").read_bytes()).hexdigest()}
    assert json.loads((tmp_path / "manifest.json").read_text())["files"] == {
        "oceans.bin": stale, "wind.bin": own}


# The committed source.

def test_the_source_holds_every_node_of_the_grid_once_for_both_u_and_v():
    expected = {(90 - 2.5 * i, 2.5 * j) for i in range(73) for j in range(144)}
    assert len(source_rows()) == 73 * 144
    nodes = source_nodes()
    assert set(nodes) == expected
    assert all(math.isfinite(u) and math.isfinite(v) for u, v in nodes.values())


def test_the_source_says_where_it_came_from():
    header = [line for line in SOURCE.read_text(encoding="utf-8").splitlines() if line.startswith("#")]
    said = dict(line[2:].split(": ", 1) for line in header)
    assert said["dataset"].startswith("NCEP-NCAR Reanalysis 1")
    assert said["u url"].startswith("https://psl.noaa.gov/") and "uwnd" in said["u url"]
    assert said["v url"].startswith("https://psl.noaa.gov/") and "vwnd" in said["v url"]
    assert len(said["retrieved"]) == len("2026-11-30")
    assert "1991-2020" in said["period"]
    assert said["citation"] == ("Kalnay et al.,The NCEP/NCAR 40-year reanalysis project, "
                                "Bull. Amer. Meteor. Soc., 77, 437-470, 1996")
    assert "NOAA PSL, Boulder, Colorado, USA" in said["acknowledgement"]


# Cells worked by hand: the nine nodes of each, and the weights 1/4, 1/2, 1/4 each way.

@pytest.mark.parametrize("row, column, lats, lons", [
    (27, 25, (45, 47.5, 50), (305, 307.5, 310)),    # holds Gander
    (35, 36, (85, 87.5, 90), (0, 2.5, 5)),          # north polar
    (0, 36, (-90, -87.5, -85), (0, 2.5, 5)),        # south polar
    (18, 71, (0, 2.5, 5), (175, 177.5, 180)),       # west of the 180 seam
    (18, 0, (0, 2.5, 5), (180, 182.5, 185)),        # east of it
    (18, 35, (0, 2.5, 5), (355, 357.5, 0)),         # across the source's own seam at 0
], ids=["gander", "north-pole", "south-pole", "seam-west", "seam-east", "greenwich"])
def test_a_cell_is_the_weighted_value_of_its_nine_nodes(row, column, lats, lons):
    nodes = source_nodes()
    weights = (0.25, 0.5, 0.25)
    for part in (0, 1):
        expected = 3.6 * sum(
            weights[i] * weights[j] * nodes[(float(lat), float(lon))][part]
            for i, lat in enumerate(lats) for j, lon in enumerate(lons))
        assert cell(row, column)[part] == pytest.approx(expected, abs=1e-4)


# Strips of 5 degrees from 40 to 55 N, over each ocean's own longitudes.

@pytest.mark.parametrize("row", [26, 27, 28], ids=["40-45N", "45-50N", "50-55N"])
@pytest.mark.parametrize("west, east", [(-60, -10), (150, 230)], ids=["atlantic", "pacific"])
def test_the_westerlies_blow_east_over_the_northern_oceans(row, west, east):
    columns = [((lon + 180) // 5) % COLUMNS for lon in range(west, east, 5)]
    assert sum(cell(row, column)[0] for column in columns) / len(columns) > 0


# The one-off extraction.

def test_the_months_are_averaged_by_their_length():
    # One node. January 1 m/s and February 2 m/s, the rest calm.
    months = [[[1.0]], [[2.0]]] + [[[0.0]] for _ in range(10)]
    assert extract_wind_source.annual_mean(months) == [[pytest.approx((31 * 1 + 28 * 2) / 365)]]


def test_the_text_response_reads_as_months_of_rows():
    text = ("Dataset {\n} x.nc;\n---------\nuwnd[2][1][2][3]\n"
            "[0][0][0], 1.0, 2.0, 3.0\n[0][0][1], 4.0, 5.0, 6.0\n"
            "[1][0][0], 7.0, 8.0, 9.0\n[1][0][1], 10.0, 11.0, 12.0\n\n")
    assert extract_wind_source.read_ascii(text, months=2, lats=2, lons=3) == [
        [[1, 2, 3], [4, 5, 6]], [[7, 8, 9], [10, 11, 12]]]


@pytest.mark.parametrize("last", ["[1][0][1], 10.0, 11.0\n", "[1][0][1], 10.0, 11.0, -9.96921E36\n", ""],
                         ids=["short-row", "missing-value", "missing-row"])
def test_a_cut_or_holed_response_is_refused(last):
    text = ("---------\n[0][0][0], 1.0, 2.0, 3.0\n[0][0][1], 4.0, 5.0, 6.0\n"
            "[1][0][0], 7.0, 8.0, 9.0\n" + last)
    with pytest.raises(ValueError):
        extract_wind_source.read_ascii(text, months=2, lats=2, lons=3)
