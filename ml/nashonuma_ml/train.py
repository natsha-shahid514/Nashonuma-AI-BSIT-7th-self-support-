"""Train, compare, evaluate and export the screening models.

    python -m nashonuma_ml.train

Two model variants are trained, each predicting the 3-class WHO BMI-for-age
screening label (thin / normal / overweight):

* ``full``  features: age, sex, height, weight
            The label is a deterministic function of these inputs, so this model
            can only *approximate* the WHO calculation. It is reported honestly as
            such; in the app WHO z-scores remain the reference result.
* ``muac``  features: age, sex, height, MUAC (no weight)
            Screening when no weighing scale is available. Weight (and hence BMI)
            is not an input, so this is a genuine prediction task.

Primary development data = Dataset 1 (Pakistan) when present, otherwise NHANES.
Every other available dataset is used only for external evaluation; sources are
never merged for training.
"""

from __future__ import annotations

import json
from datetime import date
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
from sklearn.base import clone
from sklearn.ensemble import GradientBoostingClassifier, RandomForestClassifier
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import (accuracy_score, classification_report, confusion_matrix,
                             f1_score, roc_auc_score)
from sklearn.model_selection import train_test_split
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import StandardScaler
from sklearn.tree import DecisionTreeClassifier
from sklearn.utils.class_weight import compute_sample_weight

from . import datasets
from .prepare import ML_AGE_MAX, ML_AGE_MIN

CLASSES = ["thin", "normal", "overweight"]
VARIANTS = {
    "full": ["age_months", "sex", "height_cm", "weight_kg"],
    "muac": ["age_months", "sex", "height_cm", "muac_cm"],
}
SEED = 42
REPORTS = datasets.ROOT / "reports"
APP_MODELS = datasets.ROOT.parent / "nashonuma_ai" / "assets" / "models"


def candidates():
    return {
        "logistic_regression": Pipeline([
            ("scale", StandardScaler()),
            ("clf", LogisticRegression(max_iter=2000, class_weight="balanced")),
        ]),
        "decision_tree": DecisionTreeClassifier(max_depth=8, min_samples_leaf=5,
                                                class_weight="balanced", random_state=SEED),
        "random_forest": RandomForestClassifier(n_estimators=100, max_depth=8, min_samples_leaf=3,
                                                class_weight="balanced", random_state=SEED, n_jobs=-1),
        "gradient_boosting": GradientBoostingClassifier(n_estimators=150, max_depth=3,
                                                        learning_rate=0.1, random_state=SEED),
    }


def fit(model, X, y):
    if isinstance(model, GradientBoostingClassifier):
        # no class_weight option: balance with sample weights (training data only)
        return model.fit(X, y, sample_weight=compute_sample_weight("balanced", y))
    return model.fit(X, y)


def load_eligible(source: str, features: list[str]) -> pd.DataFrame:
    path = datasets.PROCESSED / f"{source}.csv"
    if not path.exists():
        return pd.DataFrame()
    df = pd.read_csv(path)
    df = df[df.age_months.between(ML_AGE_MIN, ML_AGE_MAX, inclusive="left") & df.label.isin(CLASSES)]
    return df.dropna(subset=features)


def metrics(model, X, y) -> dict:
    pred = model.predict(X)
    proba = model.predict_proba(X)
    present = sorted(set(y))
    out = {
        "n": int(len(y)),
        "accuracy": accuracy_score(y, pred),
        "macro_f1": f1_score(y, pred, labels=CLASSES, average="macro", zero_division=0),
        "report": classification_report(y, pred, labels=CLASSES, zero_division=0, output_dict=True),
        "confusion": confusion_matrix(y, pred, labels=CLASSES).tolist(),
    }
    if len(present) == len(CLASSES):
        out["roc_auc_macro"] = roc_auc_score(y, proba, multi_class="ovr", average="macro",
                                             labels=list(model.classes_))
    return out


# --------------------------------------------------------------------------
# Export to a JSON format the Flutter app evaluates (lib/core/ml/)
# --------------------------------------------------------------------------
def _tree_json(tree, kind: str) -> dict:
    t = tree.tree_
    if kind == "classifier":
        v = t.value[:, 0, :]
        v = v / np.clip(v.sum(axis=1, keepdims=True), 1e-12, None)
        values = [[round(float(x), 6) for x in row] for row in v]
    else:
        values = [round(float(x), 8) for x in t.value[:, 0, 0]]
    return {
        "feature": t.feature.tolist(),
        "threshold": [float(x) for x in t.threshold],
        "left": t.children_left.tolist(),
        "right": t.children_right.tolist(),
        "value": values,
    }


