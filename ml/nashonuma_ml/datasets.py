"""Load the three project datasets into one common schema.

Common schema (one row per child/record):

    source        str    "pak" | "khatri" | "nhanes"
    record_id     str    identifier inside the source
    sex           int    1 = male, 2 = female
    age_months    float  age at measurement
    age_exact     bool   False when the source only gives whole years/months
    height_cm     float  standing height (or recumbent length, see `measured`)
    measured      str    "h" standing | "l" recumbent | None unknown
    weight_kg     float
    muac_cm       float  mid-upper arm circumference
    city          str    (pak only)

Raw files are expected in ``ml/data/raw`` (not committed to git):

    pak_anthropometric_2_19.xlsx  Dataset 1, Mendeley sxgymx5xjm (download manually)
    khatri_children_6_17.xlsx     Dataset 2, Mendeley 9m8fwyxdv9 (download manually)
    BMX_J.xpt, DEMO_J.xpt         Dataset 3, CDC NHANES 2017-2018

The Mendeley files' column names are matched with the patterns in
``COLUMN_PATTERNS``. If a match fails, run ``python -m nashonuma_ml.inspect_data``,
look at the printed column names and add them to ``MANUAL_COLUMNS`` below.
"""

from __future__ import annotations

import re
from pathlib import Path

import numpy as np
import pandas as pd

ROOT = Path(__file__).resolve().parent.parent
RAW = ROOT / "data" / "raw"
PROCESSED = ROOT / "data" / "processed"

FILES = {
    "pak": RAW / "pak_anthropometric_2_19.xlsx",
    "khatri": RAW / "khatri_children_6_17.xlsx",
    "nhanes_bmx": RAW / "BMX_J.xpt",
    "nhanes_demo": RAW / "DEMO_J.xpt",
}

SCHEMA = ["source", "record_id", "sex", "age_months", "age_exact", "height_cm",
          "measured", "weight_kg", "muac_cm", "city"]

# Regexes tried (case-insensitive, after removing spaces/punctuation) against column names.
COLUMN_PATTERNS = {
    "age_years": [r"^age(yrs?|years?)?$", r"^ageinyears?$", r"^age$"],
    "age_months": [r"^age(inmonths?|months?|mo|mths?)$"],
    "sex": [r"^(sex|gender)$", r"^sex(mf|1m2f)?$", r"^gender(mf)?$"],
    "height_cm": [r"^(height|ht|stature|standingheight)(cm)?$"],
    "weight_kg": [r"^(weight|wt|bodyweight)(kg)?$"],
    "muac_cm": [r"^(muac|midupperarmcircumference|armcircumference|uppperarmcircumference|upperarmcircumference)(cm)?$",
                r"muac"],
    "city": [r"^(city|district|location|area)$"],
}

# Fill in after inspection if automatic matching fails, e.g.
# MANUAL_COLUMNS = {"pak": {"age_years": "Age (Years)", "sex": "Gender", ...}}
MANUAL_COLUMNS: dict[str, dict[str, str]] = {"pak": {}, "khatri": {}}


def _norm(name: str) -> str:
    return re.sub(r"[^a-z0-9]", "", str(name).lower())


def match_columns(columns, source: str) -> dict[str, str]:
    found = dict(MANUAL_COLUMNS.get(source, {}))
    normed = {c: _norm(c) for c in columns}
    for field, patterns in COLUMN_PATTERNS.items():
        if field in found:
            continue
        for pat in patterns:
            hits = [c for c, n in normed.items() if re.search(pat, n)]
            if hits:
                found[field] = hits[0]
                break
    return found


def parse_sex(series: pd.Series) -> pd.Series:
    s = series.astype(str).str.strip().str.lower()
    out = pd.Series(np.nan, index=series.index)
    out[s.isin(["m", "male", "boy", "1", "1.0", "b"])] = 1
    out[s.isin(["f", "female", "girl", "2", "2.0", "g"])] = 2
    return out


def read_excel_any(path: Path) -> pd.DataFrame:
    """Read the sheet with the most rows from a workbook."""
    sheets = pd.read_excel(path, sheet_name=None)
    return max(sheets.values(), key=len)


