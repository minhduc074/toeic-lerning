import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../models/exam.dart';
import '../models/question_group.dart';

/// On-disk / IndexedDB format for downloaded offline exam packs.
const int offlinePackFormatVersion = 1;

/// Identifies one downloaded exam section (`T01` + listening/reading).
class OfflinePackKey {
  const OfflinePackKey(this.testId, this.section);

  final String testId;
  final ExamSection section;

  String get id => '$testId:${section.name}';

  @override
  bool operator ==(Object other) =>
      other is OfflinePackKey &&
      other.testId == testId &&
      other.section == section;

  @override
  int get hashCode => Object.hash(testId, section);

  @override
  String toString() => 'OfflinePackKey($id)';
}

class OfflinePackException implements Exception {
  const OfflinePackException(this.message);

  final String message;

  @override
  String toString() => message;
}

class OfflineDownloadCancelled implements Exception {
  const OfflineDownloadCancelled();
}

/// One media object referenced by a pack. [sha256] is the hash of the Storage
/// path and doubles as the file name on disk. [offset]/[length] locate the
/// encrypted entry inside the web pack blob.
class OfflineMediaRef {
  const OfflineMediaRef({
    required this.path,
    required this.sha256,
    required this.size,
    required this.contentType,
    this.offset,
    this.length,
  });

  final String path;
  final String sha256;
  final int size;
  final String contentType;
  final int? offset;
  final int? length;

  Map<String, Object?> toJson() => {
    'path': path,
    'sha256': sha256,
    'size': size,
    'contentType': contentType,
    if (offset != null) 'offset': offset,
    if (length != null) 'length': length,
  };

  factory OfflineMediaRef.fromJson(Map<String, dynamic> json) =>
      OfflineMediaRef(
        path: json['path'] as String,
        sha256: json['sha256'] as String,
        size: (json['size'] as num?)?.toInt() ?? 0,
        contentType: json['contentType'] as String? ?? 'application/octet-stream',
        offset: (json['offset'] as num?)?.toInt(),
        length: (json['length'] as num?)?.toInt(),
      );

  OfflineMediaRef copyWith({int? offset, int? length}) => OfflineMediaRef(
    path: path,
    sha256: sha256,
    size: size,
    contentType: contentType,
    offset: offset ?? this.offset,
    length: length ?? this.length,
  );
}

class OfflinePackMeta {
  const OfflinePackMeta({
    required this.testId,
    required this.section,
    required this.contentVersion,
    required this.downloadedAt,
    required this.sizeBytes,
    required this.groupCount,
    required this.questionCount,
  });

  final String testId;
  final ExamSection section;
  final int contentVersion;
  final DateTime downloadedAt;
  final int sizeBytes;
  final int groupCount;
  final int questionCount;

  OfflinePackKey get key => OfflinePackKey(testId, section);

  Map<String, Object?> toJson() => {
    'testId': testId,
    'section': section.name,
    'contentVersion': contentVersion,
    'downloadedAt': downloadedAt.toIso8601String(),
    'sizeBytes': sizeBytes,
    'groupCount': groupCount,
    'questionCount': questionCount,
  };

  factory OfflinePackMeta.fromJson(Map<String, dynamic> json) =>
      OfflinePackMeta(
        testId: json['testId'] as String,
        section:
            ExamSection.values.asNameMap()[json['section']] ??
            ExamSection.listening,
        contentVersion: (json['contentVersion'] as num?)?.toInt() ?? 0,
        downloadedAt:
            DateTime.tryParse(json['downloadedAt'] as String? ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0),
        sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
        groupCount: (json['groupCount'] as num?)?.toInt() ?? 0,
        questionCount: (json['questionCount'] as num?)?.toInt() ?? 0,
      );
}

class OfflinePackData {
  const OfflinePackData({
    required this.meta,
    required this.groups,
    required this.media,
  });

  final OfflinePackMeta meta;
  final List<QuestionGroup> groups;
  final List<OfflineMediaRef> media;

  OfflinePackKey get key => meta.key;

  Map<String, dynamic> toManifestJson() => {
    'formatVersion': offlinePackFormatVersion,
    'meta': meta.toJson(),
    'groups': [for (final g in groups) offlineGroupJson(g)],
    'media': [for (final m in media) m.toJson()],
  };

  factory OfflinePackData.fromManifestJson(Map<String, dynamic> json) {
    final version = (json['formatVersion'] as num?)?.toInt() ?? 0;
    if (version != offlinePackFormatVersion) {
      throw FormatException('Unsupported offline pack format: $version');
    }
    final meta = OfflinePackMeta.fromJson(
      (json['meta'] as Map).cast<String, dynamic>(),
    );
    final groups = [
      for (final raw in (json['groups'] as List? ?? const []))
        QuestionGroup.fromJson((raw as Map).cast<String, dynamic>()),
    ];
    final media = [
      for (final raw in (json['media'] as List? ?? const []))
        OfflineMediaRef.fromJson((raw as Map).cast<String, dynamic>()),
    ];
    return OfflinePackData(meta: meta, groups: groups, media: media);
  }
}

/// Strips non-learner fields and unreviewed explanations before storing a
/// group in an offline pack.
Map<String, dynamic> offlineGroupJson(QuestionGroup g) {
  final reviewed = g.explanationStatus == ExplanationStatus.reviewed;
  return {
    'id': g.id,
    'part': g.part,
    if (g.audioPath != null) 'audioPath': g.audioPath,
    'imagePaths': g.imagePaths,
    'passages': [for (final p in g.passages) p.toJson()],
    if (g.transcript != null) 'transcript': g.transcript,
    if (g.transcriptVi != null) 'transcriptVi': g.transcriptVi,
    'explanationStatus': g.explanationStatus.name,
    'questions': [
      for (final q in g.questions)
        {
          'no': q.no,
          'prompt': q.prompt,
          'options': [for (final o in q.options) o.toJson()],
          'answer': q.answer,
          if (reviewed && q.explanation != null) 'explanation': q.explanation,
          if (reviewed && q.explanationVi != null)
            'explanationVi': q.explanationVi,
          if (reviewed && q.vocab.isNotEmpty)
            'vocab': [for (final v in q.vocab) v.toJson()],
          'tags': q.tags,
        },
    ],
    if (g.source != null) 'source': g.source!.toJson(),
    'difficulty': g.difficulty,
  };
}

String offlineMediaHash(String storagePath) =>
    sha256.convert(utf8.encode(storagePath)).toString();

String offlineContentTypeFor(String storagePath) {
  final lower = storagePath.toLowerCase();
  if (lower.endsWith('.mp3')) return 'audio/mpeg';
  if (lower.endsWith('.png')) return 'image/png';
  if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
  if (lower.endsWith('.webp')) return 'image/webp';
  return 'application/octet-stream';
}

String offlineMediaExtension(String storagePath) {
  final lower = storagePath.toLowerCase();
  final dot = lower.lastIndexOf('.');
  if (dot >= 0 && dot < lower.length - 1) {
    final ext = lower.substring(dot + 1);
    if (RegExp(r'^[a-z0-9]{1,5}$').hasMatch(ext)) return ext;
  }
  return switch (offlineContentTypeFor(storagePath)) {
    'audio/mpeg' => 'mp3',
    'image/png' => 'png',
    'image/jpeg' => 'jpg',
    'image/webp' => 'webp',
    _ => 'bin',
  };
}

String offlineMediaFileName(OfflineMediaRef ref) =>
    '${ref.sha256}.${offlineMediaExtension(ref.path)}';
