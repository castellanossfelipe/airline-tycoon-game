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


# The diversion fields: large and medium airports near the curated ones, never drawn (Systems Detail 4.3).

DIVERSION = ROOT / "App/Resources/World/diversion_fields.json"
FIELD_KEYS = {"id", "latDeg", "lonDeg"}


def load_fields():
    return json.loads(DIVERSION.read_text())


def curated_ids():
    ids = set()
    for row in curated_rows():
        ids |= {row["id"], row["ourairports"] or row["id"]}
    return ids


def test_diversion_layer_is_non_empty_and_each_field_has_its_three_keys():
    fields = load_fields()
    assert len(fields) > 1000
    assert all(set(field) == FIELD_KEYS for field in fields)


def test_diversion_layer_has_no_curated_airport():
    assert {field["id"] for field in load_fields()} & curated_ids() == set()


def test_every_diversion_field_is_within_2000_km_of_a_curated_airport():
    curated = load()
    for field in load_fields():
        assert min(km(field, a) for a in curated) <= 2000, field["id"]


def test_every_diversion_field_is_a_large_or_medium_airport_at_its_ourairports_position():
    records = source_records()
    for field in load_fields():
        record = records[field["id"]]
        assert record["type"] in {"large_airport", "medium_airport"}, field["id"]
        assert field["latDeg"] == float(record["latitude_deg"])
        assert field["lonDeg"] == float(record["longitude_deg"])


def test_diversion_layer_includes_every_qualifying_field_in_the_region():
    curated, ids = load(), curated_ids()
    built = {field["id"] for field in load_fields()}
    for ident, record in source_records().items():
        if record["type"] not in {"large_airport", "medium_airport"} or ident in ids:
            continue
        if not record["latitude_deg"] or not record["longitude_deg"]:
            continue
        place = {"latDeg": float(record["latitude_deg"]), "lonDeg": float(record["longitude_deg"])}
        near = any(km(place, a) <= 2000 for a in curated)
        # Within a metre of the edge, the float rounding may go either way.
        edge = any(abs(km(place, a) - 2000) < 0.001 for a in curated)
        assert (ident in built) == near or edge, ident


def test_diversion_build_is_sorted_unique_and_matches_the_committed_file(tmp_path):
    ids = [field["id"] for field in load_fields()]
    assert ids == sorted(set(ids))
    out = tmp_path / "diversion_fields.json"
    build_world.build_diversion_fields(CURATED, SOURCE, out)
    assert out.read_bytes() == DIVERSION.read_bytes()


def test_the_manifest_covers_the_diversion_file():
    import hashlib
    files = json.loads((OUTPUT.parent / "manifest.json").read_text())["files"]
    assert files["diversion_fields.json"]["sha256"] == hashlib.sha256(DIVERSION.read_bytes()).hexdigest()


def fields_of(tmp_path, records, rows=None):
    out = tmp_path / "fields.json"
    build_world.build_diversion_fields(write_csv(tmp_path / "curated.csv", rows or [ROW]),
                                       write_csv(tmp_path / "source.csv", records), out)
    return json.loads(out.read_text())


NEAR = {"ident": "BBBB", "type": "medium_airport", "latitude_deg": "11", "longitude_deg": "-20",
        "elevation_ft": "5"}


def test_a_medium_airport_in_range_is_kept(tmp_path):
    assert fields_of(tmp_path, [RECORD, NEAR]) == [{"id": "BBBB", "latDeg": 11.0, "lonDeg": -20.0}]


def test_a_large_airport_in_range_is_kept(tmp_path):
    assert len(fields_of(tmp_path, [RECORD, NEAR | {"type": "large_airport"}])) == 1


@pytest.mark.parametrize("kind", ["small_airport", "closed", "heliport", "seaplane_base"])
def test_other_types_are_dropped(tmp_path, kind):
    assert fields_of(tmp_path, [RECORD, NEAR | {"type": kind}]) == []


def test_a_field_beyond_2000_km_is_dropped(tmp_path):
    assert fields_of(tmp_path, [RECORD, NEAR | {"latitude_deg": "40"}]) == []


def test_a_curated_airport_is_excluded_even_when_its_ourairports_id_differs(tmp_path):
    row = ROW | {"id": "AAAA", "ourairports": "XX-0001"}
    twin = NEAR | {"ident": "XX-0001"}
    assert fields_of(tmp_path, [RECORD | {"ident": "XX-0001", "type": "closed"}, twin], [row]) == []


def test_a_record_without_a_position_is_skipped_and_counted(tmp_path, capsys):
    assert fields_of(tmp_path, [RECORD, NEAR | {"latitude_deg": ""}]) == []
    assert "1 skipped" in capsys.readouterr().out
