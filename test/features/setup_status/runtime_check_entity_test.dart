import 'package:craft_flutter_template/features/setup_status/domain/runtime_check_entity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('copyWith keeps fields that are not replaced', () {
    const RuntimeCheckEntity check = RuntimeCheckEntity(
      stepId: 'core.x',
      status: RuntimeCheckStatus.failed,
      detail: 'why',
    );
    final RuntimeCheckEntity copy = check.copyWith();
    expect(copy.stepId, 'core.x');
    expect(copy.status, RuntimeCheckStatus.failed);
    expect(copy.detail, 'why');
    expect(check.copyWith(detail: 'new').detail, 'new');
  });
}
