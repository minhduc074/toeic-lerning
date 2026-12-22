@TestOn('browser')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:toeic_app/core/models/exam.dart';
import 'package:toeic_app/core/models/question_group.dart';
import 'package:toeic_app/core/offline/offline_pack.dart';
import 'package:toeic_app/core/offline/offline_pack_store_web.dart';
import 'package:web/web.dart' as web;

Future<List<Uint8List>> _rawIndexAndData() async {
  final request = web.window.indexedDB.open('toeic_offline_v1');
  final dbCompleter = Completer<web.IDBDatabase>();
  request.onsuccess = ((web.Event _) {
    dbCompleter.complete(request.result as web.IDBDatabase);
  }).toJS;
  final db = await dbCompleter.future;
  final tx = db.transaction('packs'.toJS, 'readonly');
  final store = tx.objectStore('packs');
  final getAll = store.getAll();
  final completer = Completer<JSAny?>();
  getAll.onsuccess = ((web.Event _) {
    completer.complete(getAll.result);
  }).toJS;
  final raw = await completer.future;
  final out = <Uint8List>[];
  for (final value in (raw as JSArray<JSAny?>).toDart) {
    final record = value as JSObject;
    final indexCipher = record.getProperty<JSUint8Array?>('indexCipher'.toJS);
    if (indexCipher != null) out.add(indexCipher.toDart);
    final blob = record.getProperty<web.Blob?>('data'.toJS);
    if (blob != null) {
      final buffer = await blob.arrayBuffer().toDart;
      out.add(buffer.toDart.asUint8List());
    }
  }
  db.close();
  return out;
}

void main() {
  test('web store encrypts pack at rest and decrypts on demand', () async {
    final store = OfflinePackStoreImpl();
    expect(await store.init(), isEmpty);

    final plainAudio = Uint8List.fromList(
      utf8.encode('SECRET-AUDIO-PAYLOAD-0123456789-ABCDEFGHIJKLMNOPQRSTUVWXYZ'),
    );
    final plainImage = Uint8List.fromList(
      utf8.encode('SECRET-IMAGE-PAYLOAD-0123456789-ABCDEFGHIJKLMNOPQRSTUVWXYZ'),
    );
    final writer = await store.beginWrite(
      const OfflinePackKey('T01', ExamSection.listening),
    );
    await writer.addMedia('audio/t01/p3/q032-034.mp3', plainAudio);
    await writer.addMedia('images/t01/p3/q033-graphic-v1.png', plainImage);
    final pack = OfflinePackData(
      meta: OfflinePackMeta(
        testId: 'T01',
        section: ExamSection.listening,
        contentVersion: 5,
        downloadedAt: DateTime.utc(2026, 12, 22),
        sizeBytes: plainAudio.length + plainImage.length,
        groupCount: 1,
        questionCount: 3,
      ),
      groups: [
        QuestionGroup(
          id: 'T01-p3-q032',
          part: 3,
          audioPath: 'audio/t01/p3/q032-034.mp3',
          imagePaths: const ['images/t01/p3/q033-graphic-v1.png'],
          questions: const [Question(no: 32, answer: 'A')],
        ),
      ],
      media: writer.media,
    );
    await writer.commit(pack);

    expect(
      await store.readMediaBytes('audio/t01/p3/q032-034.mp3'),
      plainAudio,
    );
    expect(
      await store.readMediaBytes('images/t01/p3/q033-graphic-v1.png'),
      plainImage,
    );
    final uri = await store.mediaUri('audio/t01/p3/q032-034.mp3');
    expect(uri, startsWith('blob:'));
    expect(await store.totalBytes(), plainAudio.length + plainImage.length);

    final raw = await _rawIndexAndData();
    expect(raw, hasLength(2));
    for (final bytes in raw) {
      final asText = latin1.decode(bytes, allowInvalid: true);
      expect(asText, isNot(contains('SECRET-AUDIO-PAYLOAD')));
      expect(asText, isNot(contains('SECRET-IMAGE-PAYLOAD')));
      expect(asText, isNot(contains('audio/t01')));
      expect(asText, isNot(contains('T01-p3-q032')));
    }

    final reloaded = OfflinePackStoreImpl();
    final packs = await reloaded.init();
    expect(packs, hasLength(1));
    expect(packs.single.meta.contentVersion, 5);
    expect(packs.single.groups.single.id, 'T01-p3-q032');
    expect(
      await reloaded.readMediaBytes('images/t01/p3/q033-graphic-v1.png'),
      plainImage,
    );

    await reloaded.deletePack(
      const OfflinePackKey('T01', ExamSection.listening),
    );
    expect(await OfflinePackStoreImpl().init(), isEmpty);
  });
}
