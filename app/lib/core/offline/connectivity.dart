import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

bool connectivityHasNetwork(List<ConnectivityResult> results) =>
    results.any((result) => result != ConnectivityResult.none);

/// Thin wrapper around connectivity_plus that never throws (plugin missing in
/// widget tests → treated as online).
class NetworkStatus {
  NetworkStatus({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  Future<bool> check() async {
    try {
      return connectivityHasNetwork(await _connectivity.checkConnectivity());
    } catch (_) {
      return true;
    }
  }

  Stream<bool> get changes {
    try {
      return _connectivity.onConnectivityChanged
          .map(connectivityHasNetwork)
          .distinct()
          .handleError((Object _) {});
    } catch (_) {
      return const Stream<bool>.empty();
    }
  }
}

final networkStatusProvider = Provider<NetworkStatus>(
  (ref) => NetworkStatus(),
);

/// true = online. Optimistic until the platform reports no connectivity.
final onlineProvider = StreamProvider<bool>((ref) async* {
  final status = ref.watch(networkStatusProvider);
  yield await status.check();
  yield* status.changes;
});
