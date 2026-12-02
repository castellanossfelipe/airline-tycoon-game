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
