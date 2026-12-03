import 'package:craft_flutter_template/app/theme/app_theme_extensions.dart';
import 'package:craft_flutter_template/core/constants/app_colors.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('copyWith replaces only the given colors', () {
    const AppStatusColors base = AppStatusColors();
    final AppStatusColors copy = base.copyWith(info: AppColors.success);

    expect(copy.info, AppColors.success);
    expect(copy.error, base.error);
    expect(copy.warningLight, base.warningLight);
    expect(base.copyWith().success, base.success);
  });

  test('lerp with null keeps the current colors', () {
    const AppStatusColors base = AppStatusColors();
    expect(base.lerp(null, 0.5), same(base));
  });
}
