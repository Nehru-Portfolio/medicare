/// Perfil do utilizador. Na demo é fixo; com o Firebase virá da conta.
class UserProfile {
  const UserProfile({
    required this.name,
    required this.birthDate,
    required this.bloodType,
    required this.heightCm,
    this.allergies = const [],
    this.conditions = const [],
    this.emergencyContact = '',
  });

  final String name;
  final DateTime birthDate;
  final String bloodType;
  final double heightCm;
  final List<String> allergies;
  final List<String> conditions;
  final String emergencyContact;

  String get firstName => name.split(' ').first;

  int ageAt(DateTime now) {
    var age = now.year - birthDate.year;
    if (now.month < birthDate.month || (now.month == birthDate.month && now.day < birthDate.day)) {
      age--;
    }
    return age;
  }
}
