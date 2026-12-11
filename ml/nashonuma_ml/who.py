"""WHO growth z-score calculations.

Re-implements, record by record, the algorithms of the WHO's official R packages:

* ``anthro``      (WHO Child Growth Standards, 0-5 years)
  https://github.com/WorldHealthOrganization/anthro
* ``anthroplus``  (WHO 2007 Growth Reference, 5-19 years)
  https://github.com/WorldHealthOrganization/anthroplus

The LMS tables in ``ml/who_reference/raw`` are copied unchanged from those
repositories. The same logic is ported to Dart in
``nashonuma_ai/lib/core/who/``; both versions are checked against WHO's own
expected outputs (see ``tests/test_who.py`` and the Dart tests).

Sex coding everywhere: 1 = male, 2 = female.
"""

from __future__ import annotations

import math
from dataclasses import dataclass, field
from functools import lru_cache
from pathlib import Path

import pandas as pd

DAYS_PER_MONTH = 30.4375  # ANTHRO_DAYS_OF_MONTH in the WHO anthro package
TABLE_DIR = Path(__file__).resolve().parent.parent / "who_reference" / "raw"


# --------------------------------------------------------------------------
# Table loading
# --------------------------------------------------------------------------
@lru_cache(maxsize=None)
def _table(name: str) -> dict:
    """Load an LMS table into a dict keyed by (sex, x) -> (l, m, s)."""
    df = pd.read_csv(TABLE_DIR / f"{name}.txt", sep="\t")
    xcol = df.columns[1]  # age / length / height
    out = {}
    for row in df.itertuples(index=False):
        sex = int(row[0])
        x = getattr(row, xcol)
        key = round(float(x), 1) if xcol in ("length", "height") else int(x)
        out[(sex, key)] = (float(row.l), float(row.m), float(row.s))
    return out


# --------------------------------------------------------------------------
# Core LMS formulas (WHO, Chapter 7 of the Child Growth Standards report)
# --------------------------------------------------------------------------
def zscore_lms(y: float, l: float, m: float, s: float) -> float:
    """Plain LMS z-score. Used for length/height-for-age."""
    return ((y / m) ** l - 1) / (s * l)


def zscore_lms_adjusted(y: float, l: float, m: float, s: float) -> float:
    """LMS z-score with WHO's restricted extension beyond +/-3 SD.

    Used for weight-based indicators (weight-for-age, weight-for-length/height,
    BMI-for-age) and for MUAC-for-age.
    """
    z = zscore_lms(y, l, m, s)

    def sd(k: float) -> float:
        return m * (1 + l * s * k) ** (1 / l)

    if z > 3:
        sd3 = sd(3)
        return 3 + (y - sd3) / (sd3 - sd(2))
    if z < -3:
        sd3n = sd(-3)
        return -3 + (y - sd3n) / (sd(-2) - sd3n)
    return z


def round_up(x: float) -> int:
    """WHO's round_up(): halves always round up (R's round() would not)."""
    f = math.floor(x)
    return int(f + 1) if x - f >= 0.5 else int(f)


def r2(z: float | None) -> float | None:
    """Round to 2 dp, as WHO does, half away from zero."""
    if z is None or math.isnan(z):
        return None
    return math.copysign(math.floor(abs(z) * 100 + 0.5) / 100, z)


# --------------------------------------------------------------------------
# Result type
# --------------------------------------------------------------------------
@dataclass
class ZScores:
    reference: str  # "WHO 2006 (0-5y)" | "WHO 2007 (5-19y)" | "out of range"
    age_months: float
    length_height_cm: float | None = None  # after L/H adjustment (0-5y only)
    bmi: float | None = None
    hfa: float | None = None  # length/height-for-age
    wfa: float | None = None  # weight-for-age
    wfh: float | None = None  # weight-for-length/height (0-5y only)
    bfa: float | None = None  # BMI-for-age
    muac: float | None = None  # MUAC-for-age (3-59 months only)
    flags: dict[str, bool] = field(default_factory=dict)  # biologically implausible


# --------------------------------------------------------------------------
# 0-5 years: WHO Child Growth Standards (anthro)
# --------------------------------------------------------------------------
def _lookup_age(table: str, sex: int, age_days: int):
    return _table(table).get((sex, age_days))


def _wfh_lms(sex: int, lenhei: float, use_length_table: bool):
    """Weight-for-length/height LMS with WHO's linear interpolation at 0.1 cm."""
    table = _table("wflanthro" if use_length_table else "wfhanthro")
    low = math.trunc(lenhei * 10) / 10
    upp = math.trunc(lenhei * 10 + 1) / 10
    diff = (lenhei - low) / 0.1
    lo = table.get((sex, round(low, 1)))
    if lo is None:
        return None
    if diff > 0:
        hi = table.get((sex, round(upp, 1)))
        if hi is None:
            return None
        return tuple(a + diff * (b - a) for a, b in zip(lo, hi))
    return lo


