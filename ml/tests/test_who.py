"""Validate the WHO z-score implementation.

* 5-19 y: against WHO's own expected output (anthroplus survey_who2007_z.csv,
  932 children, z-scores computed by the official WHO software).
* 0-5 y: against the WHO SD curves (a measurement placed exactly at k SD must
  return z = k) and against the documented edge-case rules of the anthro package.
"""

import math
from pathlib import Path

import pandas as pd
import pytest

from nashonuma_ml import who

RAW = Path(__file__).resolve().parents[1] / "who_reference" / "raw"


def _close(a, b, tol=0.011):
    if a is None or (isinstance(a, float) and math.isnan(a)):
        return b is None or (isinstance(b, float) and math.isnan(b))
    if b is None or (isinstance(b, float) and math.isnan(b)):
        return False
    return abs(a - b) <= tol


def test_who2007_matches_official_survey_output():
    df = pd.read_csv(RAW / "survey_who2007_z.csv")
    mism = []
    for r in df.itertuples(index=False):
        if pd.isna(r.sex) or pd.isna(r.agemons):
            continue
        res = who.who_5_19(
            int(r.sex),
            float(r.agemons),
            weight_kg=None if pd.isna(r.weight) else float(r.weight),
            height_cm=None if pd.isna(r.height) else float(r.height),
            oedema=str(r.oedema).lower() == "y",
        )
        for mine, theirs, name in ((res.hfa, r.zhfa, "hfa"), (res.wfa, r.zwfa, "wfa"), (res.bfa, r.zbfa, "bfa")):
            theirs = None if pd.isna(theirs) else float(theirs)
            if not _close(mine, theirs):
                mism.append((r.id, name, mine, theirs))
    assert not mism, f"{len(mism)} mismatches, e.g. {mism[:10]}"


@pytest.mark.parametrize("table,indicator", [("weianthro", "wfa"), ("lenanthro", "hfa"), ("bmianthro", "bfa")])
@pytest.mark.parametrize("sex", [1, 2])
@pytest.mark.parametrize("k", [-3, -2, 0, 2, 3])
def test_0_5_sd_curves(table, indicator, sex, k):
    lms_tab = who._table(table)
    for age_d in range(0, 1826, 97):
        l, m, s = lms_tab[(sex, age_d)]
        y = m * (1 + l * s * k) ** (1 / l)
        if indicator == "wfa":
            res = who.who_0_5(sex, age_d, weight_kg=y)
            assert _close(res.wfa, k), (age_d, res.wfa)
        elif indicator == "hfa":
            # pass as already-correct measurement type for age
            res = who.who_0_5(sex, age_d, lenhei_cm=y, measured="l" if age_d < 731 else "h")
            assert _close(res.hfa, k), (age_d, res.hfa)


def test_0_5_lenhei_adjustment():
    # standing height under 2 years gets +0.7 cm; recumbent length from 2 years gets -0.7
    assert who.who_0_5(1, 400, lenhei_cm=75, measured="h").length_height_cm == pytest.approx(75.7)
    assert who.who_0_5(1, 800, lenhei_cm=85, measured="l").length_height_cm == pytest.approx(84.3)
    # standing height before 9 months is considered implausible -> no adjustment
    assert who.who_0_5(1, 200, lenhei_cm=65, measured="h").length_height_cm == pytest.approx(65)


def test_0_5_weight_for_length_interpolation():
    # 70.05 cm sits halfway between the 70.0 and 70.1 rows
    t = who._table("wflanthro")
    lo, hi = t[(2, 70.0)], t[(2, 70.1)]
    l, m, s = [(a + b) / 2 for a, b in zip(lo, hi)]
    w = 8.0
    expected = who.r2(who.zscore_lms_adjusted(w, l, m, s))
    res = who.who_0_5(2, 300, weight_kg=w, lenhei_cm=70.05, measured="l")
    assert res.wfh == expected


def test_age_boundaries():
    assert who.assess(1, 60 * who.DAYS_PER_MONTH - 1, weight_kg=18, lenhei_cm=108, measured="h").reference.startswith("WHO 2006")
    r = who.assess(1, 60 * who.DAYS_PER_MONTH, weight_kg=18, lenhei_cm=108)
    assert r.reference.startswith("WHO 2007")
    # weight-for-age is not defined by WHO after 10 years
    assert who.who_5_19(1, 125, weight_kg=30, height_cm=140).wfa is None
    # 19 years and above is outside the WHO 2007 reference
    assert who.who_5_19(1, 229, weight_kg=60, height_cm=170).reference == "out of range"


def test_muac_only_3_to_59_months():
    assert who.who_0_5(1, 60, muac_cm=12).muac is None
    assert who.who_0_5(1, 365, muac_cm=14.5).muac is not None
    assert who.who_5_19(1, 100, weight_kg=25, height_cm=125).muac is None


def test_bmi_status_labels():
    assert who.bmi_status_3class(-2.5, 30) == "thin"
    assert who.bmi_status_3class(1.5, 30) == "normal"  # under 5: overweight needs > +2
    assert who.bmi_status_3class(1.5, 100) == "overweight"  # 5-19: > +1
    assert who.bmi_status_3class(None, 100) is None
