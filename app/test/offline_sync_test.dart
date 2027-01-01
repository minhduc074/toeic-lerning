import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:toeic_app/core/firebase/leaderboard_repository.dart';
import 'package:toeic_app/core/firebase/progress_repository.dart';
import 'package:toeic_app/core/firebase/question_stats_repository.dart';
import 'package:toeic_app/core/models/app_user.dart';
import 'package:toeic_app/core/models/leaderboard.dart';
import 'package:toeic_app/core/models/practice_session.dart';
import 'package:toeic_app/core/models/question_stats.dart';
import 'package:toeic_app/core/offline/offline_progress.dart';
import 'package:toeic_app/core/offline/offline_progress_service.dart';
import 'package:toeic_app/core/offline/offline_sync.dart';

class _FakeProgress extends Fake implements ProgressRepository {
  _FakeProgress({this.failGet = false, this.failSave = false});

  bool failGet;
  bool failSave;
  int saveCalls = 0;
  final savedIds = <String>[];
  PartProgress progress = const PartProgress(seenGroupIds: {'remote'});

  @override
  Future<PartProgress> get(String uid, int part) async {
    if (failGet) throw StateError('offline');
    return progress;
  }

  @override
  Future<void> saveSession({
    required String uid,
    required PracticeSession session,
    required Map<int, PartOutcome> outcomes,
    required bool resetSeen,
    DateTime? now,
  }) async {
    if (failSave) throw StateError('offline');
    saveCalls++;
    savedIds.add(session.id);
  }
}

class _FakeLeaderboard extends Fake implements LeaderboardRepository {
  int calls = 0;
  final boards = <String>[];

  @override
  Future<void> submit({
    required String uid,
    required String board,
    required LeaderboardEntry entry,
  }) async {
    calls++;
    boards.add(board);
  }
}

class _FakeStats extends Fake implements QuestionStatsRepository {
  int calls = 0;
  final keys = <String>[];

  @override
  Future<void> record({
    required String uid,
    required List<FirstAttempt> attempts,
  }) async {
    calls++;
    keys.addAll(attempts.map((attempt) => attempt.key));
  }
}

