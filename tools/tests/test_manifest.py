import hashlib
import json
from pathlib import Path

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
