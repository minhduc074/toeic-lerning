import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/models/exam.dart';
import '../../core/models/practice_session.dart';
import '../../core/models/study_group.dart';

/// In-progress session snapshot kept on the device, so leaving the app or
/// reloading the web page can resume (DESIGN §6 step 7). Groups are
/// re-fetched by id (Firestore cache makes that cheap).
class PendingSession {
  const PendingSession({
    required this.uid,
    required this.part,
    required this.mode,
    required this.source,
    required this.groupIds,
    required this.groupIndex,
    required this.answers,
    required this.sessionId,
    required this.elapsedSec,
    required this.resetSeen,
    this.section,
    this.testId,
    this.qStart,
    this.qEnd,
    this.studyGroupId,
    this.roundId,
    this.groupAudioRole,
    this.groupAutoAdvance = true,
    this.audioGroupIndex = 0,
    this.audioPositionMs = 0,
    this.audioCompleted = false,
  });

  final String uid;
  final int part;
  final SessionMode mode;
  final SessionSource source;
  final List<String> groupIds;
  final int groupIndex;
  final Map<String, String> answers;
  final String sessionId;
  final int elapsedSec;
  final bool resetSeen;
  final ExamSection? section;
  final String? testId;
  final int? qStart;
  final int? qEnd;
  final String? studyGroupId;
  final String? roundId;
  final AudioRole? groupAudioRole;
  final bool groupAutoAdvance;
  final int audioGroupIndex;
  final int audioPositionMs;
  final bool audioCompleted;

  Map<String, Object?> toJson() => {
    'uid': uid,
    'part': part,
    'mode': mode.name,
    'source': source.name,
    'groupIds': groupIds,
    'groupIndex': groupIndex,
    'answers': answers,
    'sessionId': sessionId,
    'elapsedSec': elapsedSec,
    'resetSeen': resetSeen,
    'section': section?.name,
    'testId': testId,
    'qStart': qStart,
    'qEnd': qEnd,
    'studyGroupId': studyGroupId,
    'roundId': roundId,
    'groupAudioRole': groupAudioRole?.name,
    'groupAutoAdvance': groupAutoAdvance,
    'audioGroupIndex': audioGroupIndex,
    'audioPositionMs': audioPositionMs,
    'audioCompleted': audioCompleted,
  };

  factory PendingSession.fromJson(Map<String, dynamic> j) => PendingSession(
    uid: j['uid'] as String,
    part: j['part'] as int,
    mode: SessionMode.values.byName(j['mode'] as String),
    source: SessionSource.values.byName(j['source'] as String),
    groupIds: (j['groupIds'] as List).cast<String>(),
    groupIndex: j['groupIndex'] as int,
    answers: (j['answers'] as Map).cast<String, String>(),
    sessionId: j['sessionId'] as String,
    elapsedSec: j['elapsedSec'] as int,
    resetSeen: j['resetSeen'] as bool,
    section: j['section'] == null
        ? null
        : ExamSection.values.byName(j['section'] as String),
    testId: j['testId'] as String?,
    qStart: j['qStart'] as int?,
    qEnd: j['qEnd'] as int?,
    studyGroupId: j['studyGroupId'] as String?,
    roundId: j['roundId'] as String?,
    groupAudioRole: j['groupAudioRole'] == null
        ? null
        : AudioRole.values.byName(j['groupAudioRole'] as String),
    groupAutoAdvance: j['groupAutoAdvance'] as bool? ?? true,
    audioGroupIndex: j['audioGroupIndex'] as int? ?? 0,
    audioPositionMs: j['audioPositionMs'] as int? ?? 0,
    audioCompleted: j['audioCompleted'] as bool? ?? false,
  );
}

class SessionStore {
  static const _key = 'pendingSession.v1';

  static Future<PendingSession?> load(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return null;
    try {
      final p = PendingSession.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
      return p.uid == uid ? p : null;
    } catch (_) {
      await prefs.remove(_key); // stale format
      return null;
    }
  }

  static Future<void> save(PendingSession s) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(s.toJson()));
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
