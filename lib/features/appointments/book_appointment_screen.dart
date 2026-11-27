import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/formatters.dart';
import '../../data/catalog.dart';
import '../../domain/appointment.dart';
import '../../domain/doctor.dart';
import '../../domain/entity.dart';
import '../../shared/widgets.dart';
import '../../state/providers.dart';

/// Marcação (ou remarcação) de consulta em 4 passos:
/// especialidade → médico → dia → horário.
class BookAppointmentScreen extends ConsumerStatefulWidget {
  const BookAppointmentScreen({super.key, this.reschedule});

  /// Consulta a remarcar (mantém o id; muda médico/data).
  final Appointment? reschedule;

  @override
  ConsumerState<BookAppointmentScreen> createState() => _BookAppointmentScreenState();
}

class _BookAppointmentScreenState extends ConsumerState<BookAppointmentScreen> {
  String? _specialty;
  Doctor? _doctor;
  DateTime? _day;
  int? _slot;
  bool _saving = false;
  late final TextEditingController _notes;

  @override
  void initState() {
    super.initState();
    final existing = widget.reschedule;
    _notes = TextEditingController(text: existing?.notes ?? '');
    if (existing != null) {
      _specialty = existing.specialty;
      _doctor = Catalog.doctorById(existing.doctorId);
    }
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  bool get _canConfirm => _doctor != null && _day != null && _slot != null && !_saving;

  Future<void> _confirm() async {
    final doctor = _doctor!;
    final when = dateOnly(_day!).add(Duration(minutes: _slot!));
    final existing = widget.reschedule;
    final appointment = Appointment(
      id: existing?.id ?? const Uuid().v4(),
      doctorId: doctor.id,
      doctorName: doctor.name,
      specialty: doctor.specialty,
      location: doctor.location,
      dateTime: when,
      notes: _notes.text.trim(),
      reminderEnabled: existing?.reminderEnabled ?? true,
    );

    setState(() => _saving = true);
    await ref.read(appointmentsProvider.notifier).upsert(appointment);
    if (!mounted) return;
    Navigator.pop(context);
    showMessage(
      context,
      '${existing == null ? 'Consulta marcada' : 'Consulta remarcada'} para '
      '${formatRelativeDay(when, DateTime.now()).toLowerCase()} às ${formatTime(when)}.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = ref.watch(clockProvider)();
    final booked = ref.watch(appointmentsProvider).value ?? const [];
    final days = Catalog.bookableDays(now);

    return Scaffold(
      appBar: AppBar(title: Text(widget.reschedule == null ? 'Marcar consulta' : 'Remarcar consulta')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          // 1. Especialidade
          const SectionHeader('1. Especialidade'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in Catalog.specialties)
                ChoiceChip(
                  label: Text(s),
                  selected: _specialty == s,
                  onSelected: (_) => setState(() {
                    _specialty = s;
                    _doctor = null;
                    _slot = null;
                  }),
                ),
            ],
          ),

          // 2. Médico
          if (_specialty != null) ...[
            const SectionHeader('2. Médico'),
            for (final d in Catalog.doctorsFor(_specialty!))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AppCard(
                  color: _doctor?.id == d.id ? theme.colorScheme.primaryContainer : null,
                  onTap: () => setState(() {
                    _doctor = d;
                    _slot = null;
                  }),
                  child: Row(
                    children: [
                      InitialsAvatar(d.name),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(d.name, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                            Text(d.location, style: theme.textTheme.bodySmall),
                          ],
                        ),
                      ),
                      Icon(
                        _doctor?.id == d.id ? Icons.check_circle_rounded : Icons.circle_outlined,
                        color: theme.colorScheme.primary,
                      ),
                    ],
                  ),
                ),
              ),
          ],

          // 3. Dia
          if (_doctor != null) ...[
            const SectionHeader('3. Dia'),
            SizedBox(
              height: 88,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: days.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final day = days[i];
                  final selected = _day == day;
                  return _DayChip(
                    day: day,
                    selected: selected,
                    onTap: () => setState(() {
                      _day = day;
                      _slot = null;
                    }),
                  );
                },
              ),
            ),
          ],

          // 4. Horário
          if (_doctor != null && _day != null) ...[
            const SectionHeader('4. Horário'),
            Builder(builder: (context) {
              final available = {
                for (final slot in Catalog.slots)
                  slot: Catalog.isSlotAvailable(
                    doctor: _doctor!,
                    day: _day!,
                    minutes: slot,
                    now: now,
                    booked: booked,
                    ignoreAppointmentId: widget.reschedule?.id,
                  ),
              };
              if (!available.values.any((v) => v)) {
                return const EmptyState(
                  icon: Icons.event_busy_rounded,
                  title: 'Sem horários neste dia',
                  message: 'Escolha outro dia.',
                );
              }
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final entry in available.entries)
                    ChoiceChip(
                      label: Text(formatMinutes(entry.key)),
                      selected: _slot == entry.key,
                      onSelected: entry.value ? (_) => setState(() => _slot = entry.key) : null,
                    ),
                ],
              );
            }),
            const SectionHeader('Motivo da consulta (opcional)'),
            TextField(
              controller: _notes,
              maxLines: 3,
              maxLength: 300,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(hintText: 'Ex.: dores de cabeça frequentes'),
            ),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: FilledButton(
            onPressed: _canConfirm ? _confirm : null,
            child: Text(_canConfirm
                ? 'Confirmar · ${formatDayMonth(_day!)} às ${formatMinutes(_slot!)}'
                : 'Escolha médico, dia e horário'),
          ),
        ),
      ),
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({required this.day, required this.selected, required this.onTap});

  final DateTime day;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = selected ? scheme.onPrimary : scheme.onSurface;
    return Material(
      color: selected ? scheme.primary : scheme.surfaceContainerHighest.withValues(alpha: 0.6),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: SizedBox(
          width: 60,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(formatWeekdayShort(day), style: TextStyle(color: fg, fontSize: 12)),
              const SizedBox(height: 2),
              Text('${day.day}', style: TextStyle(color: fg, fontSize: 20, fontWeight: FontWeight.w800)),
              Text(formatMonthShort(day), style: TextStyle(color: fg, fontSize: 10)),
            ],
          ),
        ),
      ),
    );
  }
}
