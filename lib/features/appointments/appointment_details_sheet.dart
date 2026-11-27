import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formatters.dart';
import '../../domain/appointment.dart';
import '../../shared/widgets.dart';
import '../../state/providers.dart';
import 'appointments_screen.dart';

Future<void> showAppointmentDetails(BuildContext context, Appointment appointment) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => AppointmentDetailsSheet(appointmentId: appointment.id),
  );
}

/// Detalhes de uma consulta, com lembrete, remarcação e cancelamento.
class AppointmentDetailsSheet extends ConsumerWidget {
  const AppointmentDetailsSheet({super.key, required this.appointmentId});

  final String appointmentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final now = ref.watch(clockProvider)();
    final items = ref.watch(appointmentsProvider).value ?? const [];
    final appointment = items.where((a) => a.id == appointmentId).firstOrNull;
    if (appointment == null) return const SizedBox(height: 120);

    final upcoming = appointment.isUpcoming(now);
    final notifications = ref.watch(notificationServiceProvider);

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              InitialsAvatar(appointment.doctorName, radius: 28),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(appointment.doctorName,
                        style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                    Text(appointment.specialty,
                        style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          InfoRow(
            icon: Icons.event_rounded,
            label: 'Data',
            value: '${formatDateLong(appointment.dateTime)} · ${formatTime(appointment.dateTime)}',
          ),
          InfoRow(icon: Icons.place_rounded, label: 'Local', value: appointment.location),
          if (appointment.notes.isNotEmpty)
            InfoRow(icon: Icons.notes_rounded, label: 'Motivo', value: appointment.notes),
          if (upcoming) ...[
            const Divider(height: 24),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.notifications_active_rounded),
              title: const Text('Lembrete 2 horas antes'),
              subtitle: notifications.isReady ? null : const Text('Disponível na app Android/iOS'),
              value: appointment.reminderEnabled,
              onChanged: (value) => ref
                  .read(appointmentsProvider.notifier)
                  .upsert(appointment.copyWith(reminderEnabled: value)),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(context);
                openBookAppointment(context, reschedule: appointment);
              },
              icon: const Icon(Icons.edit_calendar_rounded),
              label: const Text('Remarcar'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                foregroundColor: theme.colorScheme.error,
                side: BorderSide(color: theme.colorScheme.error.withValues(alpha: 0.5)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: () async {
                final confirmed = await confirmAction(
                  context,
                  title: 'Cancelar consulta?',
                  message: 'A consulta de ${appointment.specialty} de '
                      '${formatDateShort(appointment.dateTime)} será cancelada.',
                  confirmLabel: 'Cancelar consulta',
                  destructive: true,
                );
                if (!confirmed || !context.mounted) return;
                await ref.read(appointmentsProvider.notifier).cancel(appointment);
                if (!context.mounted) return;
                Navigator.pop(context);
                showMessage(context, 'Consulta cancelada.');
              },
              icon: const Icon(Icons.event_busy_rounded),
              label: const Text('Cancelar consulta'),
            ),
          ],
        ],
      ),
    );
  }
}
