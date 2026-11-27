import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../domain/health_reading.dart';
import '../../shared/widgets.dart';
import '../../state/providers.dart';
import 'add_reading_sheet.dart';
import 'indicator_chart.dart';

/// Texto do valor de uma leitura ("128/82", "66,4").
String formatReadingValue(HealthReading r) => switch (r.type) {
      ReadingType.bloodPressure => '${r.value.round()}/${(r.secondary ?? 0).round()}',
      ReadingType.weight => formatNumber(r.value),
      _ => formatNumber(r.value, decimals: 0),
    };

/// Indicador escolhido no ecrã de Saúde (partilhado com o Início).
class SelectedIndicator extends Notifier<ReadingType> {
  @override
  ReadingType build() => ReadingType.bloodPressure;

  void select(ReadingType type) => state = type;
}

final selectedIndicatorProvider = NotifierProvider<SelectedIndicator, ReadingType>(SelectedIndicator.new);

/// Evolução dos indicadores de saúde.
class IndicatorsScreen extends ConsumerStatefulWidget {
  const IndicatorsScreen({super.key});

  @override
  ConsumerState<IndicatorsScreen> createState() => _IndicatorsScreenState();
}

class _IndicatorsScreenState extends ConsumerState<IndicatorsScreen> {
  int _periodDays = 30;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final type = ref.watch(selectedIndicatorProvider);
    final now = ref.watch(clockProvider)();
    final profile = ref.watch(profileProvider);
    final all = ref.watch(readingsByTypeProvider(type));
    final start = now.subtract(Duration(days: _periodDays));
    final inPeriod = all.where((r) => r.measuredAt.isAfter(start)).toList();
    final latest = all.firstOrNull;

    return Scaffold(
      appBar: AppBar(title: const Text('Indicadores de saúde')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add-reading',
        onPressed: () => showAddReadingSheet(context, type),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Registar'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final t in ReadingType.values) ...[
                  ChoiceChip(
                    avatar: Icon(t.icon, size: 18),
                    label: Text(t.label),
                    selected: t == type,
                    onSelected: (_) => ref.read(selectedIndicatorProvider.notifier).select(t),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Último valor
          AppCard(
            child: latest == null
                ? const EmptyState(icon: Icons.insights_rounded, title: 'Ainda sem medições')
                : _LatestValue(reading: latest, heightCm: profile.effectiveHeightCm, now: now),
          ),

          const SectionHeader('Evolução'),
          AppCard(
            child: Column(
              children: [
                SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: 7, label: Text('7 dias')),
                    ButtonSegment(value: 30, label: Text('30 dias')),
                    ButtonSegment(value: 90, label: Text('90 dias')),
                  ],
                  selected: {_periodDays},
                  onSelectionChanged: (s) => setState(() => _periodDays = s.first),
                ),
                const SizedBox(height: 20),
                IndicatorChart(
                  type: type,
                  readings: inPeriod,
                  start: start,
                  end: now,
                  heightCm: profile.effectiveHeightCm,
                ),
              ],
            ),
          ),

          SectionHeader('Histórico (${inPeriod.length})'),
          if (inPeriod.isEmpty)
            const EmptyState(icon: Icons.history_rounded, title: 'Sem medições neste período')
          else
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  for (final r in inPeriod.take(30)) _ReadingRow(reading: r, heightCm: profile.effectiveHeightCm, now: now),
                ],
              ),
            ),
          const SizedBox(height: 12),
          Text(
            'Classificação indicativa para adultos. Não substitui a avaliação médica.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _LatestValue extends StatelessWidget {
  const _LatestValue({required this.reading, required this.heightCm, required this.now});

  final HealthReading reading;
  final double heightCm;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = classifyReading(reading, heightCm: heightCm);
    return Row(
      children: [
        IconTile(reading.type.icon, color: status.color, size: 56),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Última medição', style: theme.textTheme.bodySmall),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: formatReadingValue(reading),
                        style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      TextSpan(text: '  ${reading.type.unit}', style: theme.textTheme.bodyMedium),
                    ],
                  ),
                ),
              ),
              Text(
                '${formatRelativeDay(reading.measuredAt, now)} · ${formatTime(reading.measuredAt)}'
                '${reading.type == ReadingType.weight ? ' · IMC ${formatNumber(bmi(reading.value, heightCm))}' : ''}',
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
        StatusBadge(status.label, color: status.color),
      ],
    );
  }
}

class _ReadingRow extends ConsumerWidget {
  const _ReadingRow({required this.reading, required this.heightCm, required this.now});

  final HealthReading reading;
  final double heightCm;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = classifyReading(reading, heightCm: heightCm);
    return Dismissible(
      key: ValueKey(reading.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: Theme.of(context).colorScheme.errorContainer,
        child: const Icon(Icons.delete_outline_rounded),
      ),
      onDismissed: (_) {
        ref.read(readingsProvider.notifier).remove(reading.id);
        showMessage(context, 'Medição removida.');
      },
      child: ListTile(
        leading: Icon(Icons.circle, size: 12, color: status.color),
        minLeadingWidth: 12,
        title: Text('${formatReadingValue(reading)} ${reading.type.unit}'),
        subtitle: Text(
          '${formatRelativeDay(reading.measuredAt, now)} · ${formatTime(reading.measuredAt)}'
          '${reading.note.isEmpty ? '' : ' · ${reading.note}'}',
        ),
        trailing: Text(status.label, style: TextStyle(color: status.color, fontWeight: FontWeight.w600)),
      ),
    );
  }
}
