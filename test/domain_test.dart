import 'package:flutter_test/flutter_test.dart';
import 'package:medicare/data/catalog.dart';
import 'package:medicare/data/seed_data.dart';
import 'package:medicare/domain/appointment.dart';
import 'package:medicare/domain/entity.dart';
import 'package:medicare/domain/exam.dart';
import 'package:medicare/domain/health_reading.dart';
import 'package:medicare/domain/medication.dart';
import 'package:medicare/domain/user_profile.dart';

void main() {
  final now = DateTime(2026, 11, 27, 14, 0); // sexta-feira, 14:00

  HealthReading reading(ReadingType type, double value, [double? secondary]) =>
      HealthReading(id: 'x', type: type, value: value, secondary: secondary, measuredAt: now);

  group('classifyReading', () {
    test('tensão arterial', () {
      expect(classifyReading(reading(ReadingType.bloodPressure, 118, 76)), HealthStatus.normal);
      expect(classifyReading(reading(ReadingType.bloodPressure, 132, 80)), HealthStatus.attention);
      expect(classifyReading(reading(ReadingType.bloodPressure, 145, 92)), HealthStatus.high);
      expect(classifyReading(reading(ReadingType.bloodPressure, 85, 55)), HealthStatus.low);
    });

    test('glicemia em jejum', () {
      expect(classifyReading(reading(ReadingType.glucose, 65)), HealthStatus.low);
      expect(classifyReading(reading(ReadingType.glucose, 92)), HealthStatus.normal);
      expect(classifyReading(reading(ReadingType.glucose, 110)), HealthStatus.attention);
      expect(classifyReading(reading(ReadingType.glucose, 130)), HealthStatus.high);
    });

    test('peso usa o IMC com a altura', () {
      // 1,65 m: normal até ~67,8 kg
      expect(classifyReading(reading(ReadingType.weight, 62), heightCm: 165), HealthStatus.normal);
      expect(classifyReading(reading(ReadingType.weight, 72), heightCm: 165), HealthStatus.attention);
      expect(classifyReading(reading(ReadingType.weight, 85), heightCm: 165), HealthStatus.high);
      expect(bmi(62, 165), closeTo(22.8, 0.1));
    });
  });

  group('medicação', () {
    final med = Medication(
      id: 'm',
      name: 'Teste',
      dosage: '10 mg',
      times: const [8 * 60, 20 * 60],
      startDate: DateTime(2026, 11, 20),
      endDate: DateTime(2026, 11, 30),
    );

    test('isActiveOn respeita início e fim', () {
      expect(med.isActiveOn(DateTime(2026, 11, 19)), isFalse);
      expect(med.isActiveOn(DateTime(2026, 11, 20, 23)), isTrue);
      expect(med.isActiveOn(DateTime(2026, 11, 30, 22)), isTrue);
      expect(med.isActiveOn(DateTime(2026, 12, 1)), isFalse);
    });

    test('dosesForDay marca as tomas registadas', () {
      final log = DoseLog(medicationId: 'm', date: now, minutes: 8 * 60, takenAt: now);
      final doses = dosesForDay([med], [log], now);
      expect(doses.map((d) => d.minutes), [480, 1200]);
      expect(doses.first.taken, isTrue);
      expect(doses.last.taken, isFalse);
      expect(doses.last.isMissed(now), isFalse); // 20:00 ainda não chegou
      expect(doses.first.dateTime, DateTime(2026, 11, 27, 8));
    });

    test('adherence só conta tomas cuja hora já passou', () {
      // Hoje às 14:00: só a toma das 08:00 conta (1 de 1 tomada).
      final log = DoseLog(medicationId: 'm', date: now, minutes: 8 * 60, takenAt: now);
      expect(adherence([med], [log], now, days: 1), 1.0);
      // 2 dias: ontem 2 tomas (nenhuma) + hoje 1 (tomada) = 1/3
      expect(adherence([med], [log], now, days: 2), closeTo(1 / 3, 1e-9));
      expect(adherence(const [], const [], now), isNull);
    });
  });

  group('consultas', () {
    final doctor = Catalog.doctors.first;

    test('uma consulta passada conta como realizada', () {
      final a = Appointment(
        id: 'a',
        doctorId: doctor.id,
        doctorName: doctor.name,
        specialty: doctor.specialty,
        location: doctor.location,
        dateTime: now.subtract(const Duration(hours: 1)),
      );
      expect(a.effectiveStatus(now), AppointmentStatus.completed);
      expect(a.isUpcoming(now), isFalse);
      expect(a.copyWith(status: AppointmentStatus.cancelled).effectiveStatus(now), AppointmentStatus.cancelled);
    });

    test('horários passados, de domingo à tarde e já marcados não estão livres', () {
      final today = dateOnly(now);
      // Hoje antes das 14:30 → indisponível
      expect(
        Catalog.isSlotAvailable(doctor: doctor, day: today, minutes: 9 * 60, now: now, booked: const []),
        isFalse,
      );
      // Sábado à tarde → indisponível
      final saturday = today.add(const Duration(days: 1));
      expect(saturday.weekday, DateTime.saturday);
      expect(
        Catalog.isSlotAvailable(doctor: doctor, day: saturday, minutes: 15 * 60, now: now, booked: const []),
        isFalse,
      );
      // Um horário livre deixa de o estar quando o utilizador o marca
      final monday = today.add(const Duration(days: 3));
      final free = Catalog.slots.firstWhere((s) =>
          Catalog.isSlotAvailable(doctor: doctor, day: monday, minutes: s, now: now, booked: const []));
      final booked = Appointment(
        id: 'b',
        doctorId: doctor.id,
        doctorName: doctor.name,
        specialty: doctor.specialty,
        location: doctor.location,
        dateTime: monday.add(Duration(minutes: free)),
      );
      expect(
        Catalog.isSlotAvailable(doctor: doctor, day: monday, minutes: free, now: now, booked: [booked]),
        isFalse,
      );
      // …exceto ao remarcar essa mesma consulta
      expect(
        Catalog.isSlotAvailable(
            doctor: doctor, day: monday, minutes: free, now: now, booked: [booked], ignoreAppointmentId: 'b'),
        isTrue,
      );
    });

    test('bookableDays não inclui domingos', () {
      final days = Catalog.bookableDays(now);
      expect(days, hasLength(14));
      expect(days.any((d) => d.weekday == DateTime.sunday), isFalse);
    });
  });

  group('exames', () {
    test('flag compara com o intervalo de referência', () {
      expect(const ExamResult(name: 'a', value: 5, unit: '', refMin: 6).flag, ResultFlag.low);
      expect(const ExamResult(name: 'a', value: 7, unit: '', refMin: 6, refMax: 8).flag, ResultFlag.normal);
      expect(const ExamResult(name: 'a', value: 9, unit: '', refMax: 8).flag, ResultFlag.high);
    });
  });

  group('serialização JSON (ida e volta)', () {
    test('todas as entidades dos dados de demo', () {
      for (final a in SeedData.appointments(now)) {
        expect(Appointment.fromJson(a.toJson()).toJson(), a.toJson());
      }
      for (final m in SeedData.medications(now)) {
        expect(Medication.fromJson(m.toJson()).toJson(), m.toJson());
      }
      for (final l in SeedData.doseLogs(now)) {
        expect(DoseLog.fromJson(l.toJson()).toJson(), l.toJson());
      }
      for (final e in SeedData.exams(now)) {
        expect(Exam.fromJson(e.toJson()).toJson(), e.toJson());
      }
      for (final r in SeedData.readings(now)) {
        expect(HealthReading.fromJson(r.toJson()).toJson(), r.toJson());
      }
    });
  });

  group('dados de demo', () {
    test('têm consultas futuras, nenhuma ao domingo', () {
      final upcoming = SeedData.appointments(now).where((a) => a.isUpcoming(now)).toList();
      expect(upcoming, isNotEmpty);
      expect(upcoming.any((a) => a.dateTime.weekday == DateTime.sunday), isFalse);
    });

    test('não têm leituras no futuro e cobrem os 4 indicadores', () {
      final readings = SeedData.readings(now);
      expect(readings.every((r) => !r.measuredAt.isAfter(now)), isTrue);
      expect(readings.map((r) => r.type).toSet(), ReadingType.values.toSet());
    });

    test('adesão realista (entre 80% e 100%)', () {
      final value = adherence(SeedData.medications(now), SeedData.doseLogs(now), now)!;
      expect(value, inInclusiveRange(0.8, 1.0));
    });
  });

  group('perfil', () {
    test('JSON ida e volta e valores por defeito', () {
      final p = SeedData.profile;
      expect(UserProfile.fromJson(p.toJson()).toJson(), p.toJson());
      final empty = UserProfile.fromJson(const {'name': 'Rui'});
      expect(empty.heightCm, 0);
      expect(empty.effectiveHeightCm, UserProfile.defaultHeightCm);
      expect(empty.ageAt(now), isNull);
      expect(p.ageAt(now), 36);
      expect(p.firstName, 'Ana');
    });
  });

  test('stableHash é determinístico', () {
    expect(stableHash('med:m1'), stableHash('med:m1'));
    expect(stableHash('med:m1'), isNot(stableHash('med:m2')));
  });
}
