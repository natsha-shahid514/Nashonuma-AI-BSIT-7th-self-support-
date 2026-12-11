# Model training and evaluation report

Generated 2026-12-11 by `python -m nashonuma_ml.train`.

- **Primary development dataset:** `nhanes` (provisional: Dataset 1 is not yet downloaded, so the model was trained on NHANES as a stand-in; re-run after adding it)
- **External evaluation datasets:** none available
- **Target:** WHO BMI-for-age screening category (thin / normal / overweight), ages 2 to <19 years
- **Split:** stratified 70% train / 15% validation / 15% test (one record per child in all sources)
- **Class imbalance:** balanced class weights computed on the training split only; no resampling
- **Selection:** best validation macro-F1; the test split is used once, for the chosen model

## Variant `full` - features: age_months, sex, height_cm, weight_kg

Records: 2718 (train 1902, validation 408, test 408)

### Validation comparison

| Model | n | Accuracy | Macro-F1 | ROC-AUC (macro OvR) |
|---|---|---|---|---|
| logistic_regression | 408 | 0.797 | 0.617 | 0.884 |
| decision_tree | 408 | 0.882 | 0.710 | 0.847 |
| random_forest | 408 | 0.936 | 0.741 | 0.926 |
| gradient_boosting | 408 | 0.936 | 0.691 | 0.921 |

**Selected:** `random_forest`

### Held-out test set (used once)

| Model | n | Accuracy | Macro-F1 | ROC-AUC |
|---|---|---|---|---|
| random_forest | 408 | 0.892 | 0.701 | 0.907 |

| Class | Precision | Recall | F1 | Support |
|---|---|---|---|---|
| thin | 0.250 | 0.400 | 0.308 | 5 |
| normal | 0.913 | 0.913 | 0.913 | 254 |
| overweight | 0.890 | 0.872 | 0.881 | 149 |

![confusion matrix](figures/confusion_full_nhanes_test.png)

Exported to `nashonuma_ai/assets/models/bmi_status_full.json` (518 KB); exported-model parity with scikit-learn: max |diff| = 5.10e-07.

## Variant `muac` - features: age_months, sex, height_cm, muac_cm

Records: 2581 (train 1806, validation 387, test 388)

### Validation comparison

| Model | n | Accuracy | Macro-F1 | ROC-AUC (macro OvR) |
|---|---|---|---|---|
| logistic_regression | 387 | 0.770 | 0.609 | 0.938 |
| decision_tree | 387 | 0.840 | 0.661 | 0.915 |
| random_forest | 387 | 0.868 | 0.701 | 0.949 |
| gradient_boosting | 387 | 0.879 | 0.670 | 0.928 |

**Selected:** `random_forest`

### Held-out test set (used once)

| Model | n | Accuracy | Macro-F1 | ROC-AUC |
|---|---|---|---|---|
| random_forest | 388 | 0.918 | 0.781 | 0.972 |

| Class | Precision | Recall | F1 | Support |
|---|---|---|---|---|
| thin | 0.429 | 0.600 | 0.500 | 5 |
| normal | 0.947 | 0.915 | 0.931 | 236 |
| overweight | 0.895 | 0.932 | 0.913 | 147 |

![confusion matrix](figures/confusion_muac_nhanes_test.png)

Exported to `nashonuma_ai/assets/models/bmi_status_muac.json` (518 KB); exported-model parity with scikit-learn: max |diff| = 5.10e-07.

## Interpretation and limitations

- The `full` model reproduces a deterministic WHO calculation from the same inputs; high scores show it approximates the reference, not that it adds clinical knowledge. The app therefore always shows the WHO z-score result as the primary result and the model output as secondary support.
- The `muac` model does not see weight, so it is a real prediction task; its per-class recall for `thin` is the key number for screening use.
- No clinical-accuracy claim is made. Labels come from WHO references applied to survey measurements, not from clinical diagnosis.
- NHANES is a U.S. population; Dataset 1 covers selected Pakistani cities and is cross-sectional.
