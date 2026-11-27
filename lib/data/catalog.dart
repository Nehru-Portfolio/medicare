import '../domain/appointment.dart';
import '../domain/doctor.dart';
import '../domain/entity.dart';

/// Catálogo fictício de especialidades, médicos e horários (demo).
abstract final class Catalog {
  static const specialties = [
    'Clínica Geral',
    'Cardiologia',
    'Pediatria',
    'Dermatologia',
    'Ginecologia',
    'Oftalmologia',
    'Ortopedia',
  ];

  static const _talatona = 'Clínica MediCare · Talatona';
  static const _maianga = 'Clínica MediCare · Maianga';

  static const doctors = [
    Doctor(id: 'd1', name: 'Dra. Marta Kiala', specialty: 'Clínica Geral', location: _talatona),
    Doctor(id: 'd2', name: 'Dr. João Sebastião', specialty: 'Clínica Geral', location: _maianga),
    Doctor(id: 'd3', name: 'Dr. Paulo Mendes', specialty: 'Cardiologia', location: _talatona),
    Doctor(id: 'd4', name: 'Dra. Isabel Neto', specialty: 'Cardiologia', location: _maianga),
    Doctor(id: 'd5', name: 'Dra. Teresa Lukamba', specialty: 'Pediatria', location: _talatona),
    Doctor(id: 'd6', name: 'Dr. Carlos Bento', specialty: 'Dermatologia', location: _maianga),
    Doctor(id: 'd7', name: 'Dra. Luísa Gaspar', specialty: 'Ginecologia', location: _talatona),
    Doctor(id: 'd8', name: 'Dr. Mário Tchissola', specialty: 'Oftalmologia', location: _maianga),
    Doctor(id: 'd9', name: 'Dr. André Cassoma', specialty: 'Ortopedia', location: _talatona),
  ];

  static List<Doctor> doctorsFor(String specialty) =>
      doctors.where((d) => d.specialty == specialty).toList();

  static Doctor? doctorById(String id) {
    for (final d in doctors) {
      if (d.id == id) return d;
    }
    return null;
  }

  /// Horários de consulta: 08:00–16:30, de 30 em 30 min, com pausa ao almoço.
  static final slots = [
    for (var m = 8 * 60; m <= 16 * 60 + 30; m += 30)
      if (m < 12 * 60 || m >= 14 * 60) m,
  ];

  /// Dias com consultas (segunda a sábado) a partir de hoje.
  static List<DateTime> bookableDays(DateTime now, {int count = 14}) {
    final days = <DateTime>[];
    var day = dateOnly(now);
    while (days.length < count) {
      if (day.weekday != DateTime.sunday) days.add(day);
      day = day.add(const Duration(days: 1));
    }
    return days;
  }

  /// Um horário está livre se não passou, não está "ocupado" na agenda
  /// (simulado de forma determinística) e o utilizador não tem lá consulta.
  static bool isSlotAvailable({
    required Doctor doctor,
    required DateTime day,
    required int minutes,
    required DateTime now,
    required List<Appointment> booked,
    String? ignoreAppointmentId,
  }) {
    final start = dateOnly(day).add(Duration(minutes: minutes));
    if (!start.isAfter(now.add(const Duration(minutes: 30)))) return false;
    if (day.weekday == DateTime.saturday && minutes >= 13 * 60) return false;

    final busy = stableHash('${doctor.id}|${day.year}-${day.month}-${day.day}|$minutes') % 3 == 0;
    if (busy) return false;

    return !booked.any((a) =>
        a.id != ignoreAppointmentId &&
        a.status == AppointmentStatus.scheduled &&
        a.dateTime == start);
  }
}
