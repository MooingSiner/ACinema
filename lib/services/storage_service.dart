import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/family_profile.dart';
import '../models/server_config.dart';

class StorageService {
  static const _profilesKey = 'acinema_profiles_v1';
  static const _activeProfileKey = 'acinema_active_profile_v1';
  static const _serverConfigKey = 'acinema_server_config_v1';
  static const _themeModeKey = 'acinema_theme_mode_v1';
  static const _largeTextKey = 'acinema_large_text_v1';

  Future<List<FamilyProfile>> loadProfiles() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_profilesKey);
    if (raw == null || raw.isEmpty) {
      return FamilyProfile.defaultProfiles();
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        final profiles = decoded
            .whereType<Map>()
            .map((e) => FamilyProfile.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        if (profiles.isNotEmpty) return profiles;
      }
    } catch (_) {
      // Fall back to default family profiles if stored JSON is corrupted.
    }
    return FamilyProfile.defaultProfiles();
  }

  Future<void> saveProfiles(List<FamilyProfile> profiles) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(profiles.map((p) => p.toJson()).toList());
    await prefs.setString(_profilesKey, encoded);
  }

  Future<String?> loadActiveProfileId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_activeProfileKey);
  }

  Future<void> saveActiveProfileId(String? id) async {
    final prefs = await SharedPreferences.getInstance();
    if (id == null) {
      await prefs.remove(_activeProfileKey);
    } else {
      await prefs.setString(_activeProfileKey, id);
    }
  }

  Future<ServerConfig> loadServerConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_serverConfigKey);
    if (raw == null || raw.isEmpty) {
      return const ServerConfig();
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return ServerConfig.fromJson(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {
      // Ignore malformed saved config.
    }
    return const ServerConfig();
  }

  Future<void> saveServerConfig(ServerConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_serverConfigKey, jsonEncode(config.toJson()));
  }

  Future<ThemeMode> loadThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_themeModeKey);
    if (raw == 'light') return ThemeMode.light;
    return ThemeMode.dark;
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _themeModeKey,
      mode == ThemeMode.light ? 'light' : 'dark',
    );
  }

  Future<bool> loadLargeTextMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_largeTextKey) ?? false;
  }

  Future<void> saveLargeTextMode(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_largeTextKey, enabled);
  }
}
