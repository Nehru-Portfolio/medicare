import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/firestore_repository.dart';
import '../data/repository.dart';
import '../data/user_data_service.dart';
import '../domain/appointment.dart';
import '../domain/entity.dart';
import '../domain/exam.dart';
import '../domain/health_reading.dart';
import '../domain/medication.dart';
import '../domain/user_profile.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';

// =============================================================================
// Infraestrutura (substituída em main.dart e nos testes)
// =============================================================================

final firebaseAuthProvider = Provider<FirebaseAuth>((ref) => FirebaseAuth.instance);
final firestoreProvider = Provider<FirebaseFirestore>((ref) => FirebaseFirestore.instance);

final authServiceProvider = Provider<AuthService>((ref) => AuthService(ref.watch(firebaseAuthProvider)));
final userDataServiceProvider = Provider<UserDataService>((ref) => UserDataService(ref.watch(firestoreProvider)));

final notificationServiceProvider = Provider<NotificationService>((ref) => NotificationService());

/// Relógio injetável (facilita testes).
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

// =============================================================================
// Sessão e perfil
// =============================================================================

/// Estado da sessão (null = sem sessão iniciada).
final authStateProvider = StreamProvider<AppUser?>((ref) => ref.watch(authServiceProvider).authStateChanges());

final currentUserProvider = Provider<AppUser?>((ref) => ref.watch(authStateProvider).value);

String _requireUid(Ref ref) =>
    ref.watch(currentUserProvider.select((u) => u?.uid)) ?? (throw StateError('Sem sessão iniciada'));

/// Perfil em tempo real (`users/{uid}`); null enquanto não existir.
final profileStreamProvider = StreamProvider<UserProfile?>((ref) {
  final uid = ref.watch(currentUserProvider.select((u) => u?.uid));
  if (uid == null) return Stream.value(null);
  return ref.watch(userDataServiceProvider).watchProfile(uid);
});

final profileProvider = Provider<UserProfile>((ref) => ref.watch(profileStreamProvider).value ?? UserProfile.empty);

// =============================================================================
// Repositórios: Firestore, um conjunto por utilizador (users/{uid}/...)
// Nos testes são substituídos por LocalRepository.
// =============================================================================

Repository<T> _firestore<T extends Entity>(Ref ref, String collection, T Function(Map<String, dynamic>) fromJson) =>
    FirestoreRepository<T>(
      firestore: ref.watch(firestoreProvider),
      uid: _requireUid(ref),
      collection: collection,
      fromJson: fromJson,
    );

final appointmentRepositoryProvider = Provider<Repository<Appointment>>(
  (ref) => _firestore(ref, Collections.appointments, Appointment.fromJson),
);
final medicationRepositoryProvider = Provider<Repository<Medication>>(
  (ref) => _firestore(ref, Collections.medications, Medication.fromJson),
);
final doseLogRepositoryProvider = Provider<Repository<DoseLog>>(
  (ref) => _firestore(ref, Collections.doseLogs, DoseLog.fromJson),
);
final examRepositoryProvider = Provider<Repository<Exam>>(
  (ref) => _firestore(ref, Collections.exams, Exam.fromJson),
);
final readingRepositoryProvider = Provider<Repository<HealthReading>>(
  (ref) => _firestore(ref, Collections.readings, HealthReading.fromJson),
);

// =============================================================================
// Estado das coleções
// =============================================================================

/// Base comum: carrega a coleção do repositório e mantém o estado
/// sincronizado após cada alteração.
abstract class CollectionNotifier<T extends Entity> extends AsyncNotifier<List<T>> {
  Provider<Repository<T>> get repositoryProvider;

  Repository<T> get _repository => ref.read(repositoryProvider);

  /// Ordem de apresentação (por defeito, a do repositório).
  List<T> sort(List<T> items) => items;

  @override
  Future<List<T>> build() async {
    final items = await ref.watch(repositoryProvider).fetchAll();
    final sorted = sort(items);
    onLoaded(sorted);
    return sorted;
  }

  /// Gancho para efeitos após o carregamento (ex.: reagendar lembretes).
  void onLoaded(List<T> items) {}

  Future<void> upsert(T item) async {
    await _repository.upsert(item);
    final items = [...?state.value];
    final index = items.indexWhere((e) => e.id == item.id);
    index == -1 ? items.add(item) : items[index] = item;
    state = AsyncData(sort(items));
  }

  Future<void> remove(String id) async {
    await _repository.delete(id);
    state = AsyncData(sort([...?state.value]..removeWhere((e) => e.id == id)));
  }
}

class AppointmentsNotifier extends CollectionNotifier<Appointment> {
  @override
  Provider<Repository<Appointment>> get repositoryProvider => appointmentRepositoryProvider;

  NotificationService get _notifications => ref.read(notificationServiceProvider);

  @override
  List<Appointment> sort(List<Appointment> items) => items..sort((a, b) => a.dateTime.compareTo(b.dateTime));

  @override
  void onLoaded(List<Appointment> items) {
    for (final a in items) {
      unawaited(_notifications.scheduleAppointment(a));
    }
  }

  @override
  Future<void> upsert(Appointment item) async {
    await super.upsert(item);
    await _notifications.scheduleAppointment(item);
  }

  Future<void> cancel(Appointment appointment) =>
      upsert(appointment.copyWith(status: AppointmentStatus.cancelled));
}

