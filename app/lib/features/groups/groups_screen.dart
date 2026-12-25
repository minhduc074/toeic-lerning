import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/firebase/providers.dart';
import '../../core/models/study_group.dart';
import 'group_providers.dart';
import 'group_round_screen.dart';
import 'round_setup_sheet.dart';

/// Group directory: create a group or join one by its short invite code.
class GroupsScreen extends ConsumerWidget {
  const GroupsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value;
    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final groups = ref.watch(myStudyGroupsProvider(user.uid));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Học nhóm'),
        actions: [
          IconButton(
            tooltip: 'Tham gia bằng mã',
            onPressed: () => _joinGroup(context, ref, user),
            icon: const Icon(Icons.key_outlined),
          ),
          IconButton(
            tooltip: 'Tạo nhóm',
            onPressed: () => _createGroup(context, ref, user),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: groups.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => _GroupsError(
              message: 'Không tải được nhóm: $error',
              onRetry: () => ref.invalidate(myStudyGroupsProvider(user.uid)),
            ),
            data: (items) => items.isEmpty
                ? _EmptyGroups(
                    onCreate: () => _createGroup(context, ref, user),
                    onJoin: () => _joinGroup(context, ref, user),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      Text(
                        'NHÓM CỦA TÔI',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final group in items)
                        _GroupCard(
                          group: group,
                          onTap: () => context.push('/groups/${group.id}'),
                        ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () => _joinGroup(context, ref, user),
                        icon: const Icon(Icons.group_add_outlined),
                        label: const Text('Tham gia nhóm khác'),
                      ),
                    ],
                  ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _createGroup(context, ref, user),
        icon: const Icon(Icons.add),
        label: const Text('Tạo nhóm'),
      ),
    );
  }
}

class GroupDetailScreen extends ConsumerWidget {
  const GroupDetailScreen({super.key, required this.gid});

