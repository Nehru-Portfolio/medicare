import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/entity.dart';
import 'repository.dart';

/// Repositório no Cloud Firestore: `users/{uid}/{collection}/{id}`.
///
/// Cada utilizador só tem acesso aos seus próprios documentos
/// (ver `firestore.rules`). O Firestore guarda uma cópia local,
/// por isso a app continua a funcionar sem internet e sincroniza depois.
class FirestoreRepository<T extends Entity> implements Repository<T> {
  FirestoreRepository({
    required FirebaseFirestore firestore,
    required String uid,
    required String collection,
    required this.fromJson,
  }) : _collection = firestore.collection('users').doc(uid).collection(collection);

  final CollectionReference<Map<String, dynamic>> _collection;
  final T Function(Map<String, dynamic> json) fromJson;

  @override
  Future<List<T>> fetchAll() async {
    final snapshot = await _collection.get();
    return [for (final doc in snapshot.docs) fromJson({...doc.data(), 'id': doc.id})];
  }

  @override
  Future<void> upsert(T item) => _collection.doc(item.id).set(item.toJson());

  @override
  Future<void> delete(String id) => _collection.doc(id).delete();
}
