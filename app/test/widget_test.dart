import 'package:flutter_test/flutter_test.dart';
import 'package:toeic_app/core/theme/app_theme.dart';

void main() {
  test('AppTokens exposes accent colors on the theme', () {
    final tokens = AppTheme.light().extension<AppTokens>()!;
    expect(tokens.listening.toARGB32(), 0xFF0D9488);
    expect(tokens.reading.toARGB32(), 0xFFD97706);
    expect(tokens.correct.toARGB32(), 0xFF16A34A);
    expect(tokens.wrong.toARGB32(), 0xFFDC2626);
  });
}