  final String gid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(authStateProvider).value?.uid;
    final groupAsync = ref.watch(studyGroupProvider(gid));
    return Scaffold(
      appBar: AppBar(title: const Text('Thành viên nhóm')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: groupAsync.when(
            loading: () => const CircularProgressIndicator(),
            error: (error, _) => _GroupsError(
              message: 'Không tải được nhóm. Có thể bạn đã rời nhóm.',
              onRetry: () => ref.invalidate(studyGroupProvider(gid)),
            ),
            data: (group) {
              if (group == null) {
                return const Text('Nhóm không còn tồn tại.');
              }
              final isOwner = group.isOwner(uid);
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                children: [
                  _InviteCard(
                    group: group,
                    isOwner: isOwner,
                    onRename: () => _renameGroup(context, ref, group),
                    onRotateCode: () => _rotateCode(context, ref, group),
                  ),
                  const SizedBox(height: 20),
                  if (group.activeRoundId case final roundId?)
                    GroupRoundStatusCard(gid: group.id, rid: roundId)
                  else if (isOwner)
                    FilledButton.icon(
                      onPressed: () => showGroupRoundSetup(context, group),
                      icon: const Icon(Icons.playlist_add_outlined),
                      label: const Text('Tạo bài nhóm'),
                    ),
                  if (group.activeRoundId != null) const SizedBox(height: 20),
                  GroupRoundHistory(
                    gid: group.id,
                    activeRoundId: group.activeRoundId,
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'THÀNH VIÊN',
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.primary,
                                letterSpacing: 1.2,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                      Text('${group.memberUids.length}/$maxGroupMembers'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        for (final memberUid in group.orderedMemberUids)
                          ListTile(
                            leading: CircleAvatar(
                              backgroundImage:
                                  group.members[memberUid]?.photoUrl == null
                                  ? null
                                  : NetworkImage(
                                      group.members[memberUid]!.photoUrl!,
                                    ),
                              child: group.members[memberUid]?.photoUrl == null
                                  ? Text(
                                      group
                                              .memberName(memberUid)
                                              .characters
                                              .firstOrNull
                                              ?.toUpperCase() ??
                                          '?',
                                    )
                                  : null,
                            ),
                            title: Text(group.memberName(memberUid)),
                            subtitle: Text(
                              memberUid == group.ownerUid
                                  ? 'Trưởng nhóm'
                                  : 'Thành viên',
                            ),
                            trailing: isOwner && memberUid != uid
                                ? PopupMenuButton<String>(
                                    tooltip: 'Quản lý thành viên',
                                    onSelected: (action) {
                                      if (action == 'kick') {
                                        _removeMember(
                                          context,
                                          ref,
                                          group,
                                          memberUid,
                                          kick: true,
                                        );
                                      } else if (action == 'transfer') {
                                        _transferOwnership(
                                          context,
                                          ref,
                                          group,
                                          memberUid,
                                        );
                                      }
                                    },
                                    itemBuilder: (_) => const [
                                      PopupMenuItem(
                                        value: 'transfer',
                                        child: Text('Chuyển trưởng nhóm'),
                                      ),
                                      PopupMenuItem(
                                        value: 'kick',
                                        child: Text('Mời ra khỏi nhóm'),
                                      ),
                                    ],
                                  )
                                : null,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  OutlinedButton.icon(
                    onPressed: () => context.go('/'),
                    icon: const Icon(Icons.home_outlined),
                    label: const Text('Về trang chủ'),
                  ),
                  const SizedBox(height: 8),
                  if (isOwner)
                    OutlinedButton.icon(
                      onPressed: () => _deleteGroup(context, ref, group),
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Xoá nhóm'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Theme.of(context).colorScheme.error,
                      ),
                    )
                  else
                    OutlinedButton.icon(
                      onPressed: () =>
                          _removeMember(context, ref, group, uid!, kick: false),
                      icon: const Icon(Icons.logout),
                      label: const Text('Rời nhóm'),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.group, required this.onTap});

  final StudyGroup group;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      leading: CircleAvatar(
        backgroundColor: Theme.of(context).colorScheme.tertiaryContainer,
        child: Icon(
          Icons.groups_2_outlined,
          color: Theme.of(context).colorScheme.onTertiaryContainer,
        ),
      ),
      title: Text(
        group.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        '${group.memberUids.length} thành viên · Mã ${group.code}',
      ),
      trailing: const Icon(Icons.chevron_right),
    ),
  );
}

class _InviteCard extends StatelessWidget {
  const _InviteCard({
    required this.group,
    required this.isOwner,
    required this.onRename,
    required this.onRotateCode,
  });

  final StudyGroup group;
  final bool isOwner;
  final VoidCallback onRename;
  final VoidCallback onRotateCode;

  @override
  Widget build(BuildContext context) => Card(
    color: Theme.of(context).colorScheme.primaryContainer,
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  group.name,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (isOwner)
                PopupMenuButton<String>(
                  tooltip: 'Cài đặt nhóm',
                  onSelected: (v) =>
                      v == 'rename' ? onRename() : onRotateCode(),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'rename', child: Text('Đổi tên nhóm')),
                    PopupMenuItem(
                      value: 'code',
                      child: Text('Đổi mã tham gia'),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'MÃ THAM GIA',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: Theme.of(context).colorScheme.onPrimaryContainer,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: SelectableText(
                  group.code,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 4,
                    color: Theme.of(context).colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
              IconButton.filledTonal(
                tooltip: 'Sao chép mã',
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: group.code));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Đã sao chép mã tham gia')),
                    );
                  }
                },
                icon: const Icon(Icons.copy),
              ),
              if (kIsWeb)
                IconButton.filledTonal(
                  tooltip: 'Sao chép liên kết mời',
                  onPressed: () async {
                    final link = Uri.base
                        .resolve('/groups/join/${group.code}')
                        .toString();
                    await Clipboard.setData(ClipboardData(text: link));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Đã sao chép liên kết mời'),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.link),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Gửi mã này cho bạn bè để họ tham gia nhóm.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onPrimaryContainer,
            ),
          ),
        ],
      ),
    ),
  );
}

class _EmptyGroups extends StatelessWidget {
  const _EmptyGroups({required this.onCreate, required this.onJoin});

  final VoidCallback onCreate;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.groups_2_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              'Học cùng nhau vui hơn',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            const Text(
              'Tạo một nhóm để mời bạn bè, hoặc nhập mã nhóm bạn đã nhận.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add),
              label: const Text('Tạo nhóm'),
            ),
            TextButton.icon(
              onPressed: onJoin,
              icon: const Icon(Icons.key_outlined),
              label: const Text('Tham gia bằng mã'),
            ),
          ],
        ),
      ),
    ),
  );
}

class _GroupsError extends StatelessWidget {
  const _GroupsError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off_outlined, size: 40),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Thử lại'),
          ),
        ],
      ),
    ),
  );
}

Future<void> _createGroup(
  BuildContext context,
  WidgetRef ref,
  User user,
) async {
  final name = await showDialog<String>(
    context: context,
    builder: (_) => const _TextPromptDialog(
      title: 'Tạo nhóm mới',
      label: 'Tên nhóm',
      hint: 'Ví dụ: TOEIC cuối tuần',
      submitLabel: 'Tạo nhóm',
      maxLength: maxGroupNameLength,
      capitalization: TextCapitalization.sentences,
    ),
  );
  if (name == null || !context.mounted) return;
  try {
    final profile = ref.read(appUserProvider).value;
    final gid = await ref
        .read(studyGroupRepositoryProvider)
        .createGroup(
          me: (
            uid: user.uid,
            name: resolveGroupProfileName(
              profileName: profile?.displayName,
              authName: user.displayName,
              email: user.email,
            ),
            photoUrl: profile?.photoUrl ?? user.photoURL,
          ),
          name: name,
        );
    if (context.mounted) context.push('/groups/$gid');
  } catch (error) {
    if (context.mounted) _showError(context, 'Không tạo được nhóm: $error');
  }
}

