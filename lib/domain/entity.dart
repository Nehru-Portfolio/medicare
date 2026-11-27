/// Base de todas as entidades persistidas.
///
/// Cada entidade tem um [id] único e sabe serializar-se para JSON.
/// O mesmo formato serve para o armazenamento local (demo) e, mais tarde,
/// para os documentos do Firestore.
abstract interface class Entity {
  String get id;

  Map<String, dynamic> toJson();
}

/// Remove a componente horária de uma data (meia-noite local).
DateTime dateOnly(DateTime value) => DateTime(value.year, value.month, value.day);

/// Hash FNV-1a de 32 bits: estável entre execuções e plataformas
/// (ao contrário de `String.hashCode`). Usado para ids de notificações.
int stableHash(String input) {
  var hash = 0x811c9dc5;
  for (final unit in input.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return hash;
}
