import json

import pytest

import reference_wind


def test_the_committed_golden_winds_are_what_the_reference_writes():
    committed = json.loads(reference_wind.OUTPUT.read_text())
    # The last places may differ between two machines' maths libraries.
    for entry, built in zip(committed["legs"], reference_wind.legs(), strict=True):
        assert entry == built | {key: pytest.approx(built[key], abs=0.001)
                                 for key in ("tailwindOutKmh", "tailwindBackKmh")}
    for entry, built in zip(committed["rings"], reference_wind.rings(), strict=True):
        assert entry == built | {"distanceKm": pytest.approx(built["distanceKm"], abs=0.001)}


def test_the_reference_flies_the_way_back_over_the_same_points():
    # What the fixture states as -out is also what flying the leg from the far end gives.
    wind = reference_wind.read_wind()
    gander, shannon = (48.9369, -54.5681), (52.7020, -8.9248)
    assert reference_wind.leg_tailwind(wind, shannon, gander) == pytest.approx(
        -reference_wind.leg_tailwind(wind, gander, shannon), abs=1e-9)
