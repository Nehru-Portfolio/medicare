import 'dart:math';

import '../domain/appointment.dart';
import '../domain/entity.dart';
import '../domain/exam.dart';
import '../domain/health_reading.dart';
import '../domain/medication.dart';
import '../domain/user_profile.dart';
import 'catalog.dart';

/// Dados FICTÍCIOS de demonstração, gerados em relação à data atual
/// para que a demo pareça sempre "viva" (próximas consultas, tomas de hoje…).
abstract final class SeedData {
  static final profile = UserProfile(
    name: 'Ana Domingos',
    birthDate: DateTime(1990, 3, 14),
    bloodType: 'O+',
    heightCm: 165,
    allergies: const ['Penicilina'],
    conditions: const ['Hipertensão ligeira', 'Pré-diabetes'],
    emergencyContact: 'Paulo Domingos (irmão)',
  );

  static const _lab = 'Laboratório Central MediCare';

  static DateTime _at(DateTime day, int hour, [int minute = 0]) =>
      DateTime(day.year, day.month, day.day, hour, minute);

  /// Evita marcar consultas futuras a um domingo.
  static DateTime _weekday(DateTime day) =>
      day.weekday == DateTime.sunday ? day.add(const Duration(days: 1)) : day;

  // ---------------------------------------------------------------------------
  // Consultas
  // ---------------------------------------------------------------------------
  static List<Appointment> appointments(DateTime now) {
    final today = dateOnly(now);
    Appointment make(String id, String doctorId, DateTime when,
        {String notes = '', AppointmentStatus status = AppointmentStatus.scheduled}) {
      final doctor = Catalog.doctorById(doctorId)!;
      return Appointment(
        id: id,
        doctorId: doctor.id,
        doctorName: doctor.name,
        specialty: doctor.specialty,
        location: doctor.location,
        dateTime: when,
        notes: notes,
        status: status,
      );
    }

    return [
      make('a1', 'd3', _at(_weekday(today.add(const Duration(days: 3))), 10),
          notes: 'Controlo da tensão arterial e revisão da medicação.'),
      make('a2', 'd8', _at(_weekday(today.add(const Duration(days: 12))), 14, 30),
          notes: 'Consulta anual de rotina.'),
      make('a3', 'd1', _at(today.subtract(const Duration(days: 20)), 9),
          notes: 'Pedido de análises de rotina.'),
      make('a4', 'd9', _at(today.subtract(const Duration(days: 35)), 11),
          notes: 'Dor no joelho direito.', status: AppointmentStatus.cancelled),
      make('a5', 'd6', _at(today.subtract(const Duration(days: 60)), 15, 30),
          notes: 'Avaliação de sinal na pele.'),
    ];
  }

  // ---------------------------------------------------------------------------
  // Medicação
  // ---------------------------------------------------------------------------
  static List<Medication> medications(DateTime now) {
    final today = dateOnly(now);
    return [
      Medication(
        id: 'm1',
        name: 'Losartan',
        dosage: '50 mg',
        instructions: 'Em jejum, com um copo de água',
        times: const [8 * 60],
        startDate: today.subtract(const Duration(days: 90)),
        colorIndex: 0,
      ),
      Medication(
        id: 'm2',
        name: 'Metformina',
        dosage: '500 mg',
        instructions: 'Durante as refeições',
        times: const [8 * 60 + 30, 20 * 60 + 30],
        startDate: today.subtract(const Duration(days: 60)),
        colorIndex: 1,
      ),
      Medication(
        id: 'm3',
        name: 'Vitamina D',
        dosage: '1000 UI',
        form: MedicationForm.capsule,
        instructions: 'Ao almoço',
        times: const [13 * 60],
        startDate: today.subtract(const Duration(days: 30)),
        colorIndex: 2,
      ),
      Medication(
        id: 'm4',
        name: 'Azitromicina',
        dosage: '500 mg',
        instructions: 'Tratamento de 5 dias',
        times: const [21 * 60],
        startDate: today.subtract(const Duration(days: 2)),
        endDate: today.add(const Duration(days: 2)),
        colorIndex: 3,
      ),
    ];
  }

