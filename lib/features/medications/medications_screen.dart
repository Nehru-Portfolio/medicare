import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../domain/entity.dart';
import '../../domain/medication.dart';
import '../../shared/widgets.dart';
import '../../state/providers.dart';
import 'medication_form_screen.dart';

/// Plano de tomas por dia + lista de medicamentos.
class MedicationsScreen extends ConsumerStatefulWidget {
  const MedicationsScreen({super.key});

  @override
  ConsumerState<MedicationsScreen> createState() => _MedicationsScreenState();
}

class _MedicationsScreenState extends ConsumerState<MedicationsScreen> {
  /// Desvio em dias em relação a hoje (-3 … +3).
  int _offset = 0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = ref.watch(clockProvider)();
    final today = dateOnly(now);
    final day = today.add(Duration(days: _offset));
    final doses = ref.watch(dosesForDayProvider(day));
    final medications = ref.watch(medicationsProvider);
    final adherence = ref.watch(adherenceProvider);
    final takenCount = doses.where((d) => d.taken).length;

    return Scaffold(
      appBar: AppBar(title: const Text('Medicação')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add-medication',
        onPressed: () => openMedicationForm(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Adicionar'),
      ),
      body: medications.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('Erro ao carregar medicação: $error')),
        data: (meds) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
          children: [
            // Seletor de dia
            SizedBox(
              height: 84,
              child: Row(
                children: [
                  for (var i = -3; i <= 3; i++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: _WeekDay(
                          day: today.add(Duration(days: i)),
                          selected: i == _offset,
                          isToday: i == 0,
                          onTap: () => setState(() => _offset = i),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Resumo
            AppCard(
              child: Row(
                children: [
                  SizedBox(
                    width: 64,
                    height: 64,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CircularProgressIndicator(
                          value: doses.isEmpty ? 0 : takenCount / doses.length,
                          strokeWidth: 7,
                          strokeCap: StrokeCap.round,
                          backgroundColor: theme.colorScheme.primaryContainer,
                        ),
                        Center(
                          child: Text(
                            '$takenCount/${doses.length}',
                            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _offset == 0 ? 'Tomas de hoje' : formatDateLong(day),
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          adherence == null
                              ? 'Sem histórico de tomas'
                              : 'Adesão nos últimos 7 dias: ${(adherence * 100).round()}%',
                          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SectionHeader('Plano do dia'),
            if (doses.isEmpty)
              const EmptyState(icon: Icons.event_note_rounded, title: 'Sem tomas previstas para este dia')
            else
              for (final dose in doses)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: DoseTile(dose, canToggle: !day.isAfter(today)),
                ),

            const SectionHeader('Os meus medicamentos'),
            if (meds.isEmpty)
              const EmptyState(
                icon: Icons.medication_outlined,
                title: 'Ainda sem medicamentos',
                message: 'Adicione um medicamento para receber lembretes.',
              )
            else
              for (final med in meds)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _MedicationTile(med, now: now),
                ),
          ],
        ),
      ),
    );
  }
}

class _WeekDay extends StatelessWidget {
  const _WeekDay({required this.day, required this.selected, required this.isToday, required this.onTap});

  final DateTime day;
  final bool selected;
  final bool isToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = selected ? scheme.onPrimary : scheme.onSurface;
    return Material(
      color: selected ? scheme.primary : Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(isToday ? 'Hoje' : formatWeekdayShort(day),
                style: TextStyle(color: selected ? fg : scheme.onSurfaceVariant, fontSize: 12)),
            const SizedBox(height: 4),
            Text('${day.day}', style: TextStyle(color: fg, fontSize: 18, fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }
}

/// Uma toma prevista, com botão para marcar como tomada (usado também no Início).
class DoseTile extends ConsumerWidget {
  const DoseTile(this.dose, {super.key, this.canToggle = true});

  final ScheduledDose dose;
  final bool canToggle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final now = ref.watch(clockProvider)();
    final color = AppTheme.medicationColor(dose.medication.colorIndex);
    final missed = dose.isMissed(now);

    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
      child: Row(
        children: [
          SizedBox(
            width: 48,
            child: Text(
              formatMinutes(dose.minutes),
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          Container(
            width: 4,
            height: 36,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${dose.medication.name} · ${dose.medication.dosage}',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    decoration: dose.taken ? TextDecoration.lineThrough : null,
                  ),
                ),
                if (missed)
                  Text('Em falta',
                      style: theme.textTheme.bodySmall?.copyWith(
                          color: const Color(0xFFD64545), fontWeight: FontWeight.w600))
                else if (dose.medication.instructions.isNotEmpty)
                  Text(dose.medication.instructions, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          IconButton(
            tooltip: dose.taken ? 'Desmarcar' : 'Marcar como tomada',
            onPressed: canToggle ? () => ref.read(doseLogsProvider.notifier).toggle(dose) : null,
            icon: Icon(
              dose.taken ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
              size: 30,
              color: dose.taken ? const Color(0xFF27AE60) : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _MedicationTile extends ConsumerWidget {
  const _MedicationTile(this.med, {required this.now});

  final Medication med;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final color = AppTheme.medicationColor(med.colorIndex);
    final active = med.isActiveOn(now);
    final end = med.endDate;

    return AppCard(
      onTap: () => openMedicationForm(context, medication: med),
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      child: Row(
        children: [
          IconTile(Icons.medication_rounded, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${med.name} · ${med.dosage}',
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(
                  '${med.form.label} · ${med.times.map(formatMinutes).join(', ')}',
                  style: theme.textTheme.bodySmall,
                ),
                Text(
                  !active
                      ? 'Tratamento terminado'
                      : end == null
                          ? 'Contínuo'
                          : 'Até ${formatDateShort(end)}',
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Switch(
                value: med.remindersEnabled,
                onChanged: (v) => ref.read(medicationsProvider.notifier).upsert(med.copyWith(remindersEnabled: v)),
              ),
              Text('Lembrete', style: theme.textTheme.labelSmall),
            ],
          ),
        ],
      ),
    );
  }
}

Future<void> openMedicationForm(BuildContext context, {Medication? medication}) {
  return Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => MedicationFormScreen(medication: medication)),
  );
}
