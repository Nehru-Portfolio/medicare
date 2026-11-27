import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/entity.dart';
import 'repository.dart';

/// Repositório guardado no dispositivo (SharedPreferences / localStorage na web).
///
/// Na primeira utilização é preenchido com os dados de demonstração ([seed]).
class LocalRepository<T extends Entity> implements Repository<T> {
  LocalRepository({
    required this.prefs,
    required this.key,
    required this.fromJson,
    required this.seed,
  });

  final SharedPreferences prefs;

  /// Chave de armazenamento (uma por coleção).
  final String key;
  final T Function(Map<String, dynamic> json) fromJson;
  final List<T> Function() seed;

  List<T>? _cache;

  String get _storageKey => 'medicare:$key';

  @override
  Future<List<T>> fetchAll() async => List.of(await _load());

  @override
  Future<void> upsert(T item) async {
    final items = await _load();
    final index = items.indexWhere((e) => e.id == item.id);
    if (index == -1) {
      items.add(item);
    } else {
      items[index] = item;
    }
    await _persist();
  }

  @override
  Future<void> delete(String id) async {
    final items = await _load();
    items.removeWhere((e) => e.id == id);
    await _persist();
  }

  Future<List<T>> _load() async {
    final cached = _cache;
    if (cached != null) return cached;

    final raw = prefs.getString(_storageKey);
    if (raw != null) {
      try {
        final list = jsonDecode(raw) as List;
        return _cache = [for (final e in list) fromJson((e as Map).cast<String, dynamic>())];
      } catch (error) {
        // Dados corrompidos ou de uma versão antiga: volta aos dados de demo.
        debugPrint('[LocalRepository:$key] dados inválidos, a repor: $error');
      }
    }
    _cache = seed();
    await _persist();
    return _cache!;
  }

  Future<void> _persist() async {
    await prefs.setString(_storageKey, jsonEncode([for (final e in _cache!) e.toJson()]));
  }

  /// Apaga todas as coleções locais (usado em "Repor dados de demonstração").
  static Future<void> clearAll(SharedPreferences prefs) async {
    for (final k in prefs.getKeys().where((k) => k.startsWith('medicare:')).toList()) {
      await prefs.remove(k);
    }
  }
}
