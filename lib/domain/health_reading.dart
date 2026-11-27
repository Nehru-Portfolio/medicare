import 'entity.dart';

enum ReadingType {
  bloodPressure('Tensão arterial', 'mmHg'),
  glucose('Glicemia', 'mg/dL'),
  heartRate('Frequência cardíaca', 'bpm'),
  weight('Peso', 'kg');

  const ReadingType(this.label, this.unit);
  final String label;
  final String unit;
}

enum HealthStatus {
  low('Baixo'),
  normal('Normal'),
  attention('Atenção'),
  high('Alto');

  const HealthStatus(this.label);
  final String label;
}

/// Uma medição de um indicador de saúde.
class HealthReading implements Entity {
  const HealthReading({
    required this.id,
    required this.type,
    required this.value,
    required this.measuredAt,
    this.secondary,
    this.note = '',
  });

  @override
  final String id;
  final ReadingType type;

  /// Valor principal (na tensão arterial: sistólica).
  final double value;

  /// Só na tensão arterial: diastólica.
  final double? secondary;
  final DateTime measuredAt;
  final String note;

  @override
  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'value': value,
        'secondary': secondary,
        'measuredAt': measuredAt.toIso8601String(),
        'note': note,
      };

  factory HealthReading.fromJson(Map<String, dynamic> json) => HealthReading(
        id: json['id'] as String,
        type: ReadingType.values.byName(json['type'] as String),
        value: (json['value'] as num).toDouble(),
        secondary: (json['secondary'] as num?)?.toDouble(),
        measuredAt: DateTime.parse(json['measuredAt'] as String),
        note: json['note'] as String? ?? '',
      );
}

/// Índice de massa corporal.
double bmi(double weightKg, double heightCm) {
  final m = heightCm / 100;
  return weightKg / (m * m);
}

/// Classificação simplificada (adultos), apenas para fins demonstrativos.
/// Não substitui a avaliação de um profissional de saúde.
HealthStatus classifyReading(HealthReading reading, {double heightCm = 170}) {
  final v = reading.value;
  switch (reading.type) {
    case ReadingType.bloodPressure:
      final sys = v;
      final dia = reading.secondary ?? 0;
      if (sys < 90 || dia < 60) return HealthStatus.low;
      if (sys >= 140 || dia >= 90) return HealthStatus.high;
      if (sys >= 130 || dia >= 85) return HealthStatus.attention;
      return HealthStatus.normal;
    case ReadingType.glucose: // em jejum
      if (v < 70) return HealthStatus.low;
      if (v >= 126) return HealthStatus.high;
      if (v >= 100) return HealthStatus.attention;
      return HealthStatus.normal;
    case ReadingType.heartRate: // em repouso
      if (v < 50) return HealthStatus.low;
      if (v > 110) return HealthStatus.high;
      if (v < 60 || v > 100) return HealthStatus.attention;
      return HealthStatus.normal;
    case ReadingType.weight:
      final index = bmi(v, heightCm);
      if (index < 18.5) return HealthStatus.low;
      if (index >= 30) return HealthStatus.high;
      if (index >= 25) return HealthStatus.attention;
      return HealthStatus.normal;
  }
}

/// Limites de referência (para desenhar no gráfico).
({double min, double max}) normalRange(ReadingType type, {double heightCm = 170}) {
  switch (type) {
    case ReadingType.bloodPressure:
      return (min: 80, max: 130);
    case ReadingType.glucose:
      return (min: 70, max: 100);
    case ReadingType.heartRate:
      return (min: 60, max: 100);
    case ReadingType.weight:
      final m = heightCm / 100;
      return (min: 18.5 * m * m, max: 24.9 * m * m);
  }
}
