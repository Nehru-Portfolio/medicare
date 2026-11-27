import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../domain/exam.dart';
import '../../shared/widgets.dart';
import 'exams_screen.dart';

/// Detalhe de um exame: dados gerais, resultados e relatório.
class ExamDetailScreen extends StatelessWidget {
  const ExamDetailScreen({super.key, required this.exam});

  final Exam exam;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Exame')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconTile(exam.category.icon, color: exam.category.color, size: 52),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(exam.title, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                          Text(exam.category.label, style: theme.textTheme.bodyMedium),
                        ],
                      ),
                    ),
                  ],
                ),
                const Divider(height: 28),
                InfoRow(icon: Icons.event_rounded, label: 'Data', value: formatDateLong(exam.date)),
                InfoRow(icon: Icons.local_hospital_rounded, label: 'Local', value: exam.lab),
                InfoRow(icon: Icons.person_rounded, label: 'Pedido por', value: exam.requestedBy),
              ],
            ),
          ),
          if (exam.results.isNotEmpty) ...[
            const SectionHeader('Resultados'),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Column(
                children: [
                  for (var i = 0; i < exam.results.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    _ResultRow(exam.results[i]),
                  ],
                ],
              ),
            ),
          ],
          if (exam.report.isNotEmpty) ...[
            const SectionHeader('Relatório'),
            AppCard(child: Text(exam.report, style: theme.textTheme.bodyLarge?.copyWith(height: 1.5))),
          ],
          const SizedBox(height: 16),
          Text(
            'Os resultados devem ser interpretados pelo seu médico.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

extension ResultFlagUi on ResultFlag {
  Color get color => switch (this) {
        ResultFlag.low => const Color(0xFF2F80ED),
        ResultFlag.normal => const Color(0xFF27AE60),
        ResultFlag.high => const Color(0xFFD64545),
      };

  String get label => switch (this) {
        ResultFlag.low => 'Baixo',
        ResultFlag.normal => 'Normal',
        ResultFlag.high => 'Alto',
      };
}

class _ResultRow extends StatelessWidget {
  const _ResultRow(this.result);

  final ExamResult result;

  String _format(double v) => formatNumber(v, decimals: v.abs() < 10 ? 3 : 1);

  String get _reference {
    final min = result.refMin;
    final max = result.refMax;
    final unit = result.unit.isEmpty ? '' : ' ${result.unit}';
    if (min != null && max != null) return 'Ref.: ${_format(min)}–${_format(max)}$unit';
    if (max != null) return 'Ref.: < ${_format(max)}$unit';
    if (min != null) return 'Ref.: > ${_format(min)}$unit';
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final flag = result.flag;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(result.name, style: theme.textTheme.titleSmall)),
              Text(
                '${_format(result.value)} ${result.unit}'.trim(),
                style: theme.textTheme.titleSmall?.copyWith(color: flag.color, fontWeight: FontWeight.w800),
              ),
              const SizedBox(width: 8),
              StatusBadge(flag.label, color: flag.color),
            ],
          ),
          const SizedBox(height: 8),
          _RangeBar(result),
          const SizedBox(height: 4),
          Text(_reference, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}

/// Barra com a zona de referência (verde) e um marcador do valor medido.
class _RangeBar extends StatelessWidget {
  const _RangeBar(this.result);

  final ExamResult result;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final min = result.refMin ?? 0;
    final max = result.refMax ?? (min * 2 == 0 ? result.value * 2 : min * 2);
    final span = (max - min).abs() < 1e-9 ? 1.0 : max - min;
    // Escala visível: a zona normal ocupa o meio (25%–75%) da barra.
    final lower = min - span * 0.5;
    final upper = max + span * 0.5;
    final position = ((result.value - lower) / (upper - lower)).clamp(0.0, 1.0);
    // Sem limite inferior/superior, a zona normal estende-se até à ponta.
    final normalStart = result.refMin == null ? 0.0 : 0.25;
    final normalEnd = result.refMax == null ? 1.0 : 0.75;

    return LayoutBuilder(builder: (context, constraints) {
      final width = constraints.maxWidth;
      return SizedBox(
        height: 14,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.centerLeft,
          children: [
            Container(
              height: 6,
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            Positioned(
              left: width * normalStart,
              width: width * (normalEnd - normalStart),
              child: Container(
                height: 6,
                decoration: BoxDecoration(
                  color: const Color(0xFF27AE60).withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            Positioned(
              left: math.max(0, width * position - 7),
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: result.flag.color,
                  shape: BoxShape.circle,
                  border: Border.all(color: scheme.surface, width: 2),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }
}
