import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../firebase/providers.dart';
import '../models/app_user.dart';
import 'connectivity.dart';
import 'offline_content_repository.dart';
import 'offline_pack.dart';
import 'offline_pack_repository.dart';
import 'offline_pack_store_stub.dart';
import 'offline_progress.dart';
import 'offline_progress_service.dart';
import 'offline_sync.dart';

/// Overridden in `main()` with the platform store + Firebase source. The
/// default is an empty in-memory store so widget tests need no plugins.
final offlinePackRepositoryProvider = Provider<OfflinePackRepository>((ref) {
  final repository = OfflinePackRepository(store: OfflinePackStoreImpl());
  ref.onDispose(repository.dispose);
  return repository;
});

final offlinePackChangesProvider = StreamProvider<void>((ref) {
  final repository = ref.watch(offlinePackRepositoryProvider);
  return repository.changes;
});

final installedOfflinePacksProvider = Provider<List<OfflinePackData>>((ref) {
  ref.watch(offlinePackChangesProvider);
  return ref.watch(offlinePackRepositoryProvider).installedPacks;
});

final contentRepositoryProvider = Provider<ContentRepository>((ref) {
  return ContentRepository(
    groups: ref.watch(groupRepositoryProvider),
    packs: ref.watch(offlinePackRepositoryProvider),
    isOnline: () => ref.read(networkStatusProvider).check(),
  );
});

/// Published content version used to mark downloaded packs as outdated.
/// Null while offline (installed packs stay usable).
final offlineContentVersionProvider = FutureProvider<int?>((ref) async {
  final online = ref.watch(onlineProvider).value ?? true;
  if (!online) return null;
  return ref.watch(contentRepositoryProvider).currentContentVersion();
});

final localProgressStoreProvider = Provider<LocalProgressStore>(
  (ref) => LocalProgressStore(),
);

final offlineProgressServiceProvider = Provider<OfflineProgressService>((ref) {
  return OfflineProgressService(
    remote: ref.watch(progressRepositoryProvider),
    local: ref.watch(localProgressStoreProvider),
    isOnline: () => ref.read(networkStatusProvider).check(),
  );
});

final pendingResultStoreProvider = Provider<PendingResultStore>(
  (ref) => PendingResultStore(),
);

final offlineSyncServiceProvider = Provider<OfflineSyncService>((ref) {
  return OfflineSyncService(
    progress: ref.watch(progressRepositoryProvider),
    leaderboard: ref.watch(leaderboardRepositoryProvider),
    questionStats: ref.watch(questionStatsRepositoryProvider),
    store: ref.watch(pendingResultStoreProvider),
    isOnline: () => ref.read(networkStatusProvider).check(),
  );
});

/// Bumped whenever a practice session is finished locally or remotely. Home
/// statistics/history providers use this to refetch without waiting for app
/// restart or account re-authentication.
final sessionCompletionVersionProvider =
    NotifierProvider<SessionCompletionVersion, int>(
      SessionCompletionVersion.new,
    );

class SessionCompletionVersion extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

/// Queued offline results of the signed-in user (empty when signed out).
final pendingResultsProvider = FutureProvider<List<PendingResult>>((ref) async {
  final uid = ref.watch(authStateProvider.select((a) => a.value?.uid));
  if (uid == null) return const [];
  try {
    return await ref.watch(pendingResultStoreProvider).load(uid);
  } catch (_) {
    return const [];
  }
});

/// User doc with queued offline sessions overlaid on the stats, so Home
/// reflects offline practice before the outbox is synced.
final effectiveAppUserProvider = Provider<AsyncValue<AppUser?>>((ref) {
  final base = ref.watch(appUserProvider);
  final pending =
      ref.watch(pendingResultsProvider).value ?? const <PendingResult>[];
  return base.whenData(
    (user) => user == null || pending.isEmpty
        ? user
        : applyPendingResults(user, pending),
  );
});
