import json

import pytest

import reference_charting


def test_the_committed_charting_fixture_is_what_the_reference_writes():
    committed = json.loads(reference_charting.OUTPUT.read_text())
    airports = {x["id"]: x for x in json.loads(reference_charting.AIRPORTS.read_text())}
    wind = reference_charting.wind_ref.read_wind()
    for row in committed["legs"]:
        status, kind, distance, effective, _ = reference_charting.classify(
            row["plane"], row["from"], row["to"], airports, wind)
        assert (row["status"], row["gap"]) == (status, kind)
        assert row["distanceKm"] == pytest.approx(distance, abs=0.01)
        assert row["effectiveRangeKm"] == pytest.approx(effective, abs=0.01)


def test_the_reference_disagreeing_with_the_document_writes_nothing(monkeypatch, tmp_path):
    monkeypatch.setattr(reference_charting, "OUTPUT", tmp_path / "out.json")
    monkeypatch.setattr(reference_charting, "EXPECTED",
                        [("dakota", "KLGA", "CYQX", "charted", None)])
    with pytest.raises(SystemExit):
        reference_charting.main()
    assert not (tmp_path / "out.json").exists()


# The diversion layer (Systems Detail 4.3, decided 14 Dec 2026).

def test_the_reference_band_uses_the_diversion_layer():
    committed = json.loads(reference_charting.OUTPUT.read_text())
    rows = {(row["from"], row["to"]): row for row in committed["bandLegs"]}
    for start, end in [("KLGA", "CYYZ"), ("KLGA", "KMDW"), ("KLGA", "KATL"), ("LOWW", "LSZH")]:
        assert rows[(start, end)]["broken"] is False, (start, end)
    for start, end in [("KLGA", "TXKF"), ("CYQX", "EINN"), ("BIKF", "EGPK")]:
        assert rows[(start, end)]["broken"] is True, (start, end)
        assert rows[(start, end)]["worstMinutes"] > 0


def test_the_five_golden_legs_are_what_they_were_before_the_layer():
    committed = json.loads(reference_charting.OUTPUT.read_text())
    assert [(r["plane"], r["to"], r["status"], r["gap"]) for r in committed["legs"]] == [
        ("dakota", "CYUL", "charted", None), ("dakota", "CYQX", "justBeyond", "km"),
        ("dakota", "TXKF", "justBeyond", "band"), ("dakota", "EINN", "uncharted", None),
        ("skymaster", "CYQX", "charted", None)]


def test_the_latitude_bucket_changes_no_band_answer(monkeypatch):
    airports = {x["id"]: x for x in json.loads(reference_charting.AIRPORTS.read_text())}
    plane = reference_charting.PLANES["dakota"]

    def minutes():
        return [round(reference_charting.band_worst_minutes(
            (airports[a]["latDeg"], airports[a]["lonDeg"]), (airports[b]["latDeg"], airports[b]["lonDeg"]),
            plane, airports), 3) for _, a, b, _ in reference_charting.BAND_EXPECTED]

    with_bucket = minutes()
    monkeypatch.setattr(reference_charting, "USE_BUCKET", False)
    assert minutes() == with_bucket
