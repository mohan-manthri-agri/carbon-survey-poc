# rubber_carbon_form

Runnable Flutter example rendering the rubber smallholder carbon footprint form from a declarative JSON schema. Clean architecture layering, `flutter_bloc` for state.

## Getting started

```bash
flutter create . --project-name rubber_carbon_form --platforms=android,ios,web   # scaffold platform dirs
flutter pub get
flutter run
```

The `flutter create .` step only generates the platform (android/ios/web) folders — `lib/`, `assets/`, and `pubspec.yaml` are already in place and will be preserved.

## Architecture

Three layers with a strict dependency direction: `presentation → domain ← data`.

```
lib/
├── main.dart                          entry point
├── injection.dart                     simple service locator
├── domain/                            pure Dart, no Flutter imports
│   ├── entities/form_schema.dart      FormSchema, Section, Group, Field, AnswerChoice, ...
│   └── repositories/form_repository.dart   abstract contract
├── data/                              concrete adapters
│   ├── datasources/local_form_data_source.dart   reads JSON from assets
│   └── repositories/form_repository_impl.dart
└── presentation/                      Flutter UI + state
    ├── blocs/form/
    │   ├── form_event.dart
    │   ├── form_state.dart
    │   └── form_bloc.dart             FormRendererBloc: events → states
    ├── i18n/
    │   └── localization_ext.dart      BuildContext.t(key, fallback)
    ├── widgets/
    │   ├── form_renderer.dart         top-level Stepper
    │   ├── section_view.dart          renders groups within a section
    │   ├── group_view.dart            handles `row` layout grouping
    │   ├── field_renderer.dart        type dispatcher + branch handler
    │   └── fields/                    one widget per field type
    │       ├── text_field_renderer.dart
    │       ├── number_field_renderer.dart
    │       ├── single_choice_renderer.dart
    │       ├── multiple_choice_renderer.dart
    │       ├── dropdown_renderer.dart
    │       ├── date_field_renderer.dart
    │       ├── checkbox_renderer.dart
    │       └── repeatable_group_renderer.dart
    └── pages/form_page.dart
```

The bloc is the single source of truth for form state. The widget tree subscribes via `BlocBuilder` and dispatches `FieldValueChanged` (or `RepeatableItemValueChanged` when inside a list item). State is held as a flat `Map<String, dynamic>` keyed by CC-NNN ID — the same shape as the Firestore submission, so persistence is a direct write.

## How branches render

When a `single_choice` or `dropdown` field has `branches`, the `FieldRenderer` reads the current value from state, looks up `field.branches[value]`, and appends those fields below the parent via a nested `GroupView`. When the user changes the choice, the bloc emits new state and the nested tree rebuilds automatically — old branch values stay in state (they're just not visible) unless you clear them explicitly.

## How row layout works

`GroupView` groups consecutive fields by their `row` property before rendering. Same-row fields pack into a `Row` with `Expanded` children; solo fields go into the `Column` as-is. The grouping resets on every `GroupView` call, so a `row` value is scoped to its immediate parent field list — no cross-group collisions.

## How translations resolve

`BuildContext.t(key, fallback)` reads the active bundle from bloc state. Missing keys fall back to the inline English string from the schema. Switching locale dispatches `LocaleChanged`, which reloads the bundle without touching user-entered values.

## Next steps for a production integration

- Replace the stub `FormRepositoryImpl.submit` with the AgriTrace Firestore write path.
- Add `RemoteFormDataSource` if schemas are served from the backend, and have `FormRepositoryImpl` pick between local/remote based on connectivity.
- Add form-level validation: implement a `validateSubmission` use case that walks the schema + values map and returns a list of errors.
- Replace the hard-coded `OptionSources.countries` stub in `dropdown_renderer.dart` with your real country list loader.
- Wire signatures (the `signature` field type currently renders a placeholder).
- Consider `freezed` + `json_serializable` for entities once the schema stabilises — the hand-written `fromJson` factories will get tedious.
