import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/providers.dart';
import '../appointments/appointments_screen.dart';
import '../exams/exams_screen.dart';
import '../home/home_screen.dart';
import '../indicators/indicators_screen.dart';
import '../medications/medications_screen.dart';

/// Estrutura principal com a navegação inferior entre as 5 áreas da app.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  static const _screens = [
    HomeScreen(),
    AppointmentsScreen(),
    MedicationsScreen(),
    ExamsScreen(),
    IndicatorsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    // Pede autorização para os lembretes depois do primeiro frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(notificationServiceProvider).requestPermission();
    });
  }

  @override
  Widget build(BuildContext context) {
    final index = ref.watch(shellTabProvider);
    return Scaffold(
      body: IndexedStack(index: index, children: _screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: ref.read(shellTabProvider.notifier).select,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Início',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded),
            label: 'Consultas',
          ),
          NavigationDestination(
            icon: Icon(Icons.medication_outlined),
            selectedIcon: Icon(Icons.medication_rounded),
            label: 'Medicação',
          ),
          NavigationDestination(
            icon: Icon(Icons.science_outlined),
            selectedIcon: Icon(Icons.science_rounded),
            label: 'Exames',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights_rounded),
            label: 'Saúde',
          ),
        ],
      ),
    );
  }
}

/// Índices dos separadores (para navegar a partir do Início).
abstract final class Tabs {
  static const home = 0;
  static const appointments = 1;
  static const medications = 2;
  static const exams = 3;
  static const indicators = 4;
}