Future<void> _joinGroup(BuildContext context, WidgetRef ref, User user) async {
  final code = await showDialog<String>(
    context: context,
    builder: (_) => _TextPromptDialog(
      title: 'Tham gia nhóm',
      label: 'Mã tham gia',
      hint: '123456',
      submitLabel: 'Tìm nhóm',
      maxLength: joinCodeLength,
      capitalization: TextCapitalization.none,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      prefixIcon: Icon(Icons.key_outlined),
      validator: _validJoinCode,
    ),
  );
  if (code == null || !context.mounted) return;

  final normalized = normalizeJoinCode(code)!;
  try {
    final repository = ref.read(studyGroupRepositoryProvider);
    final info = await repository.lookupCode(normalized);
    if (!context.mounted) return;
    if (info == null || info.groupId.isEmpty) {
      _showError(context, 'Không tìm thấy nhóm với mã $normalized.');
      return;
    }
    final profile = ref.read(appUserProvider).value;
    final alreadyMember =
        ref
            .read(myStudyGroupsProvider(user.uid))
            .value
            ?.any((g) => g.id == info.groupId) ??
        false;
    if (alreadyMember) {
      context.push('/groups/${info.groupId}');
      return;
    }
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(info.name),
        content: Text(
          'Trưởng nhóm: ${info.ownerName ?? 'Chưa rõ'}\n'
          'Bạn sẽ tham gia nhóm bằng tài khoản ${user.email ?? user.uid}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Để sau'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Tham gia'),
          ),
        ],
      ),
    );
    if (confirm != true || !context.mounted) return;
    await repository.join(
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
    if (context.mounted) context.push('/groups/${info.groupId}');
  } on FirebaseException catch (error) {
    if (context.mounted) {
      _showError(
        context,
        error.code == 'permission-denied'
            ? 'Mã nhóm đã đổi, nhóm đã đầy hoặc bạn không thể tham gia.'
            : 'Không tham gia được nhóm: ${error.message ?? error.code}',
      );
    }
  } catch (error) {
    if (context.mounted) {
      _showError(context, 'Không tham gia được nhóm: $error');
    }
  }
}

String? _validJoinCode(String value) =>
    normalizeJoinCode(value) == null ? null : value.trim();

class _TextPromptDialog extends StatefulWidget {
  const _TextPromptDialog({
    required this.title,
    required this.label,
    required this.hint,
    required this.submitLabel,
    required this.maxLength,
    required this.capitalization,
    this.keyboardType,
    this.inputFormatters,
    this.prefixIcon,
    this.validator,
    this.initialValue = '',
  });

  final String title;
  final String label;
  final String hint;
  final String submitLabel;
  final int maxLength;
  final TextCapitalization capitalization;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final Widget? prefixIcon;
  final String? Function(String value)? validator;
  final String initialValue;

  @override
  State<_TextPromptDialog> createState() => _TextPromptDialogState();
}

class _TextPromptDialogState extends State<_TextPromptDialog> {
  late final _controller = TextEditingController(text: widget.initialValue);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final value = widget.validator == null
        ? _controller.text.trim()
        : widget.validator!(_controller.text);
    if (value != null && value.isNotEmpty) Navigator.pop(context, value);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: TextField(
      controller: _controller,
      autofocus: true,
      maxLength: widget.maxLength,
      textCapitalization: widget.capitalization,
      keyboardType: widget.keyboardType,
      inputFormatters: widget.inputFormatters,
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: widget.hint,
        border: const OutlineInputBorder(),
        prefixIcon: widget.prefixIcon,
      ),
      onSubmitted: (_) => _submit(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Huỷ'),
      ),
      FilledButton(onPressed: _submit, child: Text(widget.submitLabel)),
    ],
  );
}

Future<void> _renameGroup(
  BuildContext context,
  WidgetRef ref,
  StudyGroup group,
) async {
  final name = await showDialog<String>(
    context: context,
    builder: (_) => _TextPromptDialog(
      title: 'Đổi tên nhóm',
      label: 'Tên nhóm',
      hint: '',
      submitLabel: 'Lưu',
      maxLength: maxGroupNameLength,
      capitalization: TextCapitalization.sentences,
      initialValue: group.name,
    ),
  );
  if (name == null || !context.mounted) return;
  await _runGroupAction(
    context,
    ref,
    () => ref.read(studyGroupRepositoryProvider).rename(group, name),
  );
}

