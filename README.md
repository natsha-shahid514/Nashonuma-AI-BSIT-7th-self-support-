# Nashonuma-AI

Nashonuma-AI is a Flutter app for growth monitoring and nutritional screening of
children and adolescents (0 to 19 years). It is a final year project (BSIT, Thal University Bhakkar).
The interface is in English with an Urdu option.

The app gives **screening support only**. It does not diagnose or treat any condition.
Results should be confirmed by a health professional.

## Objectives

- Record children's measurements on the device and track their growth over time.
- Assess nutritional status against WHO growth references.
- Offer an AI-based screening hint alongside the WHO result.
- Work offline, and keep records private on the device.

## Main features (implemented in the code)

- Splash screen, onboarding and a bottom-navigation shell with a home dashboard.
- Child profiles stored on the device (SQLite) with an anonymised ID and an optional name.
- Measurement entry: height or length, weight, MUAC and oedema, with plausibility warnings.
- WHO z-scores and nutritional status categories (`lib/core/who`).
- Growth charts over WHO reference curves.
- AI screening from on-device random forest models (`lib/core/ml`). The models were trained on
  NHANES data and are provisional; WHO assessment stays the primary result.
- Urdu language switching (right-to-left layout) and follow-up reminders.
- PDF reports and CSV export.
- Optional PIN app lock.

There is no login or registration screen yet. Access is protected by the PIN app lock.
Urdu text still needs review by a native speaker, and a release build has not been made.

## Technology

- Flutter 3 / Dart (`sdk: ^3.14.2`), Material UI
- SQLite (`sqflite`), `shared_preferences`, `fl_chart`, `pdf` / `printing` / `share_plus`,
  `flutter_local_notifications`
- Python 3 (`ml/`): pandas, numpy, scikit-learn, for dataset preparation and model training

## Install and run

1. Install the [Flutter SDK](https://docs.flutter.dev/get-started/install) and an Android device or emulator.
2. Fetch the code and install dependencies:

```bash
git clone https://github.com/palvashaRasool/Nashonuma-AI.git
cd Nashonuma-AI/nashonuma_ai
flutter pub get
```

3. Check and run:

```bash
flutter analyze
flutter test
flutter run
```

To re-run the model training (optional):

```bash
cd ml
python -m venv .venv
.venv\Scripts\activate          # macOS/Linux: source .venv/bin/activate
pip install -r requirements.txt
python -m nashonuma_ml.train
```

## Branches

| Branch | Purpose |
|---|---|
| `main` | The complete, integrated application |
| `palwasha` | User interface and Flutter frontend |
| `shumail` | Nutrition assessment and growth monitoring |
| `natasha` | AI and machine learning |

Each member branch holds the shared Flutter foundation plus that member's own modules, so
a member branch does not build the whole app on its own. `main` combines all of them. The exact
file split is in [docs/BRANCH_OWNERSHIP.md](docs/BRANCH_OWNERSHIP.md).

### Member responsibilities

- **Palwasha:** splash and welcome screens, dashboard, child profiles, data entry, navigation,
  reusable widgets, theme, Urdu interface, reports.
- **Shumail:** anthropometric data, age and sex based assessment, height, weight, BMI and MUAC
  checks, WHO references, growth charts and history, nutritional status categories.
- **Natasha:** dataset research and preparation, preprocessing, model selection, training and
  evaluation, AI screening predictions, Flutter integration, presentation of AI results, documentation.

### Switching branches

```bash
git fetch --all
git switch shumail        # or: main, palwasha, natasha
git branch -a             # list all branches
```

New collaborators are added by the repository owner under
GitHub, Repository, Settings, Collaborators, Add people.
