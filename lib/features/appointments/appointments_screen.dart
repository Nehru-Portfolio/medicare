import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formatters.dart';
import '../../domain/appointment.dart';
import '../../shared/widgets.dart';
import '../../state/providers.dart';
import 'appointment_details_sheet.dart';
import 'book_appointment_screen.dart';

/// Lista de consultas: próximas e histórico.
class AppointmentsScreen extends ConsumerWidget {
  const AppointmentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(clockProvider)();
    final appointments = ref.watch(appointmentsProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Consultas'),
          bottom: const TabBar(tabs: [Tab(text: 'Próximas'), Tab(text: 'Histórico')]),
        ),
        floatingActionButton: FloatingActionButton.extended(
          heroTag: 'book-appointment',
          onPressed: () => openBookAppointment(context),
          icon: const Icon(Icons.add_rounded),
          label: const Text('Marcar consulta'),
        ),
        body: appointments.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(child: Text('Erro ao carregar consultas: $error')),
          data: (items) {
            final upcoming = items.where((a) => a.isUpcoming(now)).toList();
            final history = items.where((a) => !a.isUpcoming(now)).toList().reversed.toList();
            return TabBarView(
              children: [
                _AppointmentList(
                  items: upcoming,
                  empty: EmptyState(
                    icon: Icons.event_available_rounded,
                    title: 'Sem consultas marcadas',
                    message: 'Marque uma consulta com um dos nossos médicos.',
                    action: FilledButton.tonal(
                      onPressed: () => openBookAppointment(context),
                      child: const Text('Marcar consulta'),
                    ),
                  ),
                ),
                _AppointmentList(
                  items: history,
                  empty: const EmptyState(icon: Icons.history_rounded, title: 'Ainda sem histórico'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _AppointmentList extends StatelessWidget {
  const _AppointmentList({required this.items, required this.empty});

  final List<Appointment> items;
  final Widget empty;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return ListView(children: [empty]);
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, i) => AppointmentTile(items[i]),
    );
  }
}

/// Cartão de uma consulta (usado também no Início).
class AppointmentTile extends ConsumerWidget {
  const AppointmentTile(this.appointment, {super.key, this.highlight = false});

  final Appointment appointment;

  /// Destaque visual (próxima consulta no Início).
  final bool highlight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final now = ref.watch(clockProvider)();
    final status = appointment.effectiveStatus(now);
    final foreground = highlight ? scheme.onPrimary : scheme.onSurface;
    final muted = highlight ? scheme.onPrimary.withValues(alpha: 0.8) : scheme.onSurfaceVariant;

    return AppCard(
      color: highlight ? scheme.primary : null,
      onTap: () => showAppointmentDetails(context, appointment),
      child: Row(
        children: [
          Container(
            width: 58,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: highlight ? scheme.onPrimary.withValues(alpha: 0.16) : scheme.primaryContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                Text(
                  '${appointment.dateTime.day}',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: highlight ? scheme.onPrimary : scheme.onPrimaryContainer,
                  ),
                ),
                Text(
                  formatMonthShort(appointment.dateTime),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: highlight ? scheme.onPrimary : scheme.onPrimaryContainer,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  appointment.specialty,
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: foreground),
                ),
                const SizedBox(height: 2),
                Text(appointment.doctorName, style: theme.textTheme.bodyMedium?.copyWith(color: muted)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Icons.schedule_rounded, size: 16, color: muted),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        '${formatRelativeDay(appointment.dateTime, now)} · ${formatTime(appointment.dateTime)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(color: muted, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (status != AppointmentStatus.scheduled) _StatusLabel(status),
          if (highlight) Icon(Icons.chevron_right_rounded, color: foreground),
        ],
      ),
    );
  }
}

class _StatusLabel extends StatelessWidget {
  const _StatusLabel(this.status);

  final AppointmentStatus status;

  @override
  Widget build(BuildContext context) {
    return switch (status) {
      AppointmentStatus.completed => const StatusBadge('Realizada', color: Color(0xFF27AE60)),
      AppointmentStatus.cancelled => const StatusBadge('Cancelada', color: Color(0xFFD64545)),
      AppointmentStatus.scheduled => const SizedBox.shrink(),
    };
  }
}

Future<void> openBookAppointment(BuildContext context, {Appointment? reschedule}) {
  return Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => BookAppointmentScreen(reschedule: reschedule)),
  );
}
