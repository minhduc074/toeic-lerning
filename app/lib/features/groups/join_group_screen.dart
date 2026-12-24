import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/firebase/providers.dart';
import '../../core/models/study_group.dart';
import 'group_providers.dart';

final inviteGroupProvider = FutureProvider.autoDispose
    .family<GroupCodeInfo?, String>((ref, code) {
      return ref.watch(studyGroupRepositoryProvider).lookupCode(code);
    });

class JoinGroupByCodeScreen extends ConsumerStatefulWidget {
  const JoinGroupByCodeScreen({super.key, required this.code});

  final String code;

  @override
  ConsumerState<JoinGroupByCodeScreen> createState() =>
      _JoinGroupByCodeScreenState();
}

class _JoinGroupByCodeScreenState extends ConsumerState<JoinGroupByCodeScreen> {
  bool _joining = false;

  @override
  Widget build(BuildContext context) {
    final code = normalizeJoinCode(widget.code);
    final user = ref.watch(authStateProvider).value;
    final invite = code == null ? null : ref.watch(inviteGroupProvider(code));
    final groups = user == null
        ? const <StudyGroup>[]
        : ref.watch(myStudyGroupsProvider(user.uid)).value ?? const [];
    return Scaffold(
      appBar: AppBar(title: const Text('Lời mời học nhóm')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: code == null
                ? const _InviteMessage(
                    icon: Icons.link_off,
                    title: 'Liên kết không hợp lệ',
                    message: 'Mã tham gia phải có 6 chữ số.',
                  )
                : invite!.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (error, _) => _InviteMessage(
                      icon: Icons.cloud_off_outlined,
                      title: 'Không tải được lời mời',
                      message: '$error',
                    ),
                    data: (info) {
                      if (info == null || info.groupId.isEmpty) {
                        return const _InviteMessage(
                          icon: Icons.link_off,
                          title: 'Lời mời không còn hiệu lực',
                          message: 'Mã này không tồn tại hoặc đã được đổi.',
                        );
                      }
                      final isMember = groups.any((g) => g.id == info.groupId);
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Icon(
                                Icons.groups_2_outlined,
                                size: 44,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                info.name,
                                textAlign: TextAlign.center,
                                style: Theme.of(
                                  context,
                                ).textTheme.headlineSmall,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Trưởng nhóm: ${info.ownerName ?? 'Chưa rõ'}',
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 20),
                              FilledButton.icon(
                                onPressed: _joining
                                    ? null
                                    : isMember
                                    ? () =>
                                          context.go('/groups/${info.groupId}')
                                    : () => _join(context, info, user),
                                icon: _joining
                                    ? const SizedBox.square(
                                        dimension: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Icon(
                                        isMember
                                            ? Icons.open_in_new
                                            : Icons.group_add_outlined,
                                      ),
                                label: Text(
                                  isMember ? 'Mở nhóm' : 'Tham gia nhóm',
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ),
    );
  }

  Future<void> _join(
    BuildContext context,
    GroupCodeInfo info,
    User? user,
  ) async {
    if (user == null) return;
    setState(() => _joining = true);
    try {
      final profile = ref.read(appUserProvider).value;
      await ref
          .read(studyGroupRepositoryProvider)
          .join(
            info: info,
            me: (
              uid: user.uid,
              name: resolveGroupProfileName(
                profileName: profile?.displayName,
                authName: user.displayName,
                email: user.email,
              ),
              photoUrl: profile?.photoUrl ?? user.photoURL,
            ),
          );
      if (context.mounted) context.go('/groups/${info.groupId}');
    } catch (error) {
      if (context.mounted) {
        setState(() => _joining = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Không tham gia được: $error')));
      }
    }
  }
}

class _InviteMessage extends StatelessWidget {
  const _InviteMessage({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 40),
          const SizedBox(height: 12),
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          TextButton(
            onPressed: () => context.go('/groups'),
            child: const Text('Mở Học nhóm'),
          ),
        ],
      ),
    ),
  );
}
