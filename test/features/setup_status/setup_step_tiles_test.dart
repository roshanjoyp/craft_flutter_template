import 'package:craft_flutter_template/core/setup/setup_step.dart';
import 'package:craft_flutter_template/features/setup_status/domain/runtime_check_entity.dart';
import 'package:craft_flutter_template/features/setup_status/presentation/widgets/manual_step_tile_widget.dart';
import 'package:craft_flutter_template/features/setup_status/presentation/widgets/runtime_check_tile_widget.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

// Built here rather than read from the manifest: which modules declare
// in-app steps depends on the modules an app was generated with.
const SetupStep _runtimeStep = SetupStep(
  id: 'core.example_runtime',
  module: SetupModule.core,
  kind: SetupCheckKind.runtimeCheck,
  title: 'Example runtime check',
  remediation: 'Fix the example.',
);

const SetupStep _manualStep = SetupStep(
  id: 'core.example_manual',
  module: SetupModule.core,
  kind: SetupCheckKind.manual,
  title: 'Example manual step',
  remediation: 'Click the example button.',
  link: 'https://example.com/console',
  docPath: 'docs/setup/EXAMPLE.md',
);

void main() {
  testWidgets('a runtime check shows its state and runs on tap', (
    tester,
  ) async {
    int runs = 0;
    for (final RuntimeCheckStatus status in RuntimeCheckStatus.values) {
      await tester.pumpApp(
        RuntimeCheckTileWidget(
          step: _runtimeStep,
          check: RuntimeCheckEntity(
            stepId: _runtimeStep.id,
            status: status,
            detail: 'detail for ${status.name}',
          ),
          onRun: () => runs++,
        ),
      );
      expect(find.text('detail for ${status.name}'), findsOneWidget);
      final Finder run = find.text('Run');
      final bool canRun =
          status != RuntimeCheckStatus.skipped &&
          status != RuntimeCheckStatus.running;
      expect(run, canRun ? findsOneWidget : findsNothing, reason: '$status');
      if (canRun) await tester.tap(run);
    }
    expect(runs, 3);
  });

  testWidgets('a manual step shows its instructions and references', (
    tester,
  ) async {
    // Built at runtime (not const) so the constructor itself executes.
    // ignore: prefer_const_constructors
    await tester.pumpApp(ManualStepTileWidget(step: _manualStep));
    expect(find.text('Example manual step'), findsOneWidget);
    expect(find.text('Click the example button.'), findsOneWidget);
    expect(find.text('https://example.com/console'), findsOneWidget);
    expect(find.text('docs/setup/EXAMPLE.md'), findsOneWidget);
    expect(find.text('MANUAL'), findsOneWidget);
  });
}
