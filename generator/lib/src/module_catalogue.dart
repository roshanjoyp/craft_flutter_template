/// User-facing copy for each optional module, served to the local
/// setup page (`web/setup.html`) through `GET /api/catalogue`.
///
/// Mechanics (owned paths, deps, requires) live in
/// `module_registry.dart`; this file holds only what a person reads.
/// `test/catalogue_test.dart` guards that every registry module has
/// exactly one entry here.
library;

import 'module_registry.dart';

/// How a post-generation setup step is verified.
enum SetupStepKind {
  /// Machine-checked by `dart run tool/doctor.dart` or the in-app
  /// Setup Status screen.
  doctor,

  /// Console/dashboard work the machine cannot see; guided by docs.
  guided,
}

/// One setup step a module adds to the generated project.
class SetupStep {
  /// Creates a setup step.
  const SetupStep(this.label, this.kind);

  /// What the developer has to do.
  final String label;

  /// How completion is verified.
  final SetupStepKind kind;

  /// JSON form for the setup page.
  Map<String, Object> toJson() => {'label': label, 'kind': kind.name};
}

/// Human-facing description of one registry module.
class CatalogueEntry {
  /// Creates a catalogue entry for the registry module [id].
  const CatalogueEntry({
    required this.id,
    required this.group,
    required this.name,
    required this.description,
    required this.addedFiles,
    required this.steps,
  });

  /// Registry module id.
  final String id;

  /// Section heading the module is listed under.
  final String group;

  /// Display name.
  final String name;

  /// One-paragraph explanation of what the module adds.
  final String description;

  /// Paths shown as added in the files preview.
  final List<String> addedFiles;

  /// Setup work the module brings with it.
  final List<SetupStep> steps;

  /// JSON form for the setup page, merged with registry mechanics.
  Map<String, Object> toJson() {
    final ModuleDefinition module = kModules[id]!;
    return {
      'id': id,
      'group': group,
      'name': name,
      'description': description,
      'requires': module.requires.toList(),
      'pubspecDeps': module.pubspecDeps,
      'addedFiles': addedFiles,
      'steps': [for (final SetupStep s in steps) s.toJson()],
    };
  }
}

/// Dependencies every generated project has, whatever the selection.
const List<String> kBaseDeps = [
  'flutter_riverpod',
  'riverpod_annotation',
  'go_router',
  'freezed_annotation',
  'json_annotation',
  'flutter_secure_storage',
  'dio',
];

/// File-tree lines every generated project contains.
const List<String> kBaseTree = [
  'lib/app/            router · theme · config',
  'lib/core/           widgets · services · utils',
  'lib/features/startup/',
  'test/               unit · widget · golden',
  'guide/              walkthroughs',
  'tool/doctor.dart    setup verifier',
];

/// The catalogue, in display order.
const List<CatalogueEntry> kCatalogue = [
  CatalogueEntry(
    id: 'firebase',
    group: 'Backend',
    name: 'Firebase suite',
    description:
        'Auth (email/password, Google, Apple, anonymous), a worked '
        'Firestore profile feature, Crashlytics, and Analytics — all behind '
        'the template\'s repository and service interfaces, errors mapped '
        'into Result.',
    addedFiles: [
      'lib/features/auth/data/firebase_*',
      'lib/features/profile/data/firestore_*',
      'lib/core/services/*/firebase_*_impl.dart',
      'lib/core/config/firebase/',
      'docs/setup/FIREBASE_SETUP.md',
    ],
    steps: [
      SetupStep(
        'Create Firebase project(s), one per environment',
        SetupStepKind.guided,
      ),
      SetupStep(
        'Run flutterfire configure for dev/staging/prod',
        SetupStepKind.doctor,
      ),
      SetupStep(
        'Firebase initializes + anonymous auth round-trips',
        SetupStepKind.doctor,
      ),
    ],
  ),
  CatalogueEntry(
    id: 'revenuecat',
    group: 'Monetization',
    name: 'Paywall — RevenueCat',
    description:
        'Subscription entitlements behind SubscriptionRepository, a paywall '
        'screen built from the core widgets, and restore purchases. '
        'Stub-first: runs without keys until you add them.',
    addedFiles: [
      'lib/features/paywall/',
      'lib/core/config/revenuecat/',
      'docs/setup/REVENUECAT_SETUP.md',
    ],
    steps: [
      SetupStep(
        'RevenueCat SDK keys pasted into RevenueCatConfig',
        SetupStepKind.doctor,
      ),
      SetupStep(
        'Store products created and attached to the entitlement',
        SetupStepKind.guided,
      ),
      SetupStep('Sandbox purchase tested end-to-end', SetupStepKind.guided),
    ],
  ),
  CatalogueEntry(
    id: 'push',
    group: 'Engagement',
    name: 'Push notifications — FCM',
    description:
        'Token handling, foreground/background handlers, permission flow '
        'through PermissionService, and notification tap → deep link '
        'through go_router.',
    addedFiles: [
      'lib/core/services/push_service/firebase_push_service_impl.dart',
      'docs/setup/PUSH_NOTIFICATIONS_SETUP.md',
    ],
    steps: [
      SetupStep('APNs auth key uploaded to Firebase', SetupStepKind.guided),
      SetupStep(
        'FCM registration token issued on-device',
        SetupStepKind.doctor,
      ),
    ],
  ),
  CatalogueEntry(
    id: 'onboarding',
    group: 'Engagement',
    name: 'Onboarding flow',
    description:
        'Three-page flow with persisted seen-state, wired into the startup '
        'redirect. First runs land here; the copy and artwork are yours to '
        'replace.',
    addedFiles: ['lib/features/onboarding/'],
    steps: [
      SetupStep('Replace onboarding copy and artwork', SetupStepKind.guided),
    ],
  ),
];
