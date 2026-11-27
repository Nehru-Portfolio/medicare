import '../domain/entity.dart';

/// Contrato de acesso a uma coleção de entidades.
///
/// Os ecrãs e o estado só conhecem esta interface. Hoje a implementação é
/// [LocalRepository] (dados guardados no dispositivo); com o Firebase basta
/// criar um `FirestoreRepository` e trocá-lo em `state/providers.dart`.
abstract interface class Repository<T extends Entity> {
  Future<List<T>> fetchAll();

  /// Cria ou substitui (pelo `id`).
  Future<void> upsert(T item);

  Future<void> delete(String id);
}
