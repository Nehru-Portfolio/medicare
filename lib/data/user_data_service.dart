import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/entity.dart';
import '../domain/user_profile.dart';
import 'seed_data.dart';

/// Coleções de cada utilizador (`users/{uid}/<nome>`).
abstract final class Collections {
  static const appointments = 'appointments';
  static const medications = 'medications';
  static const doseLogs = 'dose_logs';
  static const exams = 'exams';
  static const readings = 'readings';

  static const all = [appointments, medications, doseLogs, exams, readings];
}

/// Perfil e operações sobre todos os dados de um utilizador.
class UserDataService {
  UserDataService(this._db);

  final FirebaseFirestore _db;

  /// Limite de escritas por lote no Firestore é 500; usamos margem.
  static const _batchSize = 400;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) => _db.collection('users').doc(uid);

  /// Ignora o "não existe" vindo só da cache local (ex.: primeiro login num
  /// dispositivo novo), para não recriar por engano um perfil que existe no servidor.
  Stream<UserProfile?> watchProfile(String uid) => _userDoc(uid)
      .snapshots()
      .where((snap) => snap.exists || !snap.metadata.isFromCache)
      .map((snap) => snap.exists ? UserProfile.fromJson(snap.data()!) : null);

  Future<void> saveProfile(String uid, UserProfile profile) => _userDoc(uid).set(profile.toJson());

  /// Cria o perfil de uma conta nova (só com o nome).
  Future<void> createProfile(String uid, String name) => saveProfile(uid, UserProfile(name: name.trim()));

  /// Preenche a conta com os dados fictícios de demonstração.
  Future<void> seedDemo(String uid, DateTime now) async {
    final user = _userDoc(uid);
    final writes = <(DocumentReference<Map<String, dynamic>>, Map<String, dynamic>)>[
      (user, UserProfile.fromJson({...SeedData.profile.toJson(), 'isDemo': true}).toJson()),
      ..._entries(user, Collections.appointments, SeedData.appointments(now)),
      ..._entries(user, Collections.medications, SeedData.medications(now)),
      ..._entries(user, Collections.doseLogs, SeedData.doseLogs(now)),
      ..._entries(user, Collections.exams, SeedData.exams(now)),
      ..._entries(user, Collections.readings, SeedData.readings(now)),
    ];
    for (var i = 0; i < writes.length; i += _batchSize) {
      final batch = _db.batch();
      for (final (ref, data) in writes.skip(i).take(_batchSize)) {
        batch.set(ref, data);
      }
      await batch.commit();
    }
  }

  /// Apaga todos os dados do utilizador (coleções e perfil).
  Future<void> deleteAllData(String uid) async {
    await _deleteCollections(uid);
    await _userDoc(uid).delete();
  }

  /// Volta aos dados de demonstração iniciais.
  Future<void> resetDemo(String uid, DateTime now) async {
    await _deleteCollections(uid);
    await seedDemo(uid, now);
  }

  Future<void> _deleteCollections(String uid) async {
    for (final name in Collections.all) {
      final snapshot = await _userDoc(uid).collection(name).get();
      final docs = snapshot.docs;
      for (var i = 0; i < docs.length; i += _batchSize) {
        final batch = _db.batch();
        for (final doc in docs.skip(i).take(_batchSize)) {
          batch.delete(doc.reference);
        }
        await batch.commit();
      }
    }
  }

  Iterable<(DocumentReference<Map<String, dynamic>>, Map<String, dynamic>)> _entries(
    DocumentReference<Map<String, dynamic>> user,
    String collection,
    List<Entity> items,
  ) =>
      items.map((e) => (user.collection(collection).doc(e.id), e.toJson()));
}
