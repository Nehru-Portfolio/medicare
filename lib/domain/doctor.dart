/// Médico disponível para marcação de consultas.
class Doctor {
  const Doctor({
    required this.id,
    required this.name,
    required this.specialty,
    required this.location,
  });

  final String id;
  final String name;
  final String specialty;
  final String location;
}
