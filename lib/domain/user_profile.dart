/// Perfil do utilizador (documento `users/{uid}` no Firestore).
class UserProfile {
  const UserProfile({
    required this.name,
    this.birthDate,
    this.bloodType = '',
    this.heightCm = 0,
    this.allergies = const [],
    this.conditions = const [],
    this.emergencyContact = '',
    this.isDemo = false,
  });

  /// Usado enquanto o perfil carrega ou se ainda não existir.
  static const empty = UserProfile(name: '');

  /// Altura usada nos cálculos quando o utilizador ainda não a indicou.
  static const defaultHeightCm = 170.0;

  static const bloodTypes = ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'];

  final String name;
  final DateTime? birthDate;
  final String bloodType;

  /// 0 = desconhecida.
  final double heightCm;
  final List<String> allergies;
  final List<String> conditions;
  final String emergencyContact;

  /// Conta de demonstração (login anónimo, preenchida com dados fictícios).
  final bool isDemo;

  String get firstName => name.trim().isEmpty ? '' : name.trim().split(' ').first;

  /// Altura para cálculos (IMC, limites de peso).
  double get effectiveHeightCm => heightCm > 0 ? heightCm : defaultHeightCm;

  int? ageAt(DateTime now) {
    final birth = birthDate;
    if (birth == null) return null;
    var age = now.year - birth.year;
    if (now.month < birth.month || (now.month == birth.month && now.day < birth.day)) age--;
    return age;
  }

  UserProfile copyWith({
    String? name,
    DateTime? Function()? birthDate,
    String? bloodType,
    double? heightCm,
    List<String>? allergies,
    List<String>? conditions,
    String? emergencyContact,
  }) {
    return UserProfile(
      name: name ?? this.name,
      birthDate: birthDate != null ? birthDate() : this.birthDate,
      bloodType: bloodType ?? this.bloodType,
      heightCm: heightCm ?? this.heightCm,
      allergies: allergies ?? this.allergies,
      conditions: conditions ?? this.conditions,
      emergencyContact: emergencyContact ?? this.emergencyContact,
      isDemo: isDemo,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'birthDate': birthDate?.toIso8601String(),
        'bloodType': bloodType,
        'heightCm': heightCm,
        'allergies': allergies,
        'conditions': conditions,
        'emergencyContact': emergencyContact,
        'isDemo': isDemo,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        name: json['name'] as String? ?? '',
        birthDate: json['birthDate'] == null ? null : DateTime.tryParse(json['birthDate'] as String),
        bloodType: json['bloodType'] as String? ?? '',
        heightCm: (json['heightCm'] as num?)?.toDouble() ?? 0,
        allergies: (json['allergies'] as List? ?? const []).cast<String>(),
        conditions: (json['conditions'] as List? ?? const []).cast<String>(),
        emergencyContact: json['emergencyContact'] as String? ?? '',
        isDemo: json['isDemo'] as bool? ?? false,
      );
}
