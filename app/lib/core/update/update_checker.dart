import 'dart:io' show Platform;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../firebase/providers.dart';

/// Release page is a stable redirect to the newest GitHub release, so
/// Firestore only needs one field: `meta/appConfig.latestAndroidVersion`.
const kReleaseUrl =
    'https://github.com/minhduc074/toeic-lerning/releases/latest';

({int major, int minor, int patch, int build})? parseVersion(String? raw) {
  if (raw == null) return null;
  final m = RegExp(r'^(\d+)\.(\d+)\.(\d+)(?:\+(\d+))?$').firstMatch(raw.trim());
  if (m == null) return null;
  return (
    major: int.parse(m.group(1)!),
    minor: int.parse(m.group(2)!),
    patch: int.parse(m.group(3)!),
    build: int.tryParse(m.group(4) ?? '') ?? 0,
  );
}

/// True when [remote] is strictly newer than [local]: semantic version
/// first, build number as tie-breaker.
bool isNewer(
  ({int major, int minor, int patch, int build}) remote,
  ({int major, int minor, int patch, int build}) local,
) {
  for (final pair in [
    (remote.major, local.major),
    (remote.minor, local.minor),
    (remote.patch, local.patch),
    (remote.build, local.build),
  ]) {
    if (pair.$1 != pair.$2) return pair.$1 > pair.$2;
  }
  return false;
}

class AndroidUpdateChecker {
  static bool _shownThisProcess = false;

  /// Read `meta/appConfig` once per process and, when the running Android APK
  /// is older than `latestAndroidVersion`, show a dismissible dialog linking
  /// to the GitHub release.  No-op on web/iOS, offline or malformed config.
  static Future<void> promptIfNeeded(BuildContext context, WidgetRef ref) async {
    if (_shownThisProcess || kIsWeb) return;
    try {
      if (!Platform.isAndroid) return;
    } catch (_) {
      return; // dart:io Platform throws on web
    }
    _shownThisProcess = true;
    try {
      final snap = await ref
          .read(firestoreProvider)
          .doc('meta/appConfig')
          .get()
          .timeout(const Duration(seconds: 8));
      final latest = parseVersion(
        snap.data()?['latestAndroidVersion'] as String?,
      );
      if (latest == null || !context.mounted) return;
      final info = await PackageInfo.fromPlatform();
      final local = parseVersion('${info.version}+${info.buildNumber}');
      if (local == null || !isNewer(latest, local) || !context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Có bản cập nhật mới'),
          content: Text(
            'Bản mới nhất: ${snap.data()!['latestAndroidVersion']}\n'
            'Bản đang dùng: ${info.version}+${info.buildNumber}\n\n'
            'Tải APK mới trên GitHub rồi cài đè lên bản hiện tại.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Để sau'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                launchUrl(
                  Uri.parse(kReleaseUrl),
                  mode: LaunchMode.externalApplication,
                );
              },
              child: const Text('Tải trên GitHub'),
            ),
          ],
        ),
      );
    } catch (e) {
      debugPrint('update check skipped: $e');
    }
  }
}