def export_model(model, name: str, features: list[str], X_check: pd.DataFrame) -> dict:
    classes = [str(c) for c in model.classes_]
    spec: dict = {"algorithm": name, "features": features, "classes": classes}
    if name == "logistic_regression":
        sc, lr = model.named_steps["scale"], model.named_steps["clf"]
        spec.update(type="logistic", mean=sc.mean_.tolist(), scale=sc.scale_.tolist(),
                    coef=lr.coef_.tolist(), intercept=lr.intercept_.tolist())
    elif name == "decision_tree":
        spec.update(type="forest", trees=[_tree_json(model, "classifier")])
    elif name == "random_forest":
        spec.update(type="forest", trees=[_tree_json(t, "classifier") for t in model.estimators_])
    elif name == "gradient_boosting":
        x0 = X_check.iloc[:1]
        tree_sum = np.array([[e.predict(x0.to_numpy(dtype=np.float32))[0] for e in row]
                             for row in model.estimators_]).sum(axis=0)
        init = model.decision_function(x0)[0] - model.learning_rate * tree_sum
        spec.update(type="boosting", learning_rate=model.learning_rate, init=init.tolist(),
                    trees=[[_tree_json(e, "regressor") for e in row] for row in model.estimators_])
    # Reference predictions the Dart implementation must reproduce (parity test).
    sample = X_check.sample(min(50, len(X_check)), random_state=SEED)
    spec["test_vectors"] = [
        {"x": [float(v) for v in row], "proba": [round(float(p), 6) for p in pr]}
        for row, pr in zip(sample.to_numpy(), model.predict_proba(sample))
    ]
    return spec


def predict_from_spec(spec: dict, x: np.ndarray) -> np.ndarray:
    """Pure-Python evaluator of the exported JSON (mirrors the Dart code)."""
    def walk(tree, xv):
        # scikit-learn casts inputs to float32, then compares them as doubles with
        # float64 thresholds. Convert back to a Python float so NumPy 2 does not
        # downcast the threshold to float32 instead.
        n = 0
        while tree["left"][n] != -1:
            v = float(np.float32(xv[tree["feature"][n]]))
            n = tree["left"][n] if v <= tree["threshold"][n] else tree["right"][n]
        return tree["value"][n]

    if spec["type"] == "logistic":
        z = (x - np.array(spec["mean"])) / np.array(spec["scale"])
        s = np.array(spec["coef"]) @ z + np.array(spec["intercept"])
    elif spec["type"] == "forest":
        return np.mean([walk(t, x) for t in spec["trees"]], axis=0)
    else:
        s = np.array(spec["init"]) + spec["learning_rate"] * np.array(
            [[walk(t, x) for t in row] for row in spec["trees"]]).sum(axis=0)
    e = np.exp(s - s.max())
    return e / e.sum()


# --------------------------------------------------------------------------
def plot_confusion(cm, title, path: Path):
    fig, ax = plt.subplots(figsize=(4, 3.4))
    ax.imshow(cm, cmap="Blues")
    ax.set_xticks(range(3), CLASSES)
    ax.set_yticks(range(3), CLASSES)
    ax.set_xlabel("Predicted")
    ax.set_ylabel("WHO-derived label")
    for i in range(3):
        for j in range(3):
            ax.text(j, i, cm[i][j], ha="center", va="center",
                    color="white" if cm[i][j] > max(map(max, cm)) / 2 else "black")
    ax.set_title(title, fontsize=9)
    fig.tight_layout()
    fig.savefig(path, dpi=130)
    plt.close(fig)


def fmt(m: dict) -> str:
    auc = f"{m['roc_auc_macro']:.3f}" if "roc_auc_macro" in m else "n/a"
    return f"{m['n']} | {m['accuracy']:.3f} | {m['macro_f1']:.3f} | {auc}"


def per_class_table(m: dict) -> list[str]:
    rows = ["| Class | Precision | Recall | F1 | Support |", "|---|---|---|---|---|"]
    for c in CLASSES:
        r = m["report"][c]
        rows.append(f"| {c} | {r['precision']:.3f} | {r['recall']:.3f} | {r['f1-score']:.3f} | {int(r['support'])} |")
    return rows


