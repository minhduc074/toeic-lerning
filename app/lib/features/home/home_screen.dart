import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/firebase/providers.dart';
import '../../core/theme/app_theme.dart';
import '../auth/login_screen.dart';

class _Part {
  const _Part(this.no, this.name, this.desc, this.isListening);

  final int no;
  final String name;
  final String desc;
  final bool isListening;
}

const _parts = [
  _Part(1, 'Photographs', 'Nghe mô tả ảnh · 6 câu', true),
  _Part(2, 'Question–Response', 'Nghe hỏi–đáp · 25 câu', true),
  _Part(3, 'Conversations', 'Nghe hội thoại · 13 bộ', true),
  _Part(4, 'Talks', 'Nghe bài nói · 10 bộ', true),
  _Part(5, 'Incomplete Sentences', 'Điền từ · 30 câu', false),
  _Part(6, 'Text Completion', 'Điền vào đoạn · 4 đoạn', false),
  _Part(7, 'Reading', 'Đọc hiểu · 54 câu', false),
];

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value;
    final tokens = context.tokens;

    return Scaffold(
      appBar: AppBar(
        title: const Text('TOEIC Practice'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.account_circle_outlined),
            onSelected: (v) {
              if (v == 'signout') {
                ref.read(authRepositoryProvider).signOut();
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                enabled: false,
                child: Text(user?.email ?? user?.uid ?? '',
                    style: Theme.of(context).textTheme.bodySmall),
              ),
              const PopupMenuItem(value: 'signout', child: Text('Đăng xuất')),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SectionHeader('LISTENING', tokens.listening),
          _PartGrid(parts: _parts.where((p) => p.isListening).toList()),
          const SizedBox(height: 20),
          _SectionHeader('READING', tokens.reading),
          _PartGrid(parts: _parts.where((p) => !p.isListening).toList()),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title, this.color);

  final String title;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(title,
          style: Theme.of(context)
              .textTheme
              .labelLarge
              ?.copyWith(color: color, letterSpacing: 1.2)),
    );
  }
}

class _PartGrid extends StatelessWidget {
  const _PartGrid({required this.parts});

  final List<_Part> parts;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final cols = constraints.maxWidth >= 840
          ? 4
          : constraints.maxWidth >= 520
              ? 3
              : 2;
      return GridView.count(
        crossAxisCount: cols,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.5,
        children: [for (final p in parts) _PartCard(part: p)],
      );
    });
  }
}

class _PartCard extends StatelessWidget {
  const _PartCard({required this.part});

  final _Part part;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final accent = part.isListening ? tokens.listening : tokens.reading;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          // TODO(M4): open session setup sheet.
          ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Part ${part.no} — sắp ra mắt ở M4')));
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: accent.withValues(alpha: 0.15),
                child: Text('P${part.no}',
                    style: TextStyle(
                        color: accent, fontWeight: FontWeight.w700, fontSize: 12)),
              ),
              const Spacer(),
              Text(part.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall),
              Text(part.desc,
                  style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
