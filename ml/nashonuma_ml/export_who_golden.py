"""Export test cases from the Python WHO implementation for the Dart port.

Writes ``nashonuma_ai/test/fixtures/who_golden.json``: inputs plus the results
of ``nashonuma_ml.who.assess``. The Dart tests require the app's calculator to
reproduce every value, so the two implementations cannot drift apart.

Run from the ``ml`` folder:  python -m nashonuma_ml.export_who_golden
"""

from __future__ import annotations

import json
import math
import random
from pathlib import Path

from nashonuma_ml import who

OUT = Path(__file__).resolve().parents[2] / "nashonuma_ai" / "test" / "fixtures" / "who_golden.json"


def _num(x):
    if x is None or (isinstance(x, float) and math.isnan(x)):
        return None
    return x


def _case(sex, age_days, weight=None, lenhei=None, measured=None, muac=None, oedema=False):
    res = who.assess(sex, age_days, weight, lenhei, measured, muac, oedema)
    return {
        "input": {
            "sex": sex, "age_days": age_days, "weight_kg": weight, "lenhei_cm": lenhei,
            "measured": measured, "muac_cm": muac, "oedema": oedema,
        },
        "expected": {
            "reference": res.reference,
            "age_months": res.age_months,
            "length_height_cm": _num(res.length_height_cm),
            "bmi": _num(res.bmi),
            "hfa": _num(res.hfa), "wfa": _num(res.wfa), "wfh": _num(res.wfh),
            "bfa": _num(res.bfa), "muac": _num(res.muac),
            "flags": res.flags,
        },
    }


def main() -> None:
    rng = random.Random(20261211)
    cases = []
    # Ages (days) around every rule boundary: 3 months (MUAC), 9 months (standing
    # height), 2 years (length/height switch), 5 years (reference switch), 19 years.
    boundary_days = [0, 1, 28, 90, 91, 92, 180, 269, 270, 271, 364, 365, 548, 729, 730, 731, 732,
                     1000, 1500, 1825, 1826, 1827, 1856, 1857]
    boundary_months = [60.0, 60.5, 61, 84.3, 100.25, 119.9, 120, 121, 121.5, 150, 180.7, 200, 227.9, 228, 228.9, 229, 240]
    ages = boundary_days + [round(m * who.DAYS_PER_MONTH, 3) for m in boundary_months]
    ages += [rng.randint(0, 6900) for _ in range(30)]

    for age in ages:
        years = age / 365.25
        for sex in (1, 2):
            # Plausible body size for the age, then random departures from the median.
            height = 50 + 75 * (1 - math.exp(-years / 4)) + 25 * min(years / 18, 1) + rng.uniform(-6, 6)
            weight = (3.3 + 2.2 * years if years < 8 else 17 + 3.6 * (years - 8)) * rng.uniform(0.6, 1.5)
            weight = round(max(weight, 2.0), 2)
            height = round(height, 1)
            muac = round(rng.uniform(9.0, 19.0), 1)
            for measured in ("l", "h", None):
                cases.append(_case(sex, age, weight, height, measured, muac, False))
            cases.append(_case(sex, age, weight, None, None, None, False))     # weight only
            cases.append(_case(sex, age, None, height, "h", None, False))      # height only
            cases.append(_case(sex, age, None, None, None, muac, False))       # MUAC only
            cases.append(_case(sex, age, weight, height, "l", muac, True))     # oedema
            # Fractional heights exercise the 0.1 cm interpolation of weight-for-length.
            cases.append(_case(sex, age, weight, round(height + rng.uniform(0, 0.1), 2), "l", None, False))

    # Extreme values for the +/-3 SD extension and the plausibility flags.
    for sex in (1, 2):
        for age in (200, 700, 1500, 3000, 5000):
            for w_factor in (0.35, 0.55, 2.2, 3.0):
                cases.append(_case(sex, age, round(12 * w_factor + age / 400, 2), round(60 + age / 40, 1), "h", None, False))

    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps(cases, separators=(",", ":")), encoding="utf-8")
    print(f"wrote {len(cases)} cases to {OUT} ({OUT.stat().st_size / 1024:.0f} KB)")


if __name__ == "__main__":
    main()
