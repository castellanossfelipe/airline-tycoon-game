import hashlib
import json
from pathlib import Path

import build_coastlines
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
