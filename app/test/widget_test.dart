import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toeic_app/core/firebase/auth_repository.dart';
import 'package:toeic_app/core/firebase/providers.dart';
import 'package:toeic_app/core/theme/app_theme.dart';
import 'package:toeic_app/features/auth/login_screen.dart';

class _FakeFirebaseAuth extends Fake implements FirebaseAuth {
  _FakeFirebaseAuth(this._users);

  final Stream<User?> _users;

  @override
  Stream<User?> authStateChanges() => _users;
}

class _FakeUser extends Fake implements User {
  _FakeUser({required this.isAnonymous});

  @override
  final bool isAnonymous;
}

class _FakeAuthRepository implements AuthRepository {
  @override
  User? get currentUser => null;

  @override
  Future<UserCredential> signInWithGoogle() => throw UnimplementedError();

  @override
  Future<UserCredential> signInWithEmail(
    String email,
    String password, {
    bool createAccount = false,
  }) => throw UnimplementedError();

  @override
  Future<void> sendPasswordResetEmail(String email) =>
      throw UnimplementedError();

  @override
  Future<void> sendEmailVerification() => throw UnimplementedError();

  @override
  Future<void> updateDisplayName(String displayName) =>
      throw UnimplementedError();

  @override
  Future<void> signOut() => throw UnimplementedError();
}

void main() {
  test('AppTokens exposes accent colors on the theme', () {
    final tokens = AppTheme.light().extension<AppTokens>()!;
    expect(tokens.listening.toARGB32(), 0xFF0D9488);
    expect(tokens.reading.toARGB32(), 0xFFD97706);
    expect(tokens.correct.toARGB32(), 0xFF16A34A);
    expect(tokens.wrong.toARGB32(), 0xFFDC2626);
  });

  test('anonymous auth users are treated as signed out', () async {
    Future<User?> firstUser(User? emitted) async {
      final container = ProviderContainer(
        overrides: [
          firebaseAuthProvider.overrideWith(
            (ref) => _FakeFirebaseAuth(Stream.value(emitted)),
          ),
        ],
      );
      addTearDown(container.dispose);
      final sub = container.listen(authStateProvider, (_, _) {});
      addTearDown(sub.close);
      return container.read(authStateProvider.future);
    }

    final user = _FakeUser(isAnonymous: false);
    expect(await firstUser(user), same(user));
    expect(await firstUser(_FakeUser(isAnonymous: true)), isNull);
    expect(await firstUser(null), isNull);
  });

  testWidgets('login screen does not offer anonymous sign-in', (t) async {
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWith((ref) => _FakeAuthRepository()),
        ],
        child: MaterialApp(
          theme: AppTheme.learnerLight(),
          home: const LoginScreen(),
        ),
      ),
    );
    await t.pumpAndSettle();

    expect(find.text('Tiếp tục với Google'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Tiếp tục ẩn danh'), findsNothing);
  });
}