def who_0_5(
    sex: int,
    age_days: float,
    weight_kg: float | None = None,
    lenhei_cm: float | None = None,
    measured: str | None = None,  # "l" = recumbent length, "h" = standing height
    muac_cm: float | None = None,
    oedema: bool = False,
) -> ZScores:
    age_months = age_days / DAYS_PER_MONTH
    age_d = round_up(age_days)
    res = ZScores("WHO 2006 (0-5y)", age_months)
    if age_months >= 60:
        res.reference = "out of range"
        return res

    if measured is not None and measured.lower() == "h" and age_months < 9:
        measured = None  # WHO treats standing height < 9 months as implausible
    lh = lenhei_cm
    if lh is not None and measured:
        if age_d < 731 and measured.lower() == "h":
            lh = lh + 0.7
        elif age_d >= 731 and measured.lower() == "l":
            lh = lh - 0.7
    res.length_height_cm = lh

    if lh is not None and lh > 0:
        lms = _lookup_age("lenanthro", sex, age_d)
        if lms:
            res.hfa = r2(zscore_lms(lh, *lms))

    if weight_kg is not None and weight_kg > 0 and not oedema:
        lms = _lookup_age("weianthro", sex, age_d)
        if lms:
            res.wfa = r2(zscore_lms_adjusted(weight_kg, *lms))

    if lh is not None and lh > 0 and weight_kg is not None and weight_kg > 0:
        res.bmi = weight_kg / (lh / 100) ** 2
        if not oedema:
            lms = _lookup_age("bmianthro", sex, age_d)
            if lms:
                res.bfa = r2(zscore_lms_adjusted(res.bmi, *lms))
            use_len = age_d < 731
            in_range = (45 <= lh <= 110) if use_len else (65 <= lh <= 120)
            if in_range:
                lms = _wfh_lms(sex, lh, use_len)
                if lms:
                    res.wfh = r2(zscore_lms_adjusted(weight_kg, *lms))

    if muac_cm is not None and muac_cm > 0 and 91 <= age_d <= 1856:
        lms = _lookup_age("acanthro", sex, age_d)
        if lms:
            res.muac = r2(zscore_lms_adjusted(muac_cm, *lms))

    res.flags = {
        "hfa": res.hfa is not None and abs(res.hfa) > 6,
        "wfa": res.wfa is not None and (res.wfa < -6 or res.wfa > 5),
        "wfh": res.wfh is not None and abs(res.wfh) > 5,
        "bfa": res.bfa is not None and abs(res.bfa) > 5,
        "muac": res.muac is not None and abs(res.muac) > 5,
    }
    return res


# --------------------------------------------------------------------------
# 5-19 years: WHO 2007 Growth Reference (anthroplus)
# --------------------------------------------------------------------------
def _lms_by_month(table: str, sex: int, age_months: float):
    """LMS at a fractional age in months, linearly interpolated (anthroplus)."""
    t = _table(table)
    low = math.trunc(age_months)
    diff = age_months - low
    lo = t.get((sex, low))
    if lo is None:
        return None
    if diff > 0:
        hi = t.get((sex, math.trunc(age_months + 1)))
        if hi is None:
            return None
        return tuple(a + diff * (b - a) for a, b in zip(lo, hi))
    return lo


def who_5_19(
    sex: int,
    age_months: float,
    weight_kg: float | None = None,
    height_cm: float | None = None,
    oedema: bool = False,
) -> ZScores:
    res = ZScores("WHO 2007 (5-19y)", age_months, length_height_cm=height_cm)
    if not (60 <= age_months < 229):
        res.reference = "out of range"
        return res

    if height_cm is not None and height_cm > 0:
        lms = _lms_by_month("hfawho2007", sex, age_months)
        if lms:
            res.hfa = r2(zscore_lms(height_cm, *lms))

    if weight_kg is not None and weight_kg > 0 and not oedema and age_months < 121:
        lms = _lms_by_month("wfawho2007", sex, age_months)
        if lms:
            res.wfa = r2(zscore_lms_adjusted(weight_kg, *lms))

    if height_cm and weight_kg and height_cm > 0 and weight_kg > 0:
        res.bmi = weight_kg / (height_cm / 100) ** 2
        if not oedema:
            lms = _lms_by_month("bfawho2007", sex, age_months)
            if lms:
                res.bfa = r2(zscore_lms_adjusted(res.bmi, *lms))

    res.flags = {
        "hfa": res.hfa is not None and abs(res.hfa) > 6,
        "wfa": res.wfa is not None and (res.wfa < -6 or res.wfa > 5),
        "bfa": res.bfa is not None and abs(res.bfa) > 5,
    }
    return res


# --------------------------------------------------------------------------
# Convenience: choose the right reference by age
# --------------------------------------------------------------------------
def assess(
    sex: int,
    age_days: float,
    weight_kg: float | None = None,
    lenhei_cm: float | None = None,
    measured: str | None = None,
    muac_cm: float | None = None,
    oedema: bool = False,
) -> ZScores:
    """Pick the WHO 2006 standards below 60 months, WHO 2007 reference above."""
    age_months = age_days / DAYS_PER_MONTH
    if age_months < 60:
        return who_0_5(sex, age_days, weight_kg, lenhei_cm, measured, muac_cm, oedema)
    return who_5_19(sex, age_months, weight_kg, lenhei_cm, oedema)


# --------------------------------------------------------------------------
# WHO cut-off categories
# --------------------------------------------------------------------------
def bmi_status_3class(bfa: float | None, age_months: float) -> str | None:
    """3-class BMI-for-age screening label used as the ML target.

    thin       : BMI-for-age z < -2       (wasting / thinness)
    overweight : z > +2 under 60 months   (WHO 2006 "overweight")
                 z > +1 from 60 months    (WHO 2007 "overweight")
    normal     : otherwise
    """
    if bfa is None or math.isnan(bfa):
        return None
    if bfa < -2:
        return "thin"
    if (age_months < 60 and bfa > 2) or (age_months >= 60 and bfa > 1):
        return "overweight"
    return "normal"
