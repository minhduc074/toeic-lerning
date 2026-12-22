import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/firebase/providers.dart';
import 'core/firebase/emulator_config.dart';
import 'core/firebase/user_repository.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/practice/landscape_mode.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await configureFirebaseEmulators();
  // Web: keep Firestore cache in IndexedDB (DESIGN §8.4); Android has it on.
  if (kIsWeb) {
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
    );
  }
  final landscapeMode = await readSavedLandscapeMode();
  runApp(
    ProviderScope(
      overrides: [
        landscapeModeProvider.overrideWith(
          () => LandscapeModeController(initial: landscapeMode),
        ),
      ],
      child: const ToeicApp(),
    ),
  );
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
