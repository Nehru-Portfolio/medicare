import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formatters.dart';
import '../../shared/widgets.dart';
import '../../state/providers.dart';

/// Perfil do utilizador e definições da demo.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final profile = ref.watch(profileProvider);
    final now = ref.watch(clockProvider)();
    final notifications = ref.watch(notificationServiceProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Perfil')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          Center(child: InitialsAvatar(profile.name, radius: 44)),
          const SizedBox(height: 12),
          Text(profile.name,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          Text('${profile.ageAt(now)} anos',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          const SizedBox(height: 16),
          AppCard(
            color: theme.colorScheme.tertiaryContainer,
            child: Row(
              children: [
                Icon(Icons.info_outline_rounded, color: theme.colorScheme.onTertiaryContainer),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Versão de demonstração com dados fictícios, guardados apenas neste dispositivo.',
                    style: TextStyle(color: theme.colorScheme.onTertiaryContainer),
                  ),
                ),
              ],
            ),
          ),

          const SectionHeader('Dados de saúde'),
          AppCard(
            child: Column(
              children: [
                InfoRow(icon: Icons.bloodtype_rounded, label: 'Tipo sanguíneo', value: profile.bloodType),
                InfoRow(
                  icon: Icons.height_rounded,
                  label: 'Altura',
                  value: '${formatNumber(profile.heightCm / 100, decimals: 2)} m',
                ),
                InfoRow(
                  icon: Icons.warning_amber_rounded,
                  label: 'Alergias',
                  value: profile.allergies.isEmpty ? 'Nenhuma conhecida' : profile.allergies.join(', '),
                ),
                InfoRow(
                  icon: Icons.medical_information_rounded,
                  label: 'Condições',
                  value: profile.conditions.isEmpty ? '—' : profile.conditions.join(', '),
                ),
                InfoRow(
                  icon: Icons.emergency_rounded,
                  label: 'Contacto de emergência',
                  value: profile.emergencyContact,
                ),
              ],
            ),
          ),

          const SectionHeader('Definições'),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.notifications_active_rounded),
                  title: const Text('Testar notificação'),
                  subtitle: Text(notifications.isReady
                      ? 'Envia uma notificação de teste agora'
                      : 'Disponível na app Android/iOS'),
                  enabled: notifications.isReady,
                  onTap: () async {
                    final granted = await notifications.requestPermission();
                    await notifications.showTest();
                    if (!context.mounted) return;
                    if (!granted) showMessage(context, 'Ative as notificações nas definições do sistema.');
                  },
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.restart_alt_rounded),
                  title: const Text('Repor dados de demonstração'),
                  subtitle: const Text('Apaga as alterações feitas nesta demo'),
                  onTap: () async {
                    final confirmed = await confirmAction(
                      context,
                      title: 'Repor dados?',
                      message: 'Consultas, medicação, exames e medições voltam aos valores iniciais.',
                      confirmLabel: 'Repor',
                      destructive: true,
                    );
                    if (!confirmed) return;
                    await resetDemoData(ref);
                    if (context.mounted) showMessage(context, 'Dados de demonstração repostos.');
                  },
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.info_outline_rounded),
                  title: const Text('Sobre o MediCare'),
                  onTap: () => showAboutDialog(
                    context: context,
                    applicationName: 'MediCare',
                    applicationVersion: '0.1.0 (demo)',
                    applicationIcon: Icon(Icons.health_and_safety_rounded, size: 40, color: theme.colorScheme.primary),
                    children: const [
                      Text('App de saúde: consultas, lembretes de medicação, histórico de exames '
                          'e indicadores de saúde.\n\nFlutter · Firebase'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
