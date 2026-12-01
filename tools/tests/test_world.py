import csv
import json
import math
import urllib.request
from pathlib import Path

import pytest

import build_world

ROOT = Path(__file__).resolve().parents[2]
CURATED = ROOT / "data/airports_era3.csv"
OUTPUT = ROOT / "App/Resources/World/airports.json"
SOURCE = build_world.CACHE / build_world.SOURCE

FIELDS = {"id", "city", "name", "tags", "latDeg", "lonDeg", "elevationFt", "baseRunwayM", "hot"}
TAGS = set("SHXGIBRW")
AIRPORT_TYPES = {"large_airport", "medium_airport", "small_airport", "closed"}
EARTH_KM = 6371


def load():
    return json.loads(OUTPUT.read_text())


def curated_rows():
    with CURATED.open(encoding="utf-8", newline="") as file:
        return list(csv.DictReader(file))


def source_records():
    assert SOURCE.exists(), "run tools/build_world.py to fetch the source"
    with SOURCE.open(encoding="utf-8", newline="") as file:
        return {record["ident"]: record for record in csv.DictReader(file)}


def km(a, b):
    la, lb = math.radians(a["latDeg"]), math.radians(b["latDeg"])
    dlon = math.radians(b["lonDeg"] - a["lonDeg"])
    h = math.sin((lb - la) / 2) ** 2 + math.cos(la) * math.cos(lb) * math.sin(dlon / 2) ** 2
    return 2 * EARTH_KM * math.asin(math.sqrt(h))


# The built file.

def test_there_are_61_airports():
    assert len(load()) == 61


# The North Atlantic list of S0.3, as decided. Other regions arrive at S3.1.
NORTH_ATLANTIC = """
KLGA KPHL KBOS KDCA CYUL CYYZ KCLE TXKF KMDW EHAM EBBR EDDF EGLL EDDH LFPB EDDI EKCH EGPK BIRK BIKF
BIVM BIIS BIAR BIEG BGBW BGSF CYQX CYYR EINN CYFB LPAZ LPPT LEMD LIRA CYHZ KDTW KSTL KATL KMIA CYWG
KHOU KMSP MYNN MUHA TJSJ EIDW ENFB ESSB EFHK LSZH LOWW LIML LKPR EPWA GMMN GCLP MKJP TTPP DAAG SVMI
""".split()


def test_the_airports_are_the_north_atlantic_list_and_sydney():
    # Sydney came early, for S1.5's route to the far side of the globe.
    assert sorted(airport["id"] for airport in load()) == sorted(NORTH_ATLANTIC + ["YSSY"])


def test_every_airport_has_every_field():
    for airport in load():
        assert set(airport) == FIELDS
        assert airport["id"] and airport["city"] and airport["name"] and airport["tags"]
        assert isinstance(airport["elevationFt"], int)


def test_every_airport_has_the_placeholder_runway_and_is_not_hot():
    assert {(airport["baseRunwayM"], airport["hot"]) for airport in load()} == {(2000, False)}


def test_ids_are_unique_sorted_and_those_of_the_curated_list():
    ids = [airport["id"] for airport in load()]
    assert ids == sorted(set(ids))
    assert ids == sorted(row["id"] for row in curated_rows())


def test_every_tag_is_allowed():
    assert {tag for airport in load() for tag in airport["tags"]} <= TAGS


def test_latitudes_and_longitudes_are_in_range():
    for airport in load():
        assert -90 <= airport["latDeg"] <= 90
        assert -180 <= airport["lonDeg"] <= 180


@pytest.mark.parametrize("code", ["CYQX", "EINN", "KLGA", "TXKF"],
                         ids=["Gander", "Shannon", "LaGuardia", "Bermuda"])
def test_the_named_airport_is_present(code):
    assert code in {airport["id"] for airport in load()}


def test_no_two_airports_are_within_5_km():
    airports = load()
    close = [(a["id"], b["id"]) for i, a in enumerate(airports) for b in airports[i + 1:] if km(a, b) <= 5]
    assert close == []


def test_no_circle_2000_km_across_holds_more_than_25_airports():
    airports = load()
    count, centre = max((sum(km(a, b) <= 1000 for b in airports), a["id"]) for a in airports)
    print(f"worst circle: {count} airports around {centre}")
    assert count <= 25, f"{count} airports around {centre}"


# The built file against its sources.

def test_every_position_and_elevation_is_its_ourairports_record():
    records = source_records()
    built = {airport["id"]: airport for airport in load()}
    for row in curated_rows():
        record = records[row["ourairports"] or row["id"]]
        airport = built[row["id"]]
        assert airport["latDeg"] == float(record["latitude_deg"])
        assert airport["lonDeg"] == float(record["longitude_deg"])
        assert airport["elevationFt"] == int(record["elevation_ft"])


def test_all_61_rows_are_airport_records_but_the_one_with_allow_type():
    records = source_records()
    rows = curated_rows()
    assert len(rows) == 61
    for row in rows:
        kind = records[row["ourairports"] or row["id"]]["type"]
        assert kind in AIRPORT_TYPES or kind == row["allow_type"], row["id"]
    assert [row["id"] for row in rows if row["allow_type"]] == ["BGBW"]


def test_build_is_deterministic_and_matches_the_committed_file(tmp_path):
    assert SOURCE.exists(), "run tools/build_world.py to fetch the source"
    one, two = tmp_path / "one.json", tmp_path / "two.json"
    build_world.build(CURATED, SOURCE, one)
    build_world.build(CURATED, SOURCE, two)
    assert one.read_bytes() == two.read_bytes() == OUTPUT.read_bytes()


