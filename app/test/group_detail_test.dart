import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toeic_app/core/firebase/providers.dart';
import 'package:toeic_app/core/models/study_group.dart';
import 'package:toeic_app/core/theme/app_theme.dart';
import 'package:toeic_app/features/groups/group_providers.dart';
import 'package:toeic_app/features/groups/groups_screen.dart';

void main() {
  testWidgets('group detail renders blank member names without crashing', (
    t,
  ) async {
    final group = StudyGroup.fromJson({
      'id': 'g1',
      'name': 'Test',
      'ownerUid': 'owner',
      'code': '679842',
      'memberUids': ['owner', 'blank'],
      'members': {
        'owner': {'name': 'huhu hihi'},
        'blank': {'name': ''},
      },
    });
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => Stream.value(null)),
          studyGroupProvider.overrideWith((ref, gid) => Stream.value(group)),
          recentGroupRoundsProvider.overrideWith(
            (ref, gid) => Stream.value(const <GroupRound>[]),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const GroupDetailScreen(gid: 'g1'),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.text('Test'), findsOneWidget);
    expect(find.text('huhu hihi'), findsOneWidget);
    expect(find.text('Thành viên'), findsNWidgets(2));
  });
}
