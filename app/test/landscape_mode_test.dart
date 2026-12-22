import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:toeic_app/features/practice/landscape_mode.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('landscape mode persists to SharedPreferences', () async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(landscapeModeProvider), false);
    await container.read(landscapeModeProvider.notifier).setEnabled(true);
    expect(container.read(landscapeModeProvider), true);
    expect(await readSavedLandscapeMode(), true);

    await container.read(landscapeModeProvider.notifier).setEnabled(false);
    expect(await readSavedLandscapeMode(), false);
  });

  test('saved landscape mode can seed the provider', () {
    final container = ProviderContainer(
      overrides: [
        landscapeModeProvider.overrideWith(
          () => LandscapeModeController(initial: true),
        ),
      ],
    );
    addTearDown(container.dispose);
    expect(container.read(landscapeModeProvider), true);
  });
}
