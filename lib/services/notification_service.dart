import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../core/formatters.dart';
import '../domain/appointment.dart';
import '../domain/entity.dart';
import '../domain/medication.dart';

/// Lembretes locais: tomas de medicação (diárias) e consultas (2 h antes).
///
/// São notificações agendadas NO DISPOSITIVO, por isso funcionam sem internet.
/// As notificações push remotas (Firebase Cloud Messaging) entram mais tarde.
/// Na web e no desktop o serviço fica inativo (todas as chamadas são ignoradas).
class NotificationService {
  NotificationService();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const _medicationChannel = AndroidNotificationDetails(
    'medication_reminders',
    'Lembretes de medicação',
    channelDescription: 'Avisos à hora de cada toma',
    importance: Importance.high,
    priority: Priority.high,
    category: AndroidNotificationCategory.reminder,
  );

  static const _appointmentChannel = AndroidNotificationDetails(
    'appointment_reminders',
    'Lembretes de consultas',
    channelDescription: 'Aviso antes de cada consulta marcada',
    importance: Importance.high,
    priority: Priority.high,
    category: AndroidNotificationCategory.event,
  );

  /// Plataformas com lembretes agendados.
  bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

  bool get isReady => _ready;

  Future<void> init() async {
    if (!isSupported || _ready) return;
    try {
      tz_data.initializeTimeZones();
      try {
        final local = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(local.identifier));
      } catch (_) {
        tz.setLocalLocation(tz.getLocation('Africa/Luanda'));
      }

      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      _ready = true;
    } catch (error) {
      debugPrint('[notifications] não foi possível iniciar: $error');
    }
  }

  /// Pede autorização para mostrar notificações (Android 13+ / iOS).
  Future<bool> requestPermission() async {
    if (!_ready) return false;
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) return await android.requestNotificationsPermission() ?? false;
    final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    return await ios?.requestPermissions(alert: true, badge: true, sound: true) ?? false;
  }

  /// Id de notificação estável (int32) a partir de uma chave.
  static int notificationId(String key, int slot) => (stableHash(key) % 100000000) * 10 + slot;

  Future<void> scheduleMedication(Medication med) async {
    await cancelMedication(med.id);
    if (!_ready || !med.remindersEnabled) return;
    final mode = await _scheduleMode();
    final instructions = med.instructions.isEmpty ? '' : ' · ${med.instructions}';
    for (var i = 0; i < med.times.length && i < Medication.maxTimes; i++) {
      try {
        await _plugin.zonedSchedule(
          id: notificationId('med:${med.id}', i),
          title: 'Hora do medicamento · ${formatMinutes(med.times[i])}',
          body: '${med.name} ${med.dosage}$instructions',
          scheduledDate: _nextInstanceOf(med.times[i]),
          notificationDetails: const NotificationDetails(
            android: _medicationChannel,
            iOS: DarwinNotificationDetails(),
          ),
          androidScheduleMode: mode,
          matchDateTimeComponents: DateTimeComponents.time, // repete todos os dias
          payload: 'medication:${med.id}',
        );
      } catch (error) {
        debugPrint('[notifications] falha ao agendar ${med.name}: $error');
      }
    }
  }

  Future<void> cancelMedication(String medicationId) async {
    if (!_ready) return;
    for (var i = 0; i < Medication.maxTimes; i++) {
      await _plugin.cancel(id: notificationId('med:$medicationId', i));
    }
  }

  Future<void> scheduleAppointment(Appointment appointment) async {
    await cancelAppointment(appointment.id);
    final now = DateTime.now();
    if (!_ready || !appointment.reminderEnabled || !appointment.isUpcoming(now)) return;
    final when = appointment.dateTime.subtract(Appointment.reminderLead);
    if (!when.isAfter(now)) return;
    try {
      await _plugin.zonedSchedule(
        id: notificationId('appt:${appointment.id}', 0),
        title: 'Consulta hoje às ${formatTime(appointment.dateTime)}',
        body: '${appointment.specialty} com ${appointment.doctorName} · ${appointment.location}',
        scheduledDate: tz.TZDateTime.from(when, tz.local),
        notificationDetails: const NotificationDetails(
          android: _appointmentChannel,
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: await _scheduleMode(),
        payload: 'appointment:${appointment.id}',
      );
    } catch (error) {
      debugPrint('[notifications] falha ao agendar consulta: $error');
    }
  }

  Future<void> cancelAppointment(String appointmentId) async {
    if (!_ready) return;
    await _plugin.cancel(id: notificationId('appt:$appointmentId', 0));
  }

  Future<void> cancelAll() async {
    if (_ready) await _plugin.cancelAll();
  }

  /// Notificação imediata, para testar no ecrã de Perfil.
  Future<void> showTest() async {
    if (!_ready) return;
    await _plugin.show(
      id: 1,
      title: 'MediCare',
      body: 'As notificações estão a funcionar. 💊',
      notificationDetails: const NotificationDetails(
        android: _medicationChannel,
        iOS: DarwinNotificationDetails(),
      ),
    );
  }

  /// Alarmes exatos se o sistema o permitir; caso contrário, aproximados.
  Future<AndroidScheduleMode> _scheduleMode() async {
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return AndroidScheduleMode.exactAllowWhileIdle;
    final exact = await android.canScheduleExactNotifications() ?? false;
    return exact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  tz.TZDateTime _nextInstanceOf(int minutes) {
    final now = tz.TZDateTime.now(tz.local);
    var at = tz.TZDateTime(tz.local, now.year, now.month, now.day, minutes ~/ 60, minutes % 60);
    if (!at.isAfter(now)) at = at.add(const Duration(days: 1));
    return at;
  }
}
