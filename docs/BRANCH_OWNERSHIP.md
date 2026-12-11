# Branch ownership

The project is split across three member branches, plus `main` for the integrated app.
Every file belongs to one member branch, except the shared Flutter configuration, which is
identical on all three. The member branches hold disjoint sets of files and all start from the
same shared-foundation commit, so each can be merged into `main` without conflicts.
`main` is the complete app. Do not merge unfinished work into it.

| Branch | Member | Responsibility |
|---|---|---|
| `main` | everyone | The complete integrated app |
| `palwasha` | Palwasha | Flutter UI, app shell, child profiles, data entry, reports |
| `shumail` | Shumail | WHO growth assessment, growth charts, nutritional status |
| `natasha` | Natasha | Dataset preparation, model training, AI screening in the app |

## Shared on every branch

`nashonuma_ai/pubspec.yaml`, `pubspec.lock`, `analysis_options.yaml`, `.metadata`,
`.gitignore`, `README.md`, `devtools_options.yaml`, and the platform folders
(`android`, `ios`, `linux`, `macos`, `windows`, `web`). Change these only on one
branch at a time and merge them across, so versions never drift apart.

## palwasha

- `nashonuma_ai/lib/main.dart`, `app/`, `theme/`, `l10n/`, `utils/`, `services/`
- `lib/widgets/` (reusable components), except `growth_chart.dart` and `z_score_bar.dart`
- `lib/screens/`: splash, onboarding, shell, dashboard, children, lock, settings, reports,
  and the measurement entry form and child picker
- `lib/models/child.dart`, `lib/data/app_database.dart`, `lib/data/child_repository.dart`
- `lib/core/reports/` (PDF and CSV export), `assets/fonts/`
- Tests for the above

The app has no login or registration screen. Access is protected by an optional PIN
app lock (`lib/screens/lock/`), and records stay on the device.

## shumail

- `lib/core/who/` (z-scores, LMS tables, nutritional status, growth curves) and `assets/who/`
- `lib/models/measurement.dart`, `measurement_checks.dart`, `lib/data/measurement_repository.dart`
- `lib/screens/growth/`, `lib/screens/measurements/measurement_detail_screen.dart`
- `lib/widgets/growth_chart.dart`, `lib/widgets/z_score_bar.dart`
- `ml/nashonuma_ml/who.py`, `export_who_golden.py`, `ml/tests/test_who.py`
- Tests and fixtures for the above

## natasha

- `ml/`: `data/`, `nashonuma_ml/` (`datasets.py`, `prepare.py`, `train.py`), `reports/`, `requirements.txt`
- `lib/core/ml/`, `assets/models/`, `lib/screens/measurements/ai_screening_card.dart`
- Tests for the above

The models were trained on NHANES data and are provisional, as the files in `ml/reports/`
describe. WHO assessment stays the primary result.

## Dependencies between branches

- `ml/nashonuma_ml/__init__.py`, `ml/nashonuma_ml/who.py` and `ml/who_reference/` are on both
  `shumail` and `natasha`, because `prepare.py` imports `who.py`. The copies are identical.
- A single member branch does not build the Flutter app on its own: screens import the WHO and AI
  code, and the AI code imports the models and WHO status. Run `flutter analyze` on `main`
  after merging.
- Python caches (`__pycache__`) were tracked in the early history and are no longer tracked.
