import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pretty_qr_code/pretty_qr_code.dart';
import 'package:toeic_app/core/firebase/providers.dart';
import 'package:toeic_app/core/theme/app_theme.dart';
import 'package:toeic_app/core/ui/share_app_qr.dart';
import 'package:toeic_app/features/auth/login_screen.dart';
import 'package:toeic_app/features/home/home_screen.dart';
import 'package:toeic_app/features/practice/session_controller.dart';

Widget wrap(Widget child) => ProviderScope(
  overrides: [
    authStateProvider.overrideWith((ref) => Stream.value(null)),
    appUserProvider.overrideWith((ref) => Stream.value(null)),
    pendingSessionProvider.overrideWith((ref) async => null),
  ],
  child: MaterialApp(theme: AppTheme.learnerLight(), home: child),
);

void main() {
  // The default 800x600 test surface is shorter than a phone: entries near
  // the bottom of the login form / account sheet fall outside the viewport.
  void useTallSurface(WidgetTester t) {
    t.view.physicalSize = const Size(900, 1500);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
  }

  testWidgets('login screen shows share entry that opens the QR dialog', (
    t,
  ) async {
    useTallSurface(t);
    await t.pumpWidget(wrap(const LoginScreen()));
    await t.pumpAndSettle();

    expect(find.text('Chia sẻ app cho bạn bè'), findsOneWidget);
    await t.tap(find.text('Chia sẻ app cho bạn bè'));
    await t.pumpAndSettle();

    expect(find.text('Chia sẻ TOEIC Practice'), findsOneWidget);
    expect(find.text(kDownloadGuideUrl), findsOneWidget);
    expect(find.byType(PrettyQrView), findsOneWidget);
  });

  testWidgets('account sheet lists the share entry and opens the dialog', (
    t,
  ) async {
    useTallSurface(t);
    await t.pumpWidget(wrap(const HomeScreen()));
    await t.pumpAndSettle();

    await t.tap(find.byKey(const ValueKey('account-avatar')));
    await t.pumpAndSettle();
    expect(find.text('Chia sẻ app — mã QR tải'), findsOneWidget);

    await t.tap(find.text('Chia sẻ app — mã QR tải'));
    await t.pumpAndSettle();
    expect(find.text('Chia sẻ TOEIC Practice'), findsOneWidget);
    expect(find.byType(PrettyQrView), findsOneWidget);
  });

  testWidgets('copy button writes the guide URL to the clipboard', (t) async {
    var clipboardText = '';
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            clipboardText =
                (call.arguments as Map)['text'] as String? ?? '';
          }
          return null;
        });

    useTallSurface(t);
    await t.pumpWidget(wrap(const LoginScreen()));
    await t.pumpAndSettle();
    await t.tap(find.text('Chia sẻ app cho bạn bè'));
    await t.pumpAndSettle();

    await t.tap(find.text('Sao chép link'));
    await t.pumpAndSettle();
    expect(clipboardText, kDownloadGuideUrl);
    expect(find.text('Đã sao chép link.'), findsOneWidget);

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });
}
