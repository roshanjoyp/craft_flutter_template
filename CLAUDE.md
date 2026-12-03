# CLAUDE.md — Standing Instructions

These rules apply to every task in this project without exception.

---

## 1. Code Organisation

- No file should exceed 200 lines. If it grows beyond that, split it logically. See §13 for documented exceptions.
- Colors must always come from `app_colors.dart`. Never hardcode a color anywhere.
- Spacing, dimensions, and durations must always come from `app_constants.dart`. Never hardcode numbers.
- Every reusable widget goes in `lib/core/widgets/`. If a widget is used more than once, extract it immediately.

---

## 2. Architecture

- Strictly follow clean architecture: presentation, domain, data layers per feature.
- No business logic inside widget or view files.
- No direct database or API calls from the UI layer. Always go through a repository.
- Services in `lib/core/services/` are the only place for cross-cutting concerns like logging, analytics, and crash reporting.

---

## 3. Error Handling

- Never swallow errors silently.
- Always use the `Result` type from `lib/core/utils/result.dart` for repository methods.
- Services should log errors via `LogService` before propagating them.

---

## 4. Imports

- Always use package-absolute imports. Never use relative imports.
- Correct: `import 'package:craft_flutter_template/core/...'`
- Wrong: `import '../../core/...'`

---

## 5. File Naming

- `snake_case` for all files, always.
- Suffix files correctly:
  - `_screen.dart` — full screens
  - `_widget.dart` — reusable widgets
  - `_controller.dart` — Riverpod controllers
  - `_repository.dart` — repository interfaces
  - `_repository_impl.dart` — repository implementations
  - `_model.dart` — data models
  - `_entity.dart` — domain entities
  - `_service.dart` — service interfaces
  - `_service_impl.dart` — service implementations

---

## 6. Documentation

- Every class must have a dartdoc comment explaining its purpose and responsibility.
- Every public method must have a dartdoc comment.
- Every property in `app_colors.dart` and `app_constants.dart` must have a dartdoc comment.

---

## 7. Before Every Task

- Check if a widget already exists in `lib/core/widgets/` before creating a new one.
- Check if a color already exists in `app_colors.dart` before adding a new one.
- Check if a constant already exists in `app_constants.dart` before adding a new one.
- Check if a service already exists in `lib/core/services/` before creating a new one.
- Never add a new package to `pubspec.yaml` without explicitly telling the developer first and waiting for approval.

---

## 8. State Management

- Use Riverpod with code generation (`@riverpod`) exclusively.
- No `setState` anywhere except inside truly isolated local widgets with no business logic.
- Keep providers in the same file as their controller unless the file exceeds 200 lines.

---

## 9. Template Awareness

- This is a template project. Many features are intentionally stubbed with fake implementations.
- Never replace a stub implementation with a real one unless explicitly instructed by the developer.
- Stubs exist to show structure, not to be completed automatically.

---

## 10. Git Hygiene (reminders only)

- Remind the developer to commit after every completed task.
- Never suggest force pushing.

---

## 10a. Module System (generator)

- Optional modules (firebase, revenuecat, push, onboarding) are composed
  by `generator/` using `// MODULE(<id>)` markers and the registry in
  `generator/lib/src/module_registry.dart`.
- When adding module wiring to a shared file, wrap it in that module's
  markers (region `begin`/`end` lines, or a line suffix only where
  `dart format` can never reflow the line). When adding module-owned
  files, add them to the registry's `ownedPaths`.
- The drift guards (`generator/test/template_integrity_test.dart`) and
  `dart run craft_generator:verify_matrix --tier quick` enforce this —
  run both after touching module wiring.

## 11. Setup Tooling Awareness

- New apps are created through the local setup page (`dart run tool/setup_ui.dart` → `generator/web/setup.html`), which drives the `craft_generator` pipeline; `dart setup/setup.dart` renames a checkout in place.
- Never manually wire or remove module features that the generator is responsible for — use the module markers (§10a).
- If a file is marked with the comment `// SETUP_MANAGED` at the top, do not modify its structure without developer instruction.

---

## 12. Dart & Flutter Specifics

- Always run `build_runner` after modifying any file that uses `@riverpod`, `@freezed`, or `@JsonSerializable` annotations.
- Generated files (`*.g.dart`, `*.freezed.dart`) **are committed** to git. After running `build_runner`, commit the regenerated output together with the source change — the CI workflow's staleness gate (regenerate + `git diff --exit-code`) fails otherwise.
- Always use `const` constructors wherever possible.
- Always specify explicit types. Never rely on `dynamic` or `var` unless absolutely necessary.

---

## 13. Documented Exceptions to the 200-Line Rule

The following files are exempt from the 200-line limit because splitting them
would require renaming all public identifiers, breaking all consumers:

- `lib/core/constants/app_constants.dart` — pure constant definitions
- `lib/core/widgets/app_text.dart` — typography variant definitions
- `docs/design/configurator_mockup.html` — self-contained design reference
  (single-file HTML mockup by design; not shipped code)
- `landing/index.html` — deployed static landing page (single-file by design:
  zero external requests for SEO/Core Web Vitals; not part of the Flutter app)
- `generator/web/setup.html` — local setup page (single-file by design: served
  as-is by the setup server, zero external requests; not shipped in generated
  apps)

No other files may exceed 200 lines without explicit developer approval and
documentation here.
