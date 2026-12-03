import 'package:craft_generator/craft_generator.dart';
import 'package:test/test.dart';

/// Drift guard: the setup page renders modules from the catalogue, the
/// generator acts on the registry — they must describe the same set.
void main() {
  test('every registry module has exactly one catalogue entry', () {
    final ids = [for (final e in kCatalogue) e.id];
    expect(ids.toSet().length, ids.length, reason: 'duplicate entry');
    expect(ids.toSet(), kModules.keys.toSet());
  });

  test('JSON carries registry mechanics for the page', () {
    final push = kCatalogue.firstWhere((e) => e.id == 'push').toJson();
    expect(push['requires'], ['firebase']);
    expect(push['pubspecDeps'], ['firebase_messaging']);
    expect((push['steps']! as List).first, containsPair('kind', 'guided'));
  });

  test('project README lists only enabled modules', () {
    final readme = buildProjectReadme(
      GeneratorConfig.fromJson({
        'appName': 'Snack Box',
        'packageId': 'com.example.snackbox',
        'description': 'Orders snacks without leaving the desk.',
        'modules': {'revenuecat': true},
      }),
    );
    expect(readme, startsWith('# Snack Box\n'));
    expect(readme, contains('REVENUECAT_SETUP.md'));
    expect(readme, isNot(contains('FIREBASE_SETUP.md')));
    expect(readme, isNot(contains('CRAFT —')));
  });
}
