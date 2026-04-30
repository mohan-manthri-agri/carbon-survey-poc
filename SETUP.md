# Setup instructions

This is a runnable POC. Steps to get it on screen:

## 1. Unzip into a new directory

```bash
unzip rubber_carbon_form.zip
cd rubber_carbon_form
```

## 2. Add platform folders

This zip contains the `lib/`, `assets/`, and `pubspec.yaml` only — no `android/`, `ios/`, `web/` etc. Generate them with:

```bash
flutter create . --project-name rubber_carbon_form --platforms=android,ios,web
```

This is non-destructive — `flutter create .` adds the platform folders without touching existing `lib/` or `pubspec.yaml`.

## 3. Get dependencies

```bash
flutter pub get
```

## 4. Run

```bash
flutter run                         # picks first available device
# or be explicit:
flutter run -d chrome               # web
flutter run -d <android-device-id>  # Android
flutter run -d <ios-device-id>      # iOS
```

## What you should see

1. **Section list home screen** — 12 sections with completion status (✓ when complete, outlined when not), language switcher (🌐) in the top right, "Submit Survey" button at the bottom.
2. **Tap a section** to enter the section detail page with all its groups as collapsible accordions.
3. **Try Section 2** — enter values into "Immature Area" and "Mature Area" and watch "Total Cultivation Area" auto-calculate.
4. **Try Section 3** — pick "Yes" and the three sub-questions a/b/c appear.
5. **Try Section 10** — pick "Yes" for any of the 5 questions and tick a few checkboxes; per-option amount + active-ingredient inputs appear inline.
6. **Try Section 11** — pick "Yes", tick "Vehicle (truck, pickup, etc)" and use the "+ Add Transport Type" button to add multiple repeatable items.
7. **Switch language** to ID (Indonesian) — strings that are translated will swap; the rest fall back to English.
8. **Tap Submit Survey** — logs the entire form state to the console (look for `dev.log` output) and shows a snackbar.

## What's stubbed (replace for production)

- `data/repositories/form_repository_impl.dart` — `submit()` just logs and waits 300ms. Wire to your AgriTrace Firestore write path.
- `presentation/widgets/fields/dropdown_renderer.dart` — `OptionSources.countries` has 5 hard-coded entries. Replace with your real country loader.
- `injection.dart` — minimal service locator. Swap for `get_it` if you scale this up.

## Known limitations

- No data persistence between app restarts (fresh state every launch).
- No off-line queue (submit just calls the stubbed repo).
- Validation is "is the field filled" only — no business rules (e.g. immature + mature ≤ total).
- No undo/redo.
