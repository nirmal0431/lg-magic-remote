import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/tv_device.dart';

/// Abstraction for persisting paired TVs (with client-keys) and preferences.
abstract class TvStorage {
  Future<List<TvDevice>> loadSavedTvs();
  Future<void> saveTvs(List<TvDevice> tvs);
  Future<RemotePreferences> loadPreferences();
  Future<void> savePreferences(RemotePreferences prefs);
}

class SharedPrefsTvStorage implements TvStorage {
  static const _keySavedTvs = 'lg_magic_remote_saved_tvs_v1';
  static const _keyPreferences = 'lg_magic_remote_prefs_v1';

  @override
  Future<List<TvDevice>> loadSavedTvs() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keySavedTvs);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(TvDevice.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  @override
  Future<void> saveTvs(List<TvDevice> tvs) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(tvs.map((t) => t.toJson()).toList());
    await prefs.setString(_keySavedTvs, encoded);
  }

  @override
  Future<RemotePreferences> loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyPreferences);
    if (raw == null || raw.isEmpty) return const RemotePreferences();
    try {
      return RemotePreferences.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return const RemotePreferences();
    }
  }

  @override
  Future<void> savePreferences(RemotePreferences preferences) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyPreferences, jsonEncode(preferences.toJson()));
  }
}

/// Lightweight in-memory storage used in tests.
class InMemoryTvStorage implements TvStorage {
  List<TvDevice> _tvs = [];
  RemotePreferences _prefs = const RemotePreferences();

  @override
  Future<List<TvDevice>> loadSavedTvs() async => List<TvDevice>.from(_tvs);

  @override
  Future<void> saveTvs(List<TvDevice> tvs) async {
    _tvs = List<TvDevice>.from(tvs);
  }

  @override
  Future<RemotePreferences> loadPreferences() async => _prefs;

  @override
  Future<void> savePreferences(RemotePreferences prefs) async {
    _prefs = prefs;
  }
}