  /// Histórico de tomas das últimas 2 semanas (~90% de adesão).
  static List<DoseLog> doseLogs(DateTime now) {
    final meds = medications(now);
    final logs = <DoseLog>[];
    for (var i = 13; i >= 0; i--) {
      final day = dateOnly(now).subtract(Duration(days: i));
      for (final dose in dosesForDay(meds, const [], day)) {
        if (dose.dateTime.isAfter(now)) continue;
        final skipped = i > 0 && stableHash(dose.key) % 11 == 0;
        if (skipped) continue;
        logs.add(DoseLog(
          medicationId: dose.medication.id,
          date: day,
          minutes: dose.minutes,
          takenAt: dose.dateTime.add(Duration(minutes: stableHash(dose.key) % 25)),
        ));
      }
    }
    return logs;
  }

  // ---------------------------------------------------------------------------
  // Exames
  // ---------------------------------------------------------------------------
  static List<Exam> exams(DateTime now) {
    final today = dateOnly(now);
    DateTime ago(int days) => _at(today.subtract(Duration(days: days)), 8, 30);
    return [
      Exam(
        id: 'e1',
        title: 'Hemograma completo',
        category: ExamCategory.blood,
        date: ago(18),
        lab: _lab,
        requestedBy: 'Dra. Marta Kiala',
        results: const [
          ExamResult(name: 'Hemoglobina', value: 13.4, unit: 'g/dL', refMin: 12, refMax: 16),
          ExamResult(name: 'Hematócrito', value: 40.1, unit: '%', refMin: 36, refMax: 46),
          ExamResult(name: 'Leucócitos', value: 6.8, unit: '×10³/µL', refMin: 4, refMax: 10),
          ExamResult(name: 'Plaquetas', value: 245, unit: '×10³/µL', refMin: 150, refMax: 400),
        ],
      ),
      Exam(
        id: 'e2',
        title: 'Perfil lipídico',
        category: ExamCategory.blood,
        date: ago(18),
        lab: _lab,
        requestedBy: 'Dra. Marta Kiala',
        results: const [
          ExamResult(name: 'Colesterol total', value: 212, unit: 'mg/dL', refMax: 200),
          ExamResult(name: 'Colesterol HDL', value: 52, unit: 'mg/dL', refMin: 40),
          ExamResult(name: 'Colesterol LDL', value: 138, unit: 'mg/dL', refMax: 130),
          ExamResult(name: 'Triglicéridos', value: 145, unit: 'mg/dL', refMax: 150),
        ],
        report: 'Colesterol total e LDL ligeiramente elevados. Recomenda-se dieta e reavaliação em 3 meses.',
      ),
      Exam(
        id: 'e3',
        title: 'Glicemia e hemoglobina glicada',
        category: ExamCategory.blood,
        date: ago(18),
        lab: _lab,
        requestedBy: 'Dra. Marta Kiala',
        results: const [
          ExamResult(name: 'Glicose em jejum', value: 104, unit: 'mg/dL', refMin: 70, refMax: 99),
          ExamResult(name: 'HbA1c', value: 5.9, unit: '%', refMin: 4, refMax: 5.6),
        ],
        report: 'Valores compatíveis com pré-diabetes. Manter metformina e vigilância.',
      ),
      Exam(
        id: 'e4',
        title: 'Eletrocardiograma',
        category: ExamCategory.cardio,
        date: ago(45),
        lab: 'Clínica MediCare · Talatona',
        requestedBy: 'Dr. Paulo Mendes',
        results: const [
          ExamResult(name: 'Frequência cardíaca', value: 72, unit: 'bpm', refMin: 60, refMax: 100),
          ExamResult(name: 'Intervalo PR', value: 160, unit: 'ms', refMin: 120, refMax: 200),
        ],
        report: 'Ritmo sinusal. Sem alterações significativas da repolarização.',
      ),
      Exam(
        id: 'e5',
        title: 'Ecografia abdominal',
        category: ExamCategory.imaging,
        date: ago(120),
        lab: 'Clínica MediCare · Maianga',
        requestedBy: 'Dr. João Sebastião',
        report: 'Fígado de dimensões e ecoestrutura normais. Vesícula sem cálculos. '
            'Rins de forma e tamanho normais, sem dilatação. Sem líquido livre.',
      ),
      Exam(
        id: 'e6',
        title: 'Urina tipo II',
        category: ExamCategory.urine,
        date: ago(120),
        lab: _lab,
        requestedBy: 'Dr. João Sebastião',
        results: const [
          ExamResult(name: 'pH', value: 6.0, unit: '', refMin: 4.5, refMax: 8),
          ExamResult(name: 'Densidade', value: 1.020, unit: '', refMin: 1.005, refMax: 1.030),
          ExamResult(name: 'Proteínas', value: 0, unit: 'mg/dL', refMax: 15),
        ],
      ),
      Exam(
        id: 'e7',
        title: 'Hemograma completo',
        category: ExamCategory.blood,
        date: ago(210),
        lab: _lab,
        requestedBy: 'Dr. João Sebastião',
        results: const [
          ExamResult(name: 'Hemoglobina', value: 11.6, unit: 'g/dL', refMin: 12, refMax: 16),
          ExamResult(name: 'Hematócrito', value: 35.2, unit: '%', refMin: 36, refMax: 46),
          ExamResult(name: 'Leucócitos', value: 7.1, unit: '×10³/µL', refMin: 4, refMax: 10),
          ExamResult(name: 'Plaquetas', value: 260, unit: '×10³/µL', refMin: 150, refMax: 400),
        ],
        report: 'Anemia ligeira. Iniciado suplemento de ferro.',
      ),
    ];
  }

