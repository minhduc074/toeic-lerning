import 'package:flutter_test/flutter_test.dart';
import 'package:toeic_app/core/update/update_checker.dart';

void main() {
  test('parseVersion accepts x.y.z and x.y.z+build', () {
    final v = parseVersion('1.2.3+45')!;
    expect((v.major, v.minor, v.patch, v.build), (1, 2, 3, 45));
    expect(parseVersion('1.0.1')!.build, 0);
    expect(parseVersion('1.0'), isNull);
    expect(parseVersion('abc'), isNull);
    expect(parseVersion(null), isNull);
  });

  test('isNewer compares semantic version before build number', () {
    ({int major, int minor, int patch, int build}) v(
            int a, int b, int c, int d) =>
        (major: a, minor: b, patch: c, build: d);
    expect(isNewer(v(1, 0, 2, 1), v(1, 0, 1, 9)), isTrue);
    expect(isNewer(v(1, 0, 1, 3), v(1, 0, 1, 2)), isTrue);
    expect(isNewer(v(1, 0, 1, 2), v(1, 0, 1, 2)), isFalse);
    expect(isNewer(v(1, 0, 1, 1), v(1, 0, 1, 2)), isFalse);
    expect(isNewer(v(2, 0, 0, 1), v(1, 9, 9, 9)), isTrue);
    expect(isNewer(v(1, 0, 1, 0), v(1, 0, 2, 0)), isFalse);
  });
}
