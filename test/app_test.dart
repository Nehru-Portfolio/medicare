import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:medicare/app.dart';
import 'package:medicare/core/formatters.dart';
import 'package:medicare/data/local_repository.dart';
import 'package:medicare/data/repository.dart';
import 'package:medicare/data/seed_data.dart';
import 'package:medicare/domain/appointment.dart';
import 'package:medicare/domain/entity.dart';
import 'package:medicare/domain/exam.dart';
import 'package:medicare/domain/health_reading.dart';
import 'package:medicare/domain/medication.dart';
import 'package:medicare/services/auth_service.dart';
import 'package:medicare/state/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final now = DateTime(2026, 11, 27, 10, 0); // sexta-feira de manhã

  setUpAll(() async {
    Intl.defaultLocale = appLocale;
    await initializeDateFormatting(appLocale);
  });

  Future<ProviderContainer> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    Repository<T> local<T extends Entity>(
      String key,
      T Function(Map<String, dynamic>) fromJson,
      List<T> Function(DateTime) seed,
    ) =>
        LocalRepository<T>(prefs: prefs, key: key, fromJson: fromJson, seed: () => seed(now));

    // Sem Firebase nos testes: sessão falsa e repositórios locais com os dados de demo.
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          clockProvider.overrideWithValue(() => now),
          authStateProvider.overrideWith((ref) => Stream.value(const AppUser(uid: 'test', isAnonymous: true))),
          profileStreamProvider.overrideWith((ref) => Stream.value(SeedData.profile)),
          appointmentRepositoryProvider.overrideWithValue(
              local('appointments', Appointment.fromJson, SeedData.appointments)),
          medicationRepositoryProvider.overrideWithValue(
              local('medications', Medication.fromJson, SeedData.medications)),
          doseLogRepositoryProvider.overrideWithValue(local('dose_logs', DoseLog.fromJson, SeedData.doseLogs)),
          examRepositoryProvider.overrideWithValue(local('exams', Exam.fromJson, SeedData.exams)),
          readingRepositoryProvider.overrideWithValue(
              local('readings', HealthReading.fromJson, SeedData.readings)),
        ],
        child: const MediCareApp(),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(tester.element(find.byType(MediCareApp)));
  }

  testWidgets('Início mostra saudação, próxima consulta e medicação', (tester) async {
    await pumpApp(tester);

    expect(find.text('Bom dia,'), findsOneWidget);
    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('Próxima consulta'), findsOneWidget);
    expect(find.text('Cardiologia'), findsOneWidget);
    expect(find.text('Medicação de hoje'), findsOneWidget);
  });

  testWidgets('marcar uma toma atualiza o progresso', (tester) async {
    final container = await pumpApp(tester);
    final before = container.read(doseLogsProvider).value!.length;

    // Primeira toma pendente do Início (Vitamina D às 13:00 ainda não tomada)
    await tester.tap(find.byTooltip('Marcar como tomada').first);
    await tester.pumpAndSettle();

    expect(container.read(doseLogsProvider).value!.length, before + 1);
  });

  testWidgets('navegação pelos 5 separadores', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Consultas').last);
    await tester.pumpAndSettle();
    expect(find.text('Marcar consulta'), findsWidgets);

    await tester.tap(find.text('Medicação').last);
    await tester.pumpAndSettle();
    expect(find.text('Os meus medicamentos'), findsOneWidget);

    await tester.tap(find.text('Exames').last);
    await tester.pumpAndSettle();
    expect(find.text('Perfil lipídico'), findsOneWidget);

    await tester.tap(find.text('Saúde'));
    await tester.pumpAndSettle();
    expect(find.text('Indicadores de saúde'), findsOneWidget);
    expect(find.text('Evolução'), findsOneWidget);
  });

  testWidgets('marcar uma consulta nova', (tester) async {
    final container = await pumpApp(tester);
    final before = container.read(appointmentsProvider).value!.length;

    await tester.tap(find.text('Consultas').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FloatingActionButton, 'Marcar consulta'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Dermatologia'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dr. Carlos Bento'));
    await tester.pumpAndSettle();

    // Segunda-feira (dia 30) e o primeiro horário livre
    await tester.tap(find.text('30'));
    await tester.pumpAndSettle();
    final freeSlot = find.byWidgetPredicate((w) => w is ChoiceChip && w.onSelected != null && w.label is Text &&
        RegExp(r'^\d\d:\d\d$').hasMatch((w.label as Text).data ?? ''));
    await tester.ensureVisible(freeSlot.first);
    await tester.tap(freeSlot.first);
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('Confirmar'));
    await tester.pumpAndSettle();

    final after = container.read(appointmentsProvider).value!;
    expect(after.length, before + 1);
    expect(after.any((a) => a.doctorName == 'Dr. Carlos Bento' && a.isUpcoming(now)), isTrue);
  });
}
