import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

/// Connects to local Firebase emulators only when explicitly enabled.
/// Use `adb reverse tcp:8080 tcp:8080` and `adb reverse tcp:9099 tcp:9099`
/// before launching the Android emulator so both platforms use loopback.
Future<void> configureFirebaseEmulators() async {
  const enabled = bool.fromEnvironment('USE_FIREBASE_EMULATORS');
  if (!enabled) return;

  await FirebaseAuth.instance.useAuthEmulator('127.0.0.1', 9099);
  FirebaseFirestore.instance.useFirestoreEmulator('127.0.0.1', 8080);
  await FirebaseStorage.instance.useStorageEmulator('127.0.0.1', 9199);
}
