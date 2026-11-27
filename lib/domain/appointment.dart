import 'entity.dart';

enum AppointmentStatus { scheduled, completed, cancelled }

/// Consulta médica marcada pelo utilizador.
class Appointment implements Entity {
  const Appointment({
    required this.id,
    required this.doctorId,
    required this.doctorName,
    required this.specialty,
    required this.location,
    required this.dateTime,
    this.notes = '',
    this.status = AppointmentStatus.scheduled,
    this.reminderEnabled = true,
  });

  @override
  final String id;
  final String doctorId;
  final String doctorName;
  final String specialty;
  final String location;
  final DateTime dateTime;
  final String notes;
  final AppointmentStatus status;
  final bool reminderEnabled;

  /// Antecedência do lembrete de consulta.
  static const reminderLead = Duration(hours: 2);

  /// Uma consulta marcada cuja hora já passou conta como realizada.
  AppointmentStatus effectiveStatus(DateTime now) =>
      status == AppointmentStatus.scheduled && !dateTime.isAfter(now)
          ? AppointmentStatus.completed
          : status;

  bool isUpcoming(DateTime now) => effectiveStatus(now) == AppointmentStatus.scheduled;

  Appointment copyWith({
    String? doctorId,
    String? doctorName,
    String? specialty,
    String? location,
    DateTime? dateTime,
    String? notes,
    AppointmentStatus? status,
    bool? reminderEnabled,
  }) {
    return Appointment(
      id: id,
      doctorId: doctorId ?? this.doctorId,
      doctorName: doctorName ?? this.doctorName,
      specialty: specialty ?? this.specialty,
      location: location ?? this.location,
      dateTime: dateTime ?? this.dateTime,
      notes: notes ?? this.notes,
      status: status ?? this.status,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
        'id': id,
        'doctorId': doctorId,
        'doctorName': doctorName,
        'specialty': specialty,
        'location': location,
        'dateTime': dateTime.toIso8601String(),
        'notes': notes,
        'status': status.name,
        'reminderEnabled': reminderEnabled,
      };

  factory Appointment.fromJson(Map<String, dynamic> json) => Appointment(
        id: json['id'] as String,
        doctorId: json['doctorId'] as String,
        doctorName: json['doctorName'] as String,
        specialty: json['specialty'] as String,
        location: json['location'] as String,
        dateTime: DateTime.parse(json['dateTime'] as String),
        notes: json['notes'] as String? ?? '',
        status: AppointmentStatus.values.byName(json['status'] as String? ?? 'scheduled'),
        reminderEnabled: json['reminderEnabled'] as bool? ?? true,
      );
}
