/// The README written into every generated project, replacing the
/// template's own README (which describes CRAFT, not the user's app).
library;

import 'config.dart';
import 'module_catalogue.dart';

/// Setup guide per module id, relative to the generated project root.
const Map<String, String> kModuleSetupDocs = {
  'firebase': 'docs/setup/FIREBASE_SETUP.md',
  'revenuecat': 'docs/setup/REVENUECAT_SETUP.md',
  'push': 'docs/setup/PUSH_NOTIFICATIONS_SETUP.md',
};

/// Builds the generated project's README.md for [config].
String buildProjectReadme(GeneratorConfig config) {
  final List<CatalogueEntry> enabled = [
    for (final CatalogueEntry e in kCatalogue)
      if (config.modules[e.id]!) e,
  ];
  final StringBuffer out = StringBuffer()
    ..writeln('# ${config.appName}')
    ..writeln()
    ..writeln(config.description)
    ..writeln()
    ..writeln(
      'Generated from the [CRAFT Flutter template]'
      '(https://github.com/roshanjoyp/antigrav_flutter_template).',
    )
    ..writeln()
    ..writeln('## Run it')
    ..writeln()
    ..writeln('```bash')
    ..writeln('flutter pub get')
    ..writeln('flutter run --flavor dev -t lib/main_dev.dart')
    ..writeln('```')
    ..writeln()
    ..writeln('Desktop and web have no flavors — use plain `flutter run`.')
    ..writeln('Check your setup at any time with `dart run tool/doctor.dart`.')
    ..writeln()
    ..writeln('## Modules');
  out.writeln();
  if (enabled.isEmpty) {
    out.writeln('None — the core template only. Everything runs offline.');
  } else {
    out
      ..writeln('Every module ships disabled with stub implementations, so')
      ..writeln('the app runs before you create any accounts. Enable each')
      ..writeln('one by following its guide:')
      ..writeln();
    for (final CatalogueEntry e in enabled) {
      final String? doc = kModuleSetupDocs[e.id];
      out.writeln(
        doc == null ? '- **${e.name}**' : '- **${e.name}** — [$doc]($doc)',
      );
    }
  }
  out
    ..writeln()
    ..writeln('## Learn the codebase')
    ..writeln()
    ..writeln(
      '- [guide/](guide/README.md) — walkthroughs: anatomy of a '
      'feature, adding a feature, models vs. entities',
    )
    ..writeln(
      '- [docs/](docs/README.md) — architecture, Riverpod '
      'conventions, services',
    )
    ..writeln(
      '- `checklist.yaml` — production-readiness checklist, also '
      'shown by the doctor',
    )
    ..writeln()
    ..writeln('## License')
    ..writeln()
    ..writeln(
      'The template code is MIT-licensed (see `LICENSE`). Your app '
      'is yours — relicense your own code as you see fit, keeping the '
      'MIT notice for the template portions.',
    );
  return out.toString();
}
