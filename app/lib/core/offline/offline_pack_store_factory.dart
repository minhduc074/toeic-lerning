import 'offline_pack_store.dart';
import 'offline_pack_store_stub.dart'
    if (dart.library.io) 'offline_pack_store_io.dart'
    if (dart.library.js_interop) 'offline_pack_store_web.dart';

OfflinePackStore createOfflinePackStore() => OfflinePackStoreImpl();
