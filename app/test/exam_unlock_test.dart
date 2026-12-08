import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toeic_app/core/firebase/providers.dart';
import 'package:toeic_app/core/models/app_user.dart';
import 'package:toeic_app/features/exam/exam_setup.dart';

Future<bool> unlockedFor(AppUser? user) async {
  final c = ProviderContainer(
    overrides: [appUserProvider.overrideWith((ref) => Stream.value(user))],
  );
  addTearDown(c.dispose);
  final sub = c.listen(examsUnlockedProvider, (_, _) {});
  addTearDown(sub.close);
  await Future<void>.delayed(Duration.zero);
  return c.read(examsUnlockedProvider);
}

void main() {
  test('exams stay locked for an account that never unlocked', () async {
    expect(await unlockedFor(const AppUser(uid: 'u1')), isFalse);
  });

  test('unlock state comes from the signed-in account document', () async {
    expect(
      await unlockedFor(const AppUser(uid: 'u1', examsUnlocked: true)),
      isTrue,
    );
  });

  test('signed-out users never see the exam section', () async {
    expect(await unlockedFor(null), isFalse);
  });
}