PendingResult _pending(
  String id, {
  int correct = 1,
  int total = 100,
  bool withLeaderboard = true,
  DateTime? createdAt,
}) {
  final at = createdAt ?? DateTime.utc(2026, 12, 22, 10, 1);
  return PendingResult(
    id: id,
    createdAt: at,
    session: PracticeSession(
      id: id,
      part: 1,
      mode: SessionMode.test,
      source: SessionSource.exam,
      section: 'listening',
      testId: 'T01',
      parts: const [1],
      groupIds: const ['g1'],
      answers: const {'g1#1': 'A'},
      correct: correct,
      total: total,
      durationSec: 30,
      startedAt: at.subtract(const Duration(minutes: 1)),
      finishedAt: at,
    ),
    outcomes: {
      1: PartOutcome(
        groupIds: const ['g1'],
        correct: correct,
        total: total,
        wrongQuestionKeys: const {'g1#2'},
        correctQuestionKeys: const {'g1#1'},
        attemptedGroupIds: const {'g1'},
      ),
    },
    resetSeen: false,
    leaderboard: withLeaderboard
        ? LeaderboardEntry(
            uid: 'u1',
            correct: correct,
            total: total,
            durationSec: 30,
            sessionId: id,
            displayName: 'An',
            anonymous: false,
          )
        : null,
    attempts: const [FirstAttempt(key: 'g1#1', correct: true)],
  );
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('pending result JSON roundtrip keeps session, outcomes and extras', () {
    final original = _pending('s1', createdAt: DateTime.utc(2026, 12, 22, 10));
    final restored = PendingResult.fromJson(
      (jsonDecode(jsonEncode(original.toJson())) as Map)
          .cast<String, dynamic>(),
    );

    expect(restored.id, 's1');
    expect(restored.createdAt, DateTime.utc(2026, 12, 22, 10));
    expect(restored.session.id, 's1');
    expect(restored.session.testId, 'T01');
    expect(restored.session.startedAt, DateTime.utc(2026, 12, 22, 9, 59));
    expect(restored.session.finishedAt, DateTime.utc(2026, 12, 22, 10));
    expect(restored.outcomes[1]!.total, 100);
    expect(restored.outcomes[1]!.wrongQuestionKeys, {'g1#2'});
    expect(restored.outcomes[1]!.correctQuestionKeys, {'g1#1'});
    expect(restored.outcomes[1]!.attemptedGroupIds, {'g1'});
    expect(restored.leaderboard?.sessionId, 's1');
    expect(restored.attempts.single.key, 'g1#1');
  });

  test('legacy pending result JSON without attempted ids decodes as empty', () {
    final raw = (jsonDecode(jsonEncode(_pending('legacy').toJson())) as Map)
        .cast<String, dynamic>();
    ((raw['outcomes'] as Map)['1'] as Map).remove('attemptedGroupIds');

    final restored = PendingResult.fromJson(raw);

    expect(restored.outcomes[1]!.attemptedGroupIds, isEmpty);
    expect(restored.outcomes[1]!.correctQuestionKeys, {'g1#1'});
  });

  test('applyPartOutcome mirrors server progress rules', () {
    const outcome = PartOutcome(
      groupIds: ['g1', 'g2'],
      correct: 1,
      total: 2,
      wrongQuestionKeys: {'g1#1', 'g2#1'},
      correctQuestionKeys: {'g1#2'},
      attemptedGroupIds: {'g1', 'g2'},
    );
    final updated = applyPartOutcome(
      const PartProgress(
        seenGroupIds: {'old'},
        attemptedGroupIds: {'legacy'},
        wrongQuestionKeys: {'g1#2', 'old#1'},
        cycle: 2,
      ),
      outcome,
      resetSeen: true,
      singlePart: true,
    );
    expect(updated.seenGroupIds, {'g1', 'g2'});
    expect(updated.attemptedGroupIds, {'legacy', 'g1', 'g2'});
    expect(updated.wrongQuestionKeys, {'g1#1', 'g2#1', 'old#1'});
    expect(updated.cycle, 3);

    final multiPart = applyPartOutcome(
      const PartProgress(seenGroupIds: {'old'}, cycle: 2),
      outcome,
      resetSeen: true,
      singlePart: false,
    );
    expect(multiPart.seenGroupIds, {'old', 'g1', 'g2'});
    expect(multiPart.cycle, 2);
  });

  test('progress service falls back to local snapshot when offline', () async {
    final local = LocalProgressStore();
    await local.save('u1', 3, const PartProgress(seenGroupIds: {'local'}));
    final remote = _FakeProgress(failGet: true);
    final offlineService = OfflineProgressService(
      remote: remote,
      local: local,
      isOnline: () async => true,
    );
    expect((await offlineService.get('u1', 3)).seenGroupIds, {'local'});

    remote.failGet = false;
    final online = await offlineService.get('u1', 3);
    expect(online.seenGroupIds, {'remote'});
    expect((await local.load('u1', 3))!.seenGroupIds, {'remote'});
  });

  test('pending result store adds, lists and removes items', () async {
    final store = PendingResultStore();
    await store.add('u1', _pending('s1'));
    await store.add('u1', _pending('s2'));
    await store.add('u1', _pending('s1')); // replaces, no duplicate
    expect(await store.count('u1'), 2);
    expect((await store.load('u1')).map((item) => item.id).toSet(), {
      's1',
      's2',
    });
    await store.remove('u1', 's1');
    expect(await store.count('u1'), 1);
    expect(await store.count('u2'), 0);
  });

  test('sync service flushes queued sessions and removes them', () async {
    final store = PendingResultStore();
    await store.add('u1', _pending('s1'));
    await store.add('u1', _pending('s2'));
    final progress = _FakeProgress();
    final leaderboard = _FakeLeaderboard();
    final stats = _FakeStats();
    var online = false;
    final service = OfflineSyncService(
      progress: progress,
      leaderboard: leaderboard,
      questionStats: stats,
      store: store,
      isOnline: () async => online,
    );

    await service.flush('u1');
    expect(progress.saveCalls, 0);
    expect(await store.count('u1'), 2);

    online = true;
    await service.flush('u1');
    expect(progress.savedIds, ['s1', 's2']);
    expect(leaderboard.calls, 2);
    expect(leaderboard.boards, ['T01_listening', 'T01_listening']);
    expect(stats.calls, 2);
    expect(stats.keys, ['g1#1', 'g1#1']);
    expect(await store.count('u1'), 0);
  });

  test('sync service keeps items when saving is still failing', () async {
    final store = PendingResultStore();
    await store.add('u1', _pending('s1'));
    await store.add('u1', _pending('s2'));
    final progress = _FakeProgress(failSave: true);
    final service = OfflineSyncService(
      progress: progress,
      leaderboard: _FakeLeaderboard(),
      questionStats: _FakeStats(),
      store: store,
      isOnline: () async => true,
    );

    await service.flush('u1');
    expect(await store.count('u1'), 2);

    progress.failSave = false;
    await service.flush('u1');
    expect(progress.savedIds, ['s1', 's2']);
    expect(await store.count('u1'), 0);
  });

  test('pending results are overlaid on the cached user stats', () {
    final now = DateTime.utc(2026, 12, 22, 12);
    final user = AppUser(
      uid: 'u1',
      displayName: 'An',
      stats: UserStats(
        byPart: const {'1': PartStats(answered: 10, correct: 5, wrong: 2)},
        streak: 1,
        lastActiveDate: '2026-12-21',
        today: DayStats(date: '2026-12-21', answered: 10, correct: 5),
      ),
    );
    final pending = _pending(
      's1',
      correct: 1,
      total: 1,
      createdAt: DateTime.utc(2026, 12, 22, 10),
    );
    final effective = applyPendingResults(user, [pending], now: now);
    expect(effective.stats.byPart['1']!.answered, 11);
    expect(effective.stats.byPart['1']!.correct, 6);
    expect(effective.stats.lastActiveDate, '2026-12-22');
    expect(effective.stats.streak, 2);
    expect(effective.stats.today!.date, '2026-12-22');
    expect(effective.stats.today!.answered, 1);
    expect(effective.stats.today!.correct, 1);
  });
}
