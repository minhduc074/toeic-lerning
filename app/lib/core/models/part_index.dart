import 'question_group.dart';

/// Published group ids for a part, read from `meta/partIndex_<part>`.
///
/// [byTest] maps each source test id (e.g. `H201`) to the group ids of that
/// test in this part. Older metadata documents may not have it; callers fall
/// back to reading the exam groups directly.
class PartIndex {
  const PartIndex({required this.groupIds, this.byTest = const {}});

  final List<String> groupIds;
  final Map<String, List<String>> byTest;

  List<String> get testIds => byTest.keys.toList()..sort();

  /// Group ids belonging to any of [testIds], in index order. Empty [testIds]
  /// returns the whole part.
  List<String> idsForTests(Set<String> testIds) {
    if (testIds.isEmpty) return groupIds;
    final allowed = <String>{for (final testId in testIds) ...?byTest[testId]};
    return [
      for (final id in groupIds)
        if (allowed.contains(id)) id,
    ];
  }

  factory PartIndex.fromMeta(Map<String, dynamic> data) {
    final rawIds = data['groupIds'];
    final ids = [
      if (rawIds is List)
        for (final id in rawIds)
          if (id is String) id,
    ];
    final byTest = <String, List<String>>{};
    final rawByTest = data['byTest'];
    if (rawByTest is Map) {
      for (final entry in rawByTest.entries) {
        final testId = entry.key.toString().trim();
        final raw = entry.value;
        if (testId.isEmpty || raw is! List) continue;
        final list = [
          for (final id in raw)
            if (id is String) id,
        ];
        if (list.isNotEmpty) byTest[testId] = list;
      }
    }
    return PartIndex(groupIds: ids, byTest: byTest);
  }

  factory PartIndex.fromGroups(Iterable<QuestionGroup> groups) {
    final sorted = groups.toList()..sort((a, b) => a.id.compareTo(b.id));
    final byTest = <String, List<String>>{};
    for (final group in sorted) {
      final source = group.source;
      if (source?.kind != SourceKind.test) continue;
      final testId = source?.testId?.trim();
      if (testId == null || testId.isEmpty) continue;
      byTest.putIfAbsent(testId, () => []).add(group.id);
    }
    return PartIndex(
      groupIds: [for (final group in sorted) group.id],
      byTest: byTest,
    );
  }
}
