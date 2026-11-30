import json

import pytest

import reference_geography


def test_the_committed_golden_legs_are_what_the_reference_writes():
    committed = json.loads(reference_geography.OUTPUT.read_text())["legs"]
    # A distance may differ in its last place between two machines' maths libraries.
    for entry, built in zip(committed, reference_geography.legs(), strict=True):
        assert entry == built | {"distanceKm": pytest.approx(built["distanceKm"], abs=0.01)}