  // ---------------------------------------------------------------------------
  // Indicadores de saúde (últimos 90 dias, com ligeira melhoria ao longo do tempo)
  // ---------------------------------------------------------------------------
  static List<HealthReading> readings(DateTime now) {
    final random = Random(7);
    final today = dateOnly(now);
    final readings = <HealthReading>[];
    double noise(double amplitude) => (random.nextDouble() * 2 - 1) * amplitude;

    for (var i = 90; i >= 0; i--) {
      final day = today.subtract(Duration(days: i));
      final progress = (90 - i) / 90; // 0 → 1

      if (i % 2 == 0) {
        final morning = _at(day, 7, 30 + random.nextInt(20));
        if (!morning.isAfter(now)) {
          readings.add(HealthReading(
            id: 'bp$i',
            type: ReadingType.bloodPressure,
            value: (134 - 10 * progress + noise(6)).roundToDouble(),
            secondary: (86 - 7 * progress + noise(4)).roundToDouble(),
            measuredAt: morning,
          ));
          readings.add(HealthReading(
            id: 'hr$i',
            type: ReadingType.heartRate,
            value: (74 - 3 * progress + noise(6)).roundToDouble(),
            measuredAt: morning.add(const Duration(minutes: 1)),
          ));
        }
      }
      if (i % 3 == 0) {
        final fasting = _at(day, 7, 10);
        if (!fasting.isAfter(now)) {
          readings.add(HealthReading(
            id: 'gl$i',
            type: ReadingType.glucose,
            value: (108 - 11 * progress + noise(6)).roundToDouble(),
            measuredAt: fasting,
            note: 'Em jejum',
          ));
        }
      }
      if (i % 7 == 0) {
        final weighIn = _at(day, 7);
        if (!weighIn.isAfter(now)) {
          final kg = 68.4 - 2.1 * progress + noise(0.3);
          readings.add(HealthReading(
            id: 'wt$i',
            type: ReadingType.weight,
            value: (kg * 10).roundToDouble() / 10,
            measuredAt: weighIn,
          ));
        }
      }
    }
    return readings;
  }
}