# The rules, on made-up rows.

ROW = {"id": "AAAA", "city": "Town", "name": "Field", "tags": "H G",
       "ourairports": "", "allow_type": "", "note": "", "base_runway_m": "2000", "hot": "false"}
RECORD = {"ident": "AAAA", "type": "small_airport", "latitude_deg": "10.5",
          "longitude_deg": "-20.25", "elevation_ft": "-11"}


def write_csv(path, rows):
    with path.open("w", encoding="utf-8", newline="") as file:
        writer = csv.DictWriter(file, list(rows[0]))
        writer.writeheader()
        writer.writerows(rows)
    return path


def build(tmp_path, rows, records):
    output = tmp_path / "airports.json"
    build_world.build(write_csv(tmp_path / "curated.csv", rows),
                      write_csv(tmp_path / "source.csv", records), output)
    return json.loads(output.read_text())


def test_a_row_takes_position_and_elevation_from_the_record_with_its_id(tmp_path):
    assert build(tmp_path, [ROW], [RECORD]) == [
        {"id": "AAAA", "city": "Town", "name": "Field", "tags": ["H", "G"],
         "latDeg": 10.5, "lonDeg": -20.25, "elevationFt": -11, "baseRunwayM": 2000, "hot": False}]


def test_the_ourairports_column_overrides_the_id_in_the_join(tmp_path):
    wrong = RECORD | {"type": "heliport", "latitude_deg": "60"}
    closed = RECORD | {"ident": "XX-0001", "type": "closed", "latitude_deg": "50"}
    [airport] = build(tmp_path, [ROW | {"ourairports": "XX-0001"}], [wrong, closed])
    assert airport["id"] == "AAAA"
    assert airport["latDeg"] == 50


@pytest.mark.parametrize("row", [ROW | {"id": "BBBB"}, ROW | {"ourairports": "XX-0009"}],
                         ids=["id", "ourairports"])
def test_a_code_missing_from_ourairports_fails_the_build(tmp_path, row):
    with pytest.raises(ValueError, match="BBBB|XX-0009"):
        build(tmp_path, [row], [RECORD])


@pytest.mark.parametrize("kind", ["heliport", "seaplane_base", "balloonport"])
def test_a_record_that_is_not_an_airport_is_rejected(tmp_path, kind):
    """An oil platform is typed as a heliport."""
    with pytest.raises(ValueError, match=f"AAAA.*{kind}"):
        build(tmp_path, [ROW], [RECORD | {"type": kind}])


@pytest.mark.parametrize("kind", sorted(AIRPORT_TYPES))
def test_every_airport_type_passes(tmp_path, kind):
    assert len(build(tmp_path, [ROW], [RECORD | {"type": kind}])) == 1


def test_a_heliport_with_allow_type_heliport_passes(tmp_path):
    assert len(build(tmp_path, [ROW | {"allow_type": "heliport"}], [RECORD | {"type": "heliport"}])) == 1


@pytest.mark.parametrize("kind", ["balloonport", "seaplane_base"])
def test_allow_type_matches_only_its_own_type(tmp_path, kind):
    with pytest.raises(ValueError, match=kind):
        build(tmp_path, [ROW | {"allow_type": "heliport"}], [RECORD | {"type": kind}])


def test_allow_type_on_an_airport_record_is_harmless(tmp_path):
    assert len(build(tmp_path, [ROW | {"allow_type": "heliport"}], [RECORD])) == 1


@pytest.mark.parametrize("field", ["latitude_deg", "longitude_deg", "elevation_ft"])
def test_a_record_without_a_position_or_elevation_fails_the_build(tmp_path, field):
    with pytest.raises(ValueError, match=f"AAAA.*{field}"):
        build(tmp_path, [ROW], [RECORD | {field: ""}])


@pytest.mark.parametrize("column", ["id", "city", "name", "tags"])
def test_an_empty_required_column_fails_the_build(tmp_path, column):
    with pytest.raises(ValueError, match=column):
        build(tmp_path, [ROW | {column: ""}], [RECORD])


@pytest.mark.parametrize("column", ["base_runway_m", "hot"])
def test_a_row_without_its_runway_data_fails_the_build(tmp_path, column):
    with pytest.raises(ValueError, match=f"AAAA.*{column}"):
        build(tmp_path, [ROW | {column: ""}], [RECORD])


def test_hot_is_true_or_false_and_nothing_else(tmp_path):
    [airport] = build(tmp_path, [ROW | {"hot": "true"}], [RECORD])
    assert airport["hot"] is True
    with pytest.raises(ValueError, match="AAAA.*hot"):
        build(tmp_path, [ROW | {"hot": "yes"}], [RECORD])


def test_an_unknown_tag_fails_the_build(tmp_path):
    with pytest.raises(ValueError, match="AAAA.*Q"):
        build(tmp_path, [ROW | {"tags": "H Q"}], [RECORD])


def test_a_repeated_id_fails_the_build(tmp_path):
    with pytest.raises(ValueError, match="AAAA"):
        build(tmp_path, [ROW, ROW], [RECORD])


def test_an_interrupted_download_leaves_nothing_in_the_cache(tmp_path, monkeypatch):
    def cut_off(url, path):
        Path(path).write_text("half a fi")
        raise OSError("connection lost")

    monkeypatch.setattr(urllib.request, "urlretrieve", cut_off)
    with pytest.raises(OSError):
        build_world.fetch("https://example.invalid/source", tmp_path / "cache/source")
    assert not (tmp_path / "cache/source").exists()
