import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/firebase/providers.dart';
import 'core/firebase/user_repository.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const ProviderScope(child: ToeicApp()));
}

class ToeicApp extends ConsumerWidget {
  const ToeicApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Create the user doc once per sign-in.
    ref.listen(authStateProvider, (_, next) {
      final user = next.value;
      if (user != null) {
        UserRepository(ref.read(firestoreProvider)).ensureUserDoc(user);
      }
    });

    return MaterialApp.router(
      title: 'TOEIC Practice',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
