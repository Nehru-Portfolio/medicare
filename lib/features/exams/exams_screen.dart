import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formatters.dart';
import '../../domain/exam.dart';
import '../../shared/widgets.dart';
import '../../state/providers.dart';
import 'exam_detail_screen.dart';

/// Histórico de exames com filtro por categoria.
class ExamsScreen extends ConsumerStatefulWidget {
  const ExamsScreen({super.key});

  @override
  ConsumerState<ExamsScreen> createState() => _ExamsScreenState();
}

class _ExamsScreenState extends ConsumerState<ExamsScreen> {
  ExamCategory? _filter;

  @override
  Widget build(BuildContext context) {
    final exams = ref.watch(examsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Exames')),
      body: exams.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('Erro ao carregar exames: $error')),
        data: (all) {
          final items = _filter == null ? all : all.where((e) => e.category == _filter).toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ChoiceChip(
                      label: const Text('Todos'),
                      selected: _filter == null,
                      onSelected: (_) => setState(() => _filter = null),
                    ),
                    for (final c in ExamCategory.values) ...[
                      const SizedBox(width: 8),
                      ChoiceChip(
                        avatar: Icon(c.icon, size: 18),
                        label: Text(c.label),
                        selected: _filter == c,
                        onSelected: (_) => setState(() => _filter = c),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (items.isEmpty)
                const EmptyState(icon: Icons.science_outlined, title: 'Sem exames nesta categoria')
              else
                for (final exam in items)
                  Padding(padding: const EdgeInsets.only(bottom: 10), child: ExamTile(exam)),
            ],
          );
        },
      ),
    );
  }
}

extension ExamCategoryUi on ExamCategory {
  IconData get icon => switch (this) {
        ExamCategory.blood => Icons.bloodtype_rounded,
        ExamCategory.imaging => Icons.image_search_rounded,
        ExamCategory.cardio => Icons.monitor_heart_rounded,
        ExamCategory.urine => Icons.science_rounded,
      };

  Color get color => switch (this) {
        ExamCategory.blood => const Color(0xFFD64545),
        ExamCategory.imaging => const Color(0xFF6C5CE7),
        ExamCategory.cardio => const Color(0xFFE05297),
        ExamCategory.urine => const Color(0xFFE0A100),
      };
}

/// Cartão de exame (usado também no Início).
class ExamTile extends StatelessWidget {
  const ExamTile(this.exam, {super.key});

  final Exam exam;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final abnormal = exam.abnormalCount;
    return AppCard(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ExamDetailScreen(exam: exam))),
      child: Row(
        children: [
          IconTile(exam.category.icon, color: exam.category.color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(exam.title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text('${formatDateShort(exam.date)} · ${exam.lab}',
                    style: theme.textTheme.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 6),
                if (exam.results.isEmpty)
                  const StatusBadge('Relatório', color: Color(0xFF6C5CE7), icon: Icons.description_outlined)
                else if (abnormal == 0)
                  const StatusBadge('Tudo normal', color: Color(0xFF27AE60), icon: Icons.check_rounded)
                else
                  StatusBadge(
                    abnormal == 1 ? '1 valor alterado' : '$abnormal valores alterados',
                    color: const Color(0xFFE0A100),
                    icon: Icons.priority_high_rounded,
                  ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    );
  }
}
