import 'audio_media_store.dart';
import 'audio_media_store_stub.dart'
    if (dart.library.io) 'audio_media_store_io.dart'
    if (dart.library.js_interop) 'audio_media_store_web.dart';

AudioMediaStore createAudioMediaStore() => AudioMediaStoreImpl();
