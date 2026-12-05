import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

/// Firestore Timestamp <-> DateTime for json_serializable.
class TimestampConverter implements JsonConverter<DateTime?, Object?> {
  const TimestampConverter();

  @override
  DateTime? fromJson(Object? json) => json is Timestamp ? json.toDate() : null;

  @override
  Object? toJson(DateTime? date) =>
      date == null ? null : Timestamp.fromDate(date);
}

/// Stored as a sorted `List<String>` in Firestore, used as a Set in the app.
class StringSetConverter implements JsonConverter<Set<String>, Object?> {
  const StringSetConverter();

  @override
  Set<String> fromJson(Object? json) =>
      {for (final e in (json as List? ?? const [])) e as String};

  @override
  Object? toJson(Set<String> set) => set.toList()..sort();
}
