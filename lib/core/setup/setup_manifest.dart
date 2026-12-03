import 'package:craft_flutter_template/core/setup/manifests/core_manifest.dart';
import 'package:craft_flutter_template/core/setup/manifests/firebase_manifest.dart'; // MODULE(firebase)
import 'package:craft_flutter_template/core/setup/manifests/network_manifest.dart';
import 'package:craft_flutter_template/core/setup/manifests/push_manifest.dart'; // MODULE(push)
import 'package:craft_flutter_template/core/setup/manifests/revenuecat_manifest.dart'; // MODULE(revenuecat)
import 'package:craft_flutter_template/core/setup/readiness_item.dart';
import 'package:craft_flutter_template/core/setup/setup_step.dart';

export 'package:craft_flutter_template/core/setup/readiness_item.dart';
export 'package:craft_flutter_template/core/setup/setup_step.dart';

/// Aggregated view over every module's setup-step manifest.
///
/// Single source of truth for the doctor CLI (`tool/doctor.dart`), the
/// in-app Setup Status screen, and (later) the v2 generator. Add new
/// modules by creating a manifest in `lib/core/setup/manifests/` and
/// listing it here.
class SetupManifest {
  /// Not instantiable — all members are static.
  const SetupManifest._(); // coverage:ignore-line

  /// Every declared setup step across all modules, in module order.
  static const List<SetupStep> allSteps = [
    ...coreSetupSteps,
    ...networkSetupSteps,
    ...firebaseSetupSteps, // MODULE(firebase)
    ...revenuecatSetupSteps, // MODULE(revenuecat)
    ...pushSetupSteps, // MODULE(push)
  ];

  /// The steps declared for [module].
  static List<SetupStep> stepsForModule(SetupModule module) =>
      allSteps.where((SetupStep step) => step.module == module).toList();

  /// The steps verified the given way ([SetupCheckKind]).
  static List<SetupStep> stepsOfKind(SetupCheckKind kind) =>
      allSteps.where((SetupStep step) => step.kind == kind).toList();

  /// Looks up a step by its stable [SetupStep.id], or `null` if the id
  /// is not declared in any manifest.
  static SetupStep? byId(String id) {
    for (final SetupStep step in allSteps) {
      if (step.id == id) return step;
    }
    return null;
  }

  /// Every declared production-readiness item across all modules.
  static const List<ReadinessItem> allReadinessItems = [
    ...coreReadinessItems,
    ...revenuecatReadinessItems, // MODULE(revenuecat)
    ...pushReadinessItems, // MODULE(push)
  ];

  /// The readiness items declared for [module].
  static List<ReadinessItem> readinessForModule(SetupModule module) =>
      allReadinessItems
          .where((ReadinessItem item) => item.module == module)
          .toList();
}
