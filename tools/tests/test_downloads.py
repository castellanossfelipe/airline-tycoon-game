import urllib.request

import pytest

import build_coastlines


class CutOff:
    """A download that gives some bytes and then loses the connection."""

    def __init__(self):
        self.parts = [b"half a fi"]

    def info(self):
        return {}

    def read(self, size=-1):
        if self.parts:
            return self.parts.pop()
        raise OSError("connection lost")

    def close(self):
        pass


def test_an_interrupted_coastline_download_leaves_nothing_in_the_cache(tmp_path, monkeypatch):
    cache = tmp_path / "cache"
    monkeypatch.setattr(urllib.request, "urlopen", lambda *args, **kwargs: CutOff())
    monkeypatch.setattr(build_coastlines, "CACHE", cache)
    # Should the download be taken for whole, the build must not reach the real output.
    monkeypatch.setattr(build_coastlines, "OUTPUT", tmp_path / "coastlines.json")
    with pytest.raises(OSError):
        build_coastlines.main()
    assert list(cache.iterdir()) == []
