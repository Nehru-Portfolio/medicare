import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../domain/entity.dart';
import '../../domain/health_reading.dart';
import '../../shared/widgets.dart';
import '../../state/providers.dart';
import '../appointments/appointments_screen.dart';
import '../exams/exams_screen.dart';
import '../indicators/indicators_screen.dart';
import '../medications/medications_screen.dart';
import '../profile/profile_screen.dart';
import '../shell/app_shell.dart';

/// Painel inicial: próxima consulta, tomas de hoje, indicadores e último exame.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final now = ref.watch(clockProvider)();
    final profile = ref.watch(profileProvider);
    final appointments = ref.watch(appointmentsProvider).value ?? const [];
    final next = appointments.where((a) => a.isUpcoming(now)).firstOrNull;
    final doses = ref.watch(dosesForDayProvider(dateOnly(now)));
    final pending = doses.where((d) => !d.taken).toList();
    final exams = ref.watch(examsProvider).value ?? const [];
    final tabs = ref.read(shellTabProvider.notifier);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            // Saudação
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${greetingFor(now)},', style: theme.textTheme.titleMedium),
                      Text(profile.firstName.isEmpty ? 'Bem-vindo(a)' : profile.firstName,
                          style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
                      Text(formatDateLong(now),
                          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Perfil',
                  onPressed: () =>
                      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProfileScreen())),
                  icon: InitialsAvatar(profile.name, radius: 24),
                ),
              ],
            ),

            // Próxima consulta
            SectionHeader('Próxima consulta',
                actionLabel: 'Ver todas', onAction: () => tabs.select(Tabs.appointments)),
            if (next != null)
              AppointmentTile(next, highlight: true)
            else
              AppCard(
                onTap: () => openBookAppointment(context),
                child: const Row(
                  children: [
                    Icon(Icons.add_circle_outline_rounded),
                    SizedBox(width: 12),
                    Expanded(child: Text('Sem consultas marcadas. Toque para marcar.')),
                  ],
                ),
              ),

            // Medicação de hoje
            SectionHeader('Medicação de hoje',
                actionLabel: 'Ver plano', onAction: () => tabs.select(Tabs.medications)),
            if (doses.isEmpty)
              const AppCard(child: Text('Sem tomas previstas para hoje.'))
            else ...[
              _DoseProgress(taken: doses.length - pending.length, total: doses.length),
              const SizedBox(height: 8),
              if (pending.isEmpty)
                const AppCard(
                  child: Row(
                    children: [
                      Icon(Icons.celebration_rounded, color: Color(0xFF27AE60)),
                      SizedBox(width: 12),
                      Expanded(child: Text('Todas as tomas de hoje foram registadas. Muito bem!')),
                    ],
                  ),
                )
              else
                for (final dose in pending.take(3))
                  Padding(padding: const EdgeInsets.only(bottom: 8), child: DoseTile(dose)),
            ],

            // Indicadores
            SectionHeader('Indicadores recentes',
                actionLabel: 'Ver evolução', onAction: () => tabs.select(Tabs.indicators)),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.45,
              children: [
                for (final type in ReadingType.values)
                  _IndicatorTile(
                    type: type,
                    onTap: () {
                      ref.read(selectedIndicatorProvider.notifier).select(type);
                      tabs.select(Tabs.indicators);
                    },
                  ),
              ],
            ),

            // Último exame
            if (exams.isNotEmpty) ...[
              SectionHeader('Último exame', actionLabel: 'Histórico', onAction: () => tabs.select(Tabs.exams)),
              ExamTile(exams.first),
            ],
          ],
        ),
      ),
    );
  }
}

class _DoseProgress extends StatelessWidget {
  const _DoseProgress({required this.taken, required this.total});

  final int taken;
  final int total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('$taken de $total tomas registadas',
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              ),
              Text('${(taken / total * 100).round()}%',
                  style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.primary)),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: taken / total,
              minHeight: 10,
              backgroundColor: theme.colorScheme.primaryContainer,
            ),
          ),
        ],
      ),
    );
  }
}

class _IndicatorTile extends ConsumerWidget {
  const _IndicatorTile({required this.type, required this.onTap});

  final ReadingType type;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final latest = ref.watch(readingsByTypeProvider(type)).firstOrNull;
    final heightCm = ref.watch(profileProvider).effectiveHeightCm;
    final status = latest == null ? null : classifyReading(latest, heightCm: heightCm);
    final color = status?.color ?? theme.colorScheme.outline;

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(type.icon, color: color, size: 20),
              const SizedBox(width: 6),
              Expanded(
                child: Text(type.label,
                    style: theme.textTheme.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
          if (latest == null)
            Text('—', style: theme.textTheme.titleLarge)
          else
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: formatReadingValue(latest),
                    style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  TextSpan(text: ' ${type.unit}', style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          if (status != null) StatusBadge(status.label, color: color),
        ],
      ),
    );
  }
}
