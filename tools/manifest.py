"""manifest.json, beside the built data files: the format version and SHA-256 of each. Each build
script updates the entry of its own file and leaves the others alone."""
import hashlib
import json

# The version of a built file's format.
VERSION = 1


def update(built):
    path = built.parent / "manifest.json"
    files = json.loads(path.read_text())["files"] if path.exists() else {}
    files[built.name] = {"version": VERSION, "sha256": hashlib.sha256(built.read_bytes()).hexdigest()}
    path.write_text(json.dumps({"files": dict(sorted(files.items()))}, indent=2) + "\n")
