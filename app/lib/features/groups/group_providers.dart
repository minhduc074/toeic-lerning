import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/firebase/providers.dart';
import '../../core/models/study_group.dart';

final myStudyGroupsProvider = StreamProvider.autoDispose
    .family<List<StudyGroup>, String>((ref, uid) {
      return ref.watch(studyGroupRepositoryProvider).watchMyGroups(uid);
    });

final studyGroupProvider = StreamProvider.autoDispose
    .family<StudyGroup?, String>((ref, gid) {
      return ref.watch(studyGroupRepositoryProvider).watchGroup(gid);
    });

final groupRoundProvider = StreamProvider.autoDispose
    .family<GroupRound?, (String, String)>((ref, key) {
      return ref.watch(studyGroupRepositoryProvider).watchRound(key.$1, key.$2);
    });

final roundParticipantsProvider = StreamProvider.autoDispose
    .family<List<RoundParticipant>, (String, String)>((ref, key) {
      return ref
          .watch(studyGroupRepositoryProvider)
          .watchParticipants(key.$1, key.$2);
    });

final recentGroupRoundsProvider = StreamProvider.autoDispose
    .family<List<GroupRound>, String>((ref, gid) {
      return ref.watch(studyGroupRepositoryProvider).watchRecentRounds(gid);
    });
