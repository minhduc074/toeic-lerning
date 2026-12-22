import '../firebase/progress_repository.dart';
import '../models/practice_session.dart';
import 'offline_progress.dart';

/// Server-first progress reads with a local snapshot fallback for offline use.
class OfflineProgressService {
  OfflineProgressService({
    required ProgressRepository remote,
    required LocalProgressStore local,
    Future<bool> Function()? isOnline,
  }) : _remote = remote,
       _local = local,
       _isOnline = isOnline ?? _alwaysOnline;

  final ProgressRepository _remote;
  final LocalProgressStore _local;
  final Future<bool> Function() _isOnline;

  static Future<bool> _alwaysOnline() async => true;

  Future<PartProgress> get(String uid, int part) async {
    if (await _isOnline()) {
      try {
        final progress = await _remote.get(uid, part);
        await _local.save(uid, part, progress);
        return progress;
      } catch (_) {
        // Fall through to the local snapshot when the server is unreachable.
      }
    }
    return await _local.load(uid, part) ?? const PartProgress();
  }
}