def run() -> None:
    REPORTS.mkdir(exist_ok=True)
    (REPORTS / "figures").mkdir(exist_ok=True)
    APP_MODELS.mkdir(parents=True, exist_ok=True)
    sources = [s for s in ("pak", "khatri", "nhanes") if (datasets.PROCESSED / f"{s}.csv").exists()]
    if not sources:
        raise SystemExit("No processed data. Run `python -m nashonuma_ml.prepare` first.")
    primary = sources[0]
    external = sources[1:]
    md = ["# Model training and evaluation report", "",
          f"Generated {date.today().isoformat()} by `python -m nashonuma_ml.train`.", "",
          f"- **Primary development dataset:** `{primary}`"
          + ("" if primary == "pak" else " (provisional: Dataset 1 is not yet downloaded, so the model "
                                         "was trained on NHANES as a stand-in; re-run after adding it)"),
          f"- **External evaluation datasets:** {', '.join(f'`{s}`' for s in external) or 'none available'}",
          "- **Target:** WHO BMI-for-age screening category (thin / normal / overweight), ages 2 to <19 years",
          "- **Split:** stratified 70% train / 15% validation / 15% test (one record per child in all sources)",
          "- **Class imbalance:** balanced class weights computed on the training split only; no resampling",
          "- **Selection:** best validation macro-F1; the test split is used once, for the chosen model", ""]

    for variant, feats in VARIANTS.items():
        df = load_eligible(primary, feats)
        md += [f"## Variant `{variant}` - features: {', '.join(feats)}", ""]
        if len(df) < 100 or df.label.nunique() < 2:
            md += [f"Not enough data in `{primary}` for this variant ({len(df)} records).", ""]
            continue
        X, y = df[feats], df.label
        X_tr, X_tmp, y_tr, y_tmp = train_test_split(X, y, test_size=0.30, stratify=y, random_state=SEED)
        X_va, X_te, y_va, y_te = train_test_split(X_tmp, y_tmp, test_size=0.50, stratify=y_tmp, random_state=SEED)
        md += [f"Records: {len(df)} (train {len(X_tr)}, validation {len(X_va)}, test {len(X_te)})", "",
               "### Validation comparison", "",
               "| Model | n | Accuracy | Macro-F1 | ROC-AUC (macro OvR) |", "|---|---|---|---|---|"]
        scores = {}
        fitted = {}
        for name, model in candidates().items():
            m = fit(clone(model), X_tr, y_tr)
            fitted[name] = m
            scores[name] = metrics(m, X_va, y_va)
            md.append(f"| {name} | {fmt(scores[name])} |")
        best = max(scores, key=lambda k: scores[k]["macro_f1"])
        model = fitted[best]
        test = metrics(model, X_te, y_te)
        md += ["", f"**Selected:** `{best}`", "", "### Held-out test set (used once)", "",
               "| Model | n | Accuracy | Macro-F1 | ROC-AUC |", "|---|---|---|---|---|",
               f"| {best} | {fmt(test)} |", "", *per_class_table(test), ""]
        fig = REPORTS / "figures" / f"confusion_{variant}_{primary}_test.png"
        plot_confusion(test["confusion"], f"{variant} / {best} / {primary} test", fig)
        md += [f"![confusion matrix](figures/{fig.name})", ""]

        for ext in external:
            edf = load_eligible(ext, feats)
            if len(edf) < 30:
                md += [f"External `{ext}`: not enough records with these features ({len(edf)}).", ""]
                continue
            em = metrics(model, edf[feats], edf.label)
            md += [f"### External evaluation on `{ext}` (different population, never used for training)", "",
                   "| Model | n | Accuracy | Macro-F1 | ROC-AUC |", "|---|---|---|---|---|",
                   f"| {best} | {fmt(em)} |", "", *per_class_table(em), ""]
            efig = REPORTS / "figures" / f"confusion_{variant}_{ext}_external.png"
            plot_confusion(em["confusion"], f"{variant} / {best} / {ext} external", efig)
            md += [f"![confusion matrix](figures/{efig.name})", ""]

        # Export + parity check of the exported JSON against scikit-learn.
        spec = export_model(model, best, feats, X_te)
        diffs = [np.abs(predict_from_spec(spec, np.array(tv["x"])) - np.array(tv["proba"])).max()
                 for tv in spec["test_vectors"]]
        assert max(diffs) < 1e-4, f"export parity failed: {max(diffs)}"
        spec["meta"] = {
            "variant": variant, "trained_on": primary, "trained_date": date.today().isoformat(),
            "n_train": int(len(X_tr)), "test_accuracy": round(test["accuracy"], 4),
            "test_macro_f1": round(test["macro_f1"], 4),
            "label_definition": "WHO BMI-for-age: thin z<-2; overweight z>+2 (<5y) or z>+1 (5-19y); else normal",
            "age_range_months": [ML_AGE_MIN, ML_AGE_MAX],
            "provisional": primary != "pak",
        }
        out = APP_MODELS / f"bmi_status_{variant}.json"
        out.write_text(json.dumps(spec, separators=(",", ":")), encoding="utf-8")
        md += [f"Exported to `nashonuma_ai/assets/models/{out.name}` ({out.stat().st_size // 1024} KB); "
               f"exported-model parity with scikit-learn: max |diff| = {max(diffs):.2e}.", ""]
        print(f"{variant}: {best} test macro-F1 {test['macro_f1']:.3f} -> {out.name}")

    md += ["## Interpretation and limitations", "",
           "- The `full` model reproduces a deterministic WHO calculation from the same inputs; high scores "
           "show it approximates the reference, not that it adds clinical knowledge. The app therefore always "
           "shows the WHO z-score result as the primary result and the model output as secondary support.",
           "- The `muac` model does not see weight, so it is a real prediction task; its per-class recall for "
           "`thin` is the key number for screening use.",
           "- No clinical-accuracy claim is made. Labels come from WHO references applied to survey "
           "measurements, not from clinical diagnosis.",
           "- NHANES is a U.S. population; Dataset 1 covers selected Pakistani cities and is cross-sectional.", ""]
    (REPORTS / "model_report.md").write_text("\n".join(md), encoding="utf-8")
    print(f"Report: {REPORTS / 'model_report.md'}")


if __name__ == "__main__":
    run()
