import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import '../models/exam.dart';
import 'offline_pack.dart';

/// Web offline packs are encrypted at rest with AES-256-GCM. The key is
/// derived from this build-time secret plus the pack key. This is obfuscation
/// of the cached file (the answers are already shipped to the client), not a
/// security boundary.
const String _packSecret =
    'toeic-offline-pack-v1:7d3f0c9a2e5b48d1a6c4f8e2b9d70a13'
    ':c5e1b7f39a2d4c68e0b5f1a7d3c9e624';

/// 32-byte AES-256 key for one pack.
Uint8List offlinePackKeyBytes(OfflinePackKey key) {
  final digest = sha256.convert(
    utf8.encode('$_packSecret|${key.testId}|${key.section.name}'),
  );
  return Uint8List.fromList(digest.bytes);
}

String offlinePackKeyId(OfflinePackKey key) => key.id;

OfflinePackKey? offlinePackKeyFromId(String? id) {
  if (id == null) return null;
  final split = id.lastIndexOf(':');
  if (split <= 0 || split >= id.length - 1) return null;
  final section = ExamSection.values.asNameMap()[id.substring(split + 1)];
  if (section == null) return null;
  return OfflinePackKey(id.substring(0, split), section);
}
