import 'entity.dart';

enum MedicationForm {
  tablet('Comprimido'),
  capsule('Cápsula'),
  syrup('Xarope'),
  drops('Gotas'),
  inhaler('Inalador'),
  injection('Injeção');

  const MedicationForm(this.label);
  final String label;
}

/// Medicamento com o seu plano de tomas diário.
class Medication implements Entity {
  const Medication({
    required this.id,
    required this.name,
    required this.dosage,
    required this.times,
    required this.startDate,
    this.form = MedicationForm.tablet,
    this.instructions = '',
    this.endDate,
    this.remindersEnabled = true,
    this.colorIndex = 0,
  });

  /// Máximo de horários por medicamento (limita os ids de notificação).
  static const maxTimes = 8;

  @override
  final String id;
  final String name;

  /// Ex.: "500 mg", "1 comprimido", "10 ml".
  final String dosage;
  final MedicationForm form;
  final String instructions;

  /// Horários das tomas, em minutos desde a meia-noite (ordenados).
  final List<int> times;
  final DateTime startDate;

  /// `null` = tratamento contínuo.
  final DateTime? endDate;
  final bool remindersEnabled;
  final int colorIndex;

  bool isActiveOn(DateTime day) {
    final d = dateOnly(day);
    if (d.isBefore(dateOnly(startDate))) return false;
    final end = endDate;
    return end == null || !d.isAfter(dateOnly(end));
  }

  Medication copyWith({
    String? name,
    String? dosage,
    MedicationForm? form,
    String? instructions,
    List<int>? times,
    DateTime? startDate,
    DateTime? Function()? endDate,
    bool? remindersEnabled,
    int? colorIndex,
  }) {
    return Medication(
      id: id,
      name: name ?? this.name,
      dosage: dosage ?? this.dosage,
      form: form ?? this.form,
      instructions: instructions ?? this.instructions,
      times: times ?? this.times,
      startDate: startDate ?? this.startDate,
      endDate: endDate != null ? endDate() : this.endDate,
      remindersEnabled: remindersEnabled ?? this.remindersEnabled,
      colorIndex: colorIndex ?? this.colorIndex,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'dosage': dosage,
        'form': form.name,
        'instructions': instructions,
        'times': times,
        'startDate': startDate.toIso8601String(),
        'endDate': endDate?.toIso8601String(),
        'remindersEnabled': remindersEnabled,
        'colorIndex': colorIndex,
      };

  factory Medication.fromJson(Map<String, dynamic> json) => Medication(
        id: json['id'] as String,
        name: json['name'] as String,
        dosage: json['dosage'] as String,
        form: MedicationForm.values.byName(json['form'] as String? ?? 'tablet'),
        instructions: json['instructions'] as String? ?? '',
        times: (json['times'] as List).cast<num>().map((e) => e.toInt()).toList()..sort(),
        startDate: DateTime.parse(json['startDate'] as String),
        endDate: json['endDate'] == null ? null : DateTime.parse(json['endDate'] as String),
        remindersEnabled: json['remindersEnabled'] as bool? ?? true,
        colorIndex: (json['colorIndex'] as num?)?.toInt() ?? 0,
      );
}

/// Registo de uma toma efetuada.
class DoseLog implements Entity {
  DoseLog({
    required this.medicationId,
    required DateTime date,
    required this.minutes,
    required this.takenAt,
  }) : date = dateOnly(date);

  final String medicationId;
  final DateTime date;
  final int minutes;
  final DateTime takenAt;

  static String keyFor(String medicationId, DateTime date, int minutes) {
    final d = dateOnly(date);
    final day = '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    return '$medicationId|$day|$minutes';
  }

  @override
  String get id => keyFor(medicationId, date, minutes);

  @override
  Map<String, dynamic> toJson() => {
        'id': id,
        'medicationId': medicationId,
        'date': date.toIso8601String(),
        'minutes': minutes,
        'takenAt': takenAt.toIso8601String(),
      };

  factory DoseLog.fromJson(Map<String, dynamic> json) => DoseLog(
        medicationId: json['medicationId'] as String,
        date: DateTime.parse(json['date'] as String),
        minutes: (json['minutes'] as num).toInt(),
        takenAt: DateTime.parse(json['takenAt'] as String),
      );
}

/// Uma toma prevista num dia concreto (calculada, não persistida).
class ScheduledDose {
  const ScheduledDose({
    required this.medication,
    required this.day,
    required this.minutes,
    required this.taken,
  });

  final Medication medication;
  final DateTime day;
  final int minutes;
  final bool taken;

  DateTime get dateTime => dateOnly(day).add(Duration(minutes: minutes));

  String get key => DoseLog.keyFor(medication.id, day, minutes);

  /// Passou a hora (com 1 h de tolerância) e não foi tomada.
  bool isMissed(DateTime now) => !taken && now.isAfter(dateTime.add(const Duration(hours: 1)));
}

/// Tomas previstas para [day], ordenadas por hora.
List<ScheduledDose> dosesForDay(
  List<Medication> medications,
  Iterable<DoseLog> logs,
  DateTime day,
) {
  final taken = {for (final log in logs) log.id};
  final doses = <ScheduledDose>[
    for (final med in medications)
      if (med.isActiveOn(day))
        for (final minutes in med.times)
          ScheduledDose(
            medication: med,
            day: dateOnly(day),
            minutes: minutes,
            taken: taken.contains(DoseLog.keyFor(med.id, day, minutes)),
          ),
  ];
  doses.sort((a, b) {
    final byTime = a.minutes.compareTo(b.minutes);
    return byTime != 0 ? byTime : a.medication.name.compareTo(b.medication.name);
  });
  return doses;
}

/// Percentagem (0–1) de tomas efetuadas nos últimos [days] dias,
/// contando apenas as tomas cuja hora já passou. `null` se não houver nenhuma.
double? adherence(
  List<Medication> medications,
  Iterable<DoseLog> logs,
  DateTime now, {
  int days = 7,
}) {
  var due = 0;
  var done = 0;
  for (var i = 0; i < days; i++) {
    final day = dateOnly(now).subtract(Duration(days: i));
    for (final dose in dosesForDay(medications, logs, day)) {
      if (dose.dateTime.isAfter(now)) continue;
      due++;
      if (dose.taken) done++;
    }
  }
  return due == 0 ? null : done / due;
}
