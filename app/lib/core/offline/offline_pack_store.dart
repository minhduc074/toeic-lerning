import 'dart:typed_data';

import 'offline_pack.dart';

/// Incrementally writes one pack. Nothing becomes visible until [commit];
/// [abort] discards all partial data.
abstract interface class OfflinePackWriter {
  List<OfflineMediaRef> get media;

  Future<void> addMedia(String storagePath, Uint8List bytes);

  Future<void> commit(OfflinePackData pack);

  Future<void> abort();
}

/// Platform persistence for downloaded offline packs.
abstract interface class OfflinePackStore {
  /// Loads installed packs and prepares media lookup. Cleans partial writes.
  Future<List<OfflinePackData>> init();

  Future<OfflinePackWriter> beginWrite(OfflinePackKey key);

  Future<void> deletePack(OfflinePackKey key);

  Future<Uint8List?> readMediaBytes(String storagePath);

  Future<String?> mediaUri(String storagePath);

  /// Drops decrypted media / Blob URLs kept in memory for a practice session.
  void releaseMediaCache();

  Future<int> totalBytes();
}
