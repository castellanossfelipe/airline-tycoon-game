#!/usr/bin/env python3
"""Write data/wind_ncep_600hpa.csv from NOAA. Standard library only.

Run once, by hand; it is not part of any build and CI never runs it. build_wind.py reads the CSV.

PSL's OPeNDAP server answers a `.ascii` request in plain text: for each wind, the 12 long-term mean
months of 1991-2020 at 600 hPa on the 2.5 degree grid. The months are averaged here, each weighted
by its length.
"""
import datetime
import math
from pathlib import Path

import build_world

ROOT = Path(__file__).resolve().parents[1]
CACHE = ROOT / "tools/cache"
OUTPUT = ROOT / "data/wind_ncep_600hpa.csv"
BASE_URL = "https://psl.noaa.gov/thredds/dodsC/Datasets/ncep.reanalysis.derived/pressure/"
# 600 hPa is the fifth of the file's 17 levels, which start at 1000.
LEVEL = 4
MONTH_DAYS = (31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31)
# The grid: 90 N to 90 S, and 0 to 357.5 E.
LATS = [90 - 2.5 * i for i in range(73)]
LONS = [2.5 * j for j in range(144)]

CITATION = ("Kalnay et al.,The NCEP/NCAR 40-year reanalysis project, "
            "Bull. Amer. Meteor. Soc., 77, 437-470, 1996")
ACKNOWLEDGEMENT = ("NCEP-NCAR Reanalysis 1 data provided by the NOAA PSL, Boulder, Colorado, USA, "
                   "from their website at https://psl.noaa.gov")


def url(wind):
    return (f"{BASE_URL}{wind}.mon.ltm.1991-2020.nc.ascii?"
            f"{wind}.{wind}[0:11][{LEVEL}:{LEVEL}][0:72][0:143]")


def read_ascii(text, months, lats, lons):
    """[month][lat][lon] from a text response, whose rows read "[month][0][lat], v, v, ..."."""
    grid = [[None] * lats for _ in range(months)]
    for line in text.split("---------", 1)[1].splitlines():
        if line.startswith("["):
            index, *values = line.split(", ")
            month, _, lat = (int(part) for part in index[1:-1].split("]["))
            row = [float(value) for value in values]
            # A missing value is a huge negative number; no wind is near it.
            if len(row) != lons or not all(math.isfinite(v) and abs(v) < 500 for v in row):
                raise ValueError(f"row {index} is short or has a missing value")
            grid[month][lat] = row
    if any(row is None for month in grid for row in month):
        raise ValueError("the response is missing rows")
    return grid


def annual_mean(months):
    """[lat][lon] from [month][lat][lon], January first."""
    days = sum(MONTH_DAYS)
    return [[sum(weight * months[m][i][j] for m, weight in enumerate(MONTH_DAYS)) / days
             for j in range(len(months[0][i]))]
            for i in range(len(months[0]))]


def cached(wind):
    return CACHE / f"ncep_{wind}_600hpa_ltm_1991-2020.ascii"


def fetch(wind):
    path = cached(wind)
    build_world.fetch(url(wind), path)
    return annual_mean(read_ascii(path.read_text(encoding="ascii"), 12, len(LATS), len(LONS)))


def main():
    u, v = fetch("uwnd"), fetch("vwnd")
    # The day the download was made, also when this run reads it from the cache.
    retrieved = datetime.date.fromtimestamp(cached("uwnd").stat().st_mtime)
    header = [
        "dataset: NCEP-NCAR Reanalysis 1, monthly long-term means on pressure levels, 600 hPa",
        f"u url: {url('uwnd')}",
        f"v url: {url('vwnd')}",
        f"retrieved: {retrieved.isoformat()}",
        "period: 1991-2020, the 12 months averaged, weighted by length (February 28 days)",
        "units: m/s; u blows east, v blows north",
        f"citation: {CITATION}",
        f"acknowledgement: {ACKNOWLEDGEMENT}",
    ]
    lines = [f"# {line}" for line in header] + ["lat,lon,u_ms,v_ms"]
    lines += [f"{lat},{lon},{u[i][j]:.6f},{v[i][j]:.6f}"
              for i, lat in enumerate(LATS) for j, lon in enumerate(LONS)]
    OUTPUT.write_text("\n".join(lines) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