class MedicationsNotifier extends CollectionNotifier<Medication> {
  @override
  Provider<Repository<Medication>> get repositoryProvider => medicationRepositoryProvider;

  NotificationService get _notifications => ref.read(notificationServiceProvider);

  @override
  List<Medication> sort(List<Medication> items) =>
      items..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  @override
  void onLoaded(List<Medication> items) {
    for (final m in items) {
      unawaited(_notifications.scheduleMedication(m));
    }
  }

  @override
  Future<void> upsert(Medication item) async {
    await super.upsert(item);
    await _notifications.scheduleMedication(item);
  }

  @override
  Future<void> remove(String id) async {
    await super.remove(id);
    await _notifications.cancelMedication(id);
  }
}

class DoseLogsNotifier extends CollectionNotifier<DoseLog> {
  @override
  Provider<Repository<DoseLog>> get repositoryProvider => doseLogRepositoryProvider;

  /// Marca/desmarca uma toma como efetuada.
  Future<void> toggle(ScheduledDose dose) {
    if (dose.taken) return remove(dose.key);
    return upsert(DoseLog(
      medicationId: dose.medication.id,
      date: dose.day,
      minutes: dose.minutes,
      takenAt: ref.read(clockProvider)(),
    ));
  }
}

class ExamsNotifier extends CollectionNotifier<Exam> {
  @override
  Provider<Repository<Exam>> get repositoryProvider => examRepositoryProvider;

  @override
  List<Exam> sort(List<Exam> items) => items..sort((a, b) => b.date.compareTo(a.date));
}

class ReadingsNotifier extends CollectionNotifier<HealthReading> {
  @override
  Provider<Repository<HealthReading>> get repositoryProvider => readingRepositoryProvider;

  @override
  List<HealthReading> sort(List<HealthReading> items) =>
      items..sort((a, b) => b.measuredAt.compareTo(a.measuredAt));
}

final appointmentsProvider =
    AsyncNotifierProvider<AppointmentsNotifier, List<Appointment>>(AppointmentsNotifier.new);
final medicationsProvider =
    AsyncNotifierProvider<MedicationsNotifier, List<Medication>>(MedicationsNotifier.new);
final doseLogsProvider = AsyncNotifierProvider<DoseLogsNotifier, List<DoseLog>>(DoseLogsNotifier.new);
final examsProvider = AsyncNotifierProvider<ExamsNotifier, List<Exam>>(ExamsNotifier.new);
final readingsProvider =
    AsyncNotifierProvider<ReadingsNotifier, List<HealthReading>>(ReadingsNotifier.new);

// =============================================================================
// Estado derivado
// =============================================================================

/// Tomas previstas para um dia (a chave deve ser uma data sem hora).
final dosesForDayProvider = Provider.family<List<ScheduledDose>, DateTime>((ref, day) {
  final meds = ref.watch(medicationsProvider).value ?? const [];
  final logs = ref.watch(doseLogsProvider).value ?? const [];
  return dosesForDay(meds, logs, day);
});

/// Adesão à medicação nos últimos 7 dias (0–1).
final adherenceProvider = Provider<double?>((ref) {
  final meds = ref.watch(medicationsProvider).value ?? const [];
  final logs = ref.watch(doseLogsProvider).value ?? const [];
  return adherence(meds, logs, ref.watch(clockProvider)());
});

/// Leituras de um tipo, da mais recente para a mais antiga.
final readingsByTypeProvider = Provider.family<List<HealthReading>, ReadingType>((ref, type) {
  final all = ref.watch(readingsProvider).value ?? const [];
  return all.where((r) => r.type == type).toList();
});

/// Separador ativo da navegação inferior.
class ShellTab extends Notifier<int> {
  /// Na web, `?tab=0..4` abre diretamente um separador (útil para links do portfólio).
  @override
  int build() {
    // Volta ao Início quando muda o utilizador.
    ref.watch(currentUserProvider.select((u) => u?.uid));
    return (int.tryParse(Uri.base.queryParameters['tab'] ?? '') ?? 0).clamp(0, 4);
  }

  void select(int index) => state = index;
}

final shellTabProvider = NotifierProvider<ShellTab, int>(ShellTab.new);

/// Repõe os dados de demonstração (só contas demo).
Future<void> resetDemoData(WidgetRef ref) async {
  final user = ref.read(currentUserProvider);
  if (user == null) return;
  await ref.read(notificationServiceProvider).cancelAll();
  await ref.read(userDataServiceProvider).resetDemo(user.uid, ref.read(clockProvider)());
  _invalidateCollections(ref);
}

/// Termina a sessão (a conta demo e os seus dados são apagados).
Future<void> signOut(ProviderContainer container) async {
  final user = container.read(currentUserProvider);
  await container.read(notificationServiceProvider).cancelAll();
  if (user != null && user.isAnonymous) {
    try {
      await container.read(userDataServiceProvider).deleteAllData(user.uid);
    } catch (_) {
      // Sem internet: a sessão termina na mesma.
    }
  }
  await container.read(authServiceProvider).signOut();
}

void _invalidateCollections(WidgetRef ref) {
  ref
    ..invalidate(appointmentsProvider)
    ..invalidate(medicationsProvider)
    ..invalidate(doseLogsProvider)
    ..invalidate(examsProvider)
    ..invalidate(readingsProvider);
}
