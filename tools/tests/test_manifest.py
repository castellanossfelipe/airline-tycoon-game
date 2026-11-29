import hashlib
import json
from pathlib import Path

import pytest

import build_coastlines
import build_landmask
import build_world

WORLD = Path(__file__).resolve().parents[2] / "App/Resources/World"


def sha256(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def test_manifest_hashes_match_the_built_files():
    files = json.loads((WORLD / "manifest.json").read_text())["files"]
    built = sorted(path.name for path in WORLD.iterdir()
                   if path.suffix in {".json", ".bin"} and path.name != "manifest.json")
    assert sorted(files) == built
    assert {"airports.json", "coastlines.json", "landmask.bin"} <= set(files)
    for name, entry in files.items():
        assert entry == {"version": 1, "sha256": sha256(WORLD / name)}, name


def test_the_manifest_lists_the_data_files_and_not_itself(tmp_path):
    (tmp_path / "b.bin").write_bytes(b"two")
    (tmp_path / "a.json").write_bytes(b"one")
    (tmp_path / ".DS_Store").write_bytes(b"noise")
    build_world.write_manifest(tmp_path)
    first = (tmp_path / "manifest.json").read_bytes()
    build_world.write_manifest(tmp_path)
    assert (tmp_path / "manifest.json").read_bytes() == first
    assert list(json.loads(first)["files"]) == ["a.json", "b.bin"]


# Each script on its own, with made-up sources in place of the real ones.

BUILT = ["airports.json", "coastlines.json", "landmask.bin"]
SQUARE = [[0, 0], [1, 0], [1, 1], [0, 1], [0, 0]]


def made_up_world(folder):
    """A World folder whose manifest is out of date for every file."""
    folder.mkdir()
    for name in BUILT:
        (folder / name).write_text("old")
    stale = {name: {"version": 1, "sha256": "stale"} for name in BUILT}
    (folder / "manifest.json").write_text(json.dumps({"files": stale}))
    return folder


def run_coastline_build(tmp_path, monkeypatch, world):
    cache = tmp_path / "cache"
    cache.mkdir()
    ring = {"type": "Feature", "geometry": {"type": "LineString", "coordinates": SQUARE}}
    first, *others = build_coastlines.SOURCES
    (cache / first).write_text(json.dumps({"features": [ring]}))
    for name in others:
        (cache / name).write_text(json.dumps({"features": []}))
    monkeypatch.setattr(build_coastlines, "CACHE", cache)
    monkeypatch.setattr(build_coastlines, "OUTPUT", world / "coastlines.json")
    build_coastlines.main()


def test_rebuilding_coastlines_alone_leaves_a_valid_manifest(tmp_path, monkeypatch):
    world = made_up_world(tmp_path / "World")
    # The others are as their own scripts left them.
    files = {name: {"version": 1, "sha256": sha256(world / name)} for name in BUILT}
    (world / "manifest.json").write_text(json.dumps({"files": files}))
    run_coastline_build(tmp_path, monkeypatch, world)
    assert (world / "coastlines.json").read_text() != "old"
    built = json.loads((world / "manifest.json").read_text())["files"]
    assert built == {name: {"version": 1, "sha256": sha256(world / name)} for name in BUILT}


def run_world_build(tmp_path, monkeypatch, world):
    cache = tmp_path / "cache-world"
    cache.mkdir()
    (cache / build_world.SOURCE).write_text(
        "ident,type,latitude_deg,longitude_deg,elevation_ft\nAAAA,small_airport,1,2,3\n")
    curated = tmp_path / "curated.csv"
    curated.write_text("id,city,name,tags,ourairports,allow_type,note\nAAAA,Town,Field,H,,,\n")
    monkeypatch.setattr(build_world, "CACHE", cache)
    monkeypatch.setattr(build_world, "CURATED", curated)
    monkeypatch.setattr(build_world, "OUTPUT", world / "airports.json")
    build_world.main()


def run_landmask_build(tmp_path, monkeypatch, world):
    cache = tmp_path / "cache-land"
    cache.mkdir()
    for name in build_landmask.SOURCES:
        (cache / name).write_text(json.dumps(
            {"features": [{"geometry": {"type": "Polygon", "coordinates": [SQUARE]}}]}))
    monkeypatch.setattr(build_landmask, "CACHE", cache)
    monkeypatch.setattr(build_landmask, "OUTPUT", world / "landmask.bin")
    build_landmask.main()


def test_the_manifest_lists_the_three_data_files_and_never_itself(tmp_path, monkeypatch):
    world = tmp_path / "World"
    world.mkdir()
    (world / ".DS_Store").write_bytes(b"noise")
    runs = [run_world_build, run_landmask_build, run_coastline_build]
    for number, run in enumerate(runs):
        (tmp_path / f"first-{number}").mkdir()
        run(tmp_path / f"first-{number}", monkeypatch, world)
    first = (world / "manifest.json").read_bytes()
    assert list(json.loads(first)["files"]) == ["airports.json", "coastlines.json", "landmask.bin"]
    # A second run of all three writes the same manifest.
    for number, run in enumerate(runs):
        (tmp_path / f"second-{number}").mkdir()
        run(tmp_path / f"second-{number}", monkeypatch, world)
    assert (world / "manifest.json").read_bytes() == first


@pytest.mark.parametrize("run, own", [
    (run_world_build, "airports.json"),
    (run_landmask_build, "landmask.bin"),
    (run_coastline_build, "coastlines.json"),
], ids=["world", "landmask", "coastlines"])
def test_each_script_updates_only_its_own_manifest_entry(tmp_path, monkeypatch, run, own):
    world = made_up_world(tmp_path / "World")
    run(tmp_path, monkeypatch, world)
    stale = {"version": 1, "sha256": "stale"}
    expected = {name: stale for name in BUILT} | {own: {"version": 1, "sha256": sha256(world / own)}}
    assert json.loads((world / "manifest.json").read_text())["files"] == expected
