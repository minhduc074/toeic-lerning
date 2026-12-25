import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/firebase/emulator_config.dart';
import 'core/firebase/group_repository.dart';
import 'core/firebase/providers.dart';
import 'core/firebase/user_repository.dart';
import 'core/offline/connectivity.dart';
import 'core/offline/offline_pack_repository.dart';
import 'core/offline/offline_pack_store_factory.dart';
import 'core/offline/offline_providers.dart';
import 'core/offline/user_snapshot.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_mode_controller.dart';
import 'features/practice/landscape_mode.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await configureFirebaseEmulators();
  // Web: keep Firestore cache in IndexedDB (DESIGN §8.4); Android has it on.
  if (kIsWeb) {
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
    );
  }
  final landscapeMode = await readSavedLandscapeMode();
  final themeMode = await readSavedThemeMode();

  final groupRepository = GroupRepository(
    FirebaseFirestore.instance,
    FirebaseStorage.instance,
  );
  final offlineRepository = OfflinePackRepository(
    store: createOfflinePackStore(),
    source: GroupRepositoryOfflineSource(groupRepository),
  );
  try {
    await offlineRepository.init();
  } catch (error) {
    debugPrint('offline pack init failed: $error');
  }

  runApp(
    ProviderScope(
      overrides: [
        landscapeModeProvider.overrideWith(
          () => LandscapeModeController(initial: landscapeMode),
        ),
        themeModeProvider.overrideWith(
          () => ThemeModeController(initial: themeMode),
        ),
        groupRepositoryProvider.overrideWithValue(groupRepository),
        offlinePackRepositoryProvider.overrideWithValue(offlineRepository),
      ],
      child: const ToeicApp(),
    ),
  );
}

class ToeicApp extends ConsumerStatefulWidget {
  const ToeicApp({super.key});

  @override
  ConsumerState<ToeicApp> createState() => _ToeicAppState();
}

class _ToeicAppState extends ConsumerState<ToeicApp> {
  AppLifecycleListener? _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => unawaited(_flushPending()),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_flushPending());
    });
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    super.dispose();
  }

  Future<void> _flushPending() async {
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return;
    try {
      await ref.read(offlineSyncServiceProvider).flush(uid);
      if (mounted) ref.invalidate(pendingResultsProvider);
    } catch (error) {
      debugPrint('offline sync skipped: $error');
    }
  }

  Future<void> _ensureUser(User user) async {
    try {
      await UserRepository(ref.read(firestoreProvider)).ensureUserDoc(user);
    } catch (error) {
      debugPrint('ensureUserDoc skipped: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    // Create the user doc once per sign-in.
    ref.listen(authStateProvider, (_, next) {
      final user = next.value;
      if (user != null) {
        unawaited(_ensureUser(user));
        unawaited(_flushPending());
      }
    });
    ref.listen(onlineProvider, (_, next) {
      if (next.value == true) unawaited(_flushPending());
    });
    ref.listen(appUserProvider, (_, next) {
      final user = next.value;
      if (user != null) unawaited(LocalUserSnapshotStore().save(user));
    });

    return MaterialApp.router(
      title: 'TOEIC Practice',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.learnerLight(),
      darkTheme: AppTheme.learnerDark(),
      themeMode: ref.watch(themeModeProvider),
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) {
        final dark = Theme.of(context).brightness == Brightness.dark;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarDividerColor: Colors.transparent,
            statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
            systemNavigationBarIconBrightness: dark
                ? Brightness.light
                : Brightness.dark,
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
