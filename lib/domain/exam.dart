import 'entity.dart';

enum ExamCategory {
  blood('Análises clínicas'),
  imaging('Imagiologia'),
  cardio('Cardiologia'),
  urine('Urina');

  const ExamCategory(this.label);
  final String label;
}

enum ResultFlag { low, normal, high }

/// Um valor medido num exame, com o intervalo de referência.
class ExamResult {
  const ExamResult({
    required this.name,
    required this.value,
    required this.unit,
    this.refMin,
    this.refMax,
  });

  final String name;
  final double value;
  final String unit;
  final double? refMin;
  final double? refMax;

  ResultFlag get flag {
    if (refMin != null && value < refMin!) return ResultFlag.low;
    if (refMax != null && value > refMax!) return ResultFlag.high;
    return ResultFlag.normal;
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'value': value,
        'unit': unit,
        'refMin': refMin,
        'refMax': refMax,
      };

  factory ExamResult.fromJson(Map<String, dynamic> json) => ExamResult(
        name: json['name'] as String,
        value: (json['value'] as num).toDouble(),
        unit: json['unit'] as String,
        refMin: (json['refMin'] as num?)?.toDouble(),
        refMax: (json['refMax'] as num?)?.toDouble(),
      );
}

/// Exame médico do histórico do utilizador.
class Exam implements Entity {
  const Exam({
    required this.id,
    required this.title,
    required this.category,
    required this.date,
    required this.lab,
    required this.requestedBy,
    this.results = const [],
    this.report = '',
  });

  @override
  final String id;
  final String title;
  final ExamCategory category;
  final DateTime date;
  final String lab;
  final String requestedBy;
  final List<ExamResult> results;

  /// Relatório/observações (ex.: exames de imagem sem valores numéricos).
  final String report;

  int get abnormalCount => results.where((r) => r.flag != ResultFlag.normal).length;

  @override
  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category.name,
        'date': date.toIso8601String(),
        'lab': lab,
        'requestedBy': requestedBy,
        'results': [for (final r in results) r.toJson()],
        'report': report,
      };

  factory Exam.fromJson(Map<String, dynamic> json) => Exam(
        id: json['id'] as String,
        title: json['title'] as String,
        category: ExamCategory.values.byName(json['category'] as String),
        date: DateTime.parse(json['date'] as String),
        lab: json['lab'] as String,
        requestedBy: json['requestedBy'] as String,
        results: [
          for (final r in (json['results'] as List? ?? const []))
            ExamResult.fromJson((r as Map).cast<String, dynamic>()),
        ],
        report: json['report'] as String? ?? '',
      );
}