# --------------------------------------------------------------------------
def load_mendeley(source: str) -> pd.DataFrame:
    path = FILES[source]
    if not path.exists():
        raise FileNotFoundError(
            f"{path.name} not found in {RAW}. Download it from Mendeley in a browser "
            f"(see ml/README.md) and save it under that name."
        )
    raw = read_excel_any(path)
    cols = match_columns(raw.columns, source)
    missing = [f for f in ("sex", "height_cm", "weight_kg") if f not in cols]
    if missing or ("age_years" not in cols and "age_months" not in cols):
        raise ValueError(
            f"{source}: could not identify columns {missing or ['age']}. Columns are: "
            f"{list(raw.columns)}. Add them to MANUAL_COLUMNS in datasets.py."
        )

    df = pd.DataFrame(index=raw.index)
    df["source"] = source
    df["record_id"] = [f"{source}-{i + 1}" for i in range(len(raw))]
    df["sex"] = parse_sex(raw[cols["sex"]])
    if "age_months" in cols:
        age_m = pd.to_numeric(raw[cols["age_months"]], errors="coerce")
        df["age_exact"] = (age_m % 1 != 0)
        df["age_months"] = np.where(df["age_exact"], age_m, age_m + 0.5)
    else:
        age_y = pd.to_numeric(raw[cols["age_years"]], errors="coerce")
        whole = (age_y % 1 == 0)
        # Whole years: place the child mid-way through that year of age.
        df["age_exact"] = ~whole
        df["age_months"] = np.where(whole, age_y * 12 + 6, age_y * 12)
    df["height_cm"] = pd.to_numeric(raw[cols["height_cm"]], errors="coerce")
    df["measured"] = "h"
    df["weight_kg"] = pd.to_numeric(raw[cols["weight_kg"]], errors="coerce")
    df["muac_cm"] = pd.to_numeric(raw[cols["muac_cm"]], errors="coerce") if "muac_cm" in cols else np.nan
    df["city"] = raw[cols["city"]].astype(str) if "city" in cols else None
    _check_units(df, source)
    return df[SCHEMA]


def _check_units(df: pd.DataFrame, source: str) -> None:
    """Convert obvious unit mismatches (m->cm, mm->cm, inches->cm) and warn."""
    h = df["height_cm"].median()
    if h is not None and h < 3:  # metres
        df["height_cm"] *= 100
        print(f"[{source}] height looks like metres -> converted to cm")
    elif h is not None and 40 < h < 75 and df["age_months"].median() > 96:  # inches
        df["height_cm"] *= 2.54
        print(f"[{source}] height looks like inches -> converted to cm")
    m = df["muac_cm"].median()
    if m == m and m > 60:  # mm
        df["muac_cm"] /= 10
        print(f"[{source}] MUAC looks like mm -> converted to cm")


def load_nhanes() -> pd.DataFrame:
    bmx = pd.read_sas(FILES["nhanes_bmx"], format="xport")
    demo = pd.read_sas(FILES["nhanes_demo"], format="xport")
    d = bmx.merge(demo[["SEQN", "RIAGENDR", "RIDEXAGM", "RIDAGEYR"]], on="SEQN", how="inner")
    d = d[d["RIDEXAGM"].notna()]  # exam age in months, recorded for 0-19 y only

    df = pd.DataFrame(index=d.index)
    df["source"] = "nhanes"
    df["record_id"] = d["SEQN"].astype(int).astype(str)
    df["sex"] = d["RIAGENDR"]
    # RIDEXAGM is completed months: use the middle of that month.
    df["age_months"] = d["RIDEXAGM"] + 0.5
    df["age_exact"] = False
    standing = d["BMXHT"].notna()
    df["height_cm"] = np.where(standing, d["BMXHT"], d["BMXRECUM"])
    df["measured"] = np.where(standing, "h", np.where(d["BMXRECUM"].notna(), "l", None))
    df["weight_kg"] = d["BMXWT"]
    df["muac_cm"] = d["BMXARMC"]
    df["city"] = None
    return df[SCHEMA].reset_index(drop=True)


def available_sources() -> list[str]:
    out = []
    if FILES["pak"].exists():
        out.append("pak")
    if FILES["khatri"].exists():
        out.append("khatri")
    if FILES["nhanes_bmx"].exists() and FILES["nhanes_demo"].exists():
        out.append("nhanes")
    return out


def load(source: str) -> pd.DataFrame:
    return load_nhanes() if source == "nhanes" else load_mendeley(source)