Future<void> _rotateCode(
  BuildContext context,
  WidgetRef ref,
  StudyGroup group,
) async {
  final ok = await _confirm(
    context,
    title: 'Đổi mã tham gia?',
    content: 'Mã cũ sẽ ngừng hoạt động. Người đã bị mời ra không vào lại được.',
    action: 'Đổi mã',
  );
  if (ok != true || !context.mounted) return;
  await _runGroupAction(
    context,
    ref,
    () => ref.read(studyGroupRepositoryProvider).rotateCode(group),
  );
}

Future<void> _transferOwnership(
  BuildContext context,
  WidgetRef ref,
  StudyGroup group,
  String uid,
) async {
  final ok = await _confirm(
    context,
    title: 'Chuyển quyền trưởng nhóm?',
    content:
        '${group.memberName(uid)} sẽ trở thành trưởng nhóm. Bạn vẫn ở lại nhóm.',
    action: 'Chuyển quyền',
  );
  if (ok != true || !context.mounted) return;
  await _runGroupAction(
    context,
    ref,
    () => ref.read(studyGroupRepositoryProvider).transferOwnership(group, uid),
  );
}

Future<void> _removeMember(
  BuildContext context,
  WidgetRef ref,
  StudyGroup group,
  String uid, {
  required bool kick,
}) async {
  final ok = await _confirm(
    context,
    title: kick ? 'Mời thành viên ra khỏi nhóm?' : 'Rời nhóm?',
    content: kick
        ? '${group.memberName(uid)} sẽ không còn xem được nội dung nhóm.'
        : 'Bạn có thể tham gia lại nếu có mã hiện tại.',
    action: kick ? 'Mời ra' : 'Rời nhóm',
  );
  if (ok != true || !context.mounted) return;
  try {
    await ref.read(studyGroupRepositoryProvider).removeMember(group.id, uid);
    if (!kick && context.mounted) context.go('/groups');
  } catch (error) {
    if (context.mounted) {
      _showError(context, 'Không cập nhật được thành viên: $error');
    }
  }
}

Future<void> _deleteGroup(
  BuildContext context,
  WidgetRef ref,
  StudyGroup group,
) async {
  final ok = await _confirm(
    context,
    title: 'Xoá nhóm?',
    content: 'Nhóm, mã tham gia và lịch sử bài nhóm sẽ bị xoá.',
    action: 'Xoá nhóm',
  );
  if (ok != true || !context.mounted) return;
  try {
    await ref.read(studyGroupRepositoryProvider).deleteGroup(group);
    if (context.mounted) context.go('/groups');
  } catch (error) {
    if (context.mounted) _showError(context, 'Không xoá được nhóm: $error');
  }
}

Future<bool?> _confirm(
  BuildContext context, {
  required String title,
  required String content,
  required String action,
}) => showDialog<bool>(
  context: context,
  builder: (dialogContext) => AlertDialog(
    title: Text(title),
    content: Text(content),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(dialogContext, false),
        child: const Text('Huỷ'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(dialogContext, true),
        child: Text(action),
      ),
    ],
  ),
);

Future<void> _runGroupAction(
  BuildContext context,
  WidgetRef ref,
  Future<void> Function() action,
) async {
  try {
    await action();
  } catch (error) {
    if (context.mounted) {
      _showError(context, 'Không cập nhật được nhóm: $error');
    }
  }
}

void _showError(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
  );
}

/// Embeddable body used by the Blue Study “Học nhóm” tab (no nested AppBar).
class GroupsTabBody extends ConsumerWidget {
  const GroupsTabBody({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value;
    if (user == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final groups = ref.watch(myStudyGroupsProvider(user.uid));
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: groups.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => _GroupsError(
            message: 'Không tải được nhóm: $error',
            onRetry: () => ref.invalidate(myStudyGroupsProvider(user.uid)),
          ),
          data: (items) => items.isEmpty
              ? _EmptyGroups(
                  onCreate: () => _createGroup(context, ref, user),
                  onJoin: () => _joinGroup(context, ref, user),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                  children: [
                    Text(
                      'Nhóm của bạn',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Học cùng bạn bè: mỗi người làm cùng một bài, so kết quả sau khi nộp bài.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 14),
                    for (final group in items)
                      _GroupCard(
                        group: group,
                        onTap: () => context.push('/groups/${group.id}'),
                      ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => _createGroup(context, ref, user),
                            icon: const Icon(Icons.add),
                            label: const Text('Tạo nhóm'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _joinGroup(context, ref, user),
                            icon: const Icon(Icons.key_outlined),
                            label: const Text('Tham gia bằng mã'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(14),
                        child: Text(
                          'Mời bạn bè bằng mã 6 ký tự. Kết quả nhóm chỉ hiện sau khi mọi người nộp bài.',
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
