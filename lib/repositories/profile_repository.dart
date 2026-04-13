import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/game_profile.dart';
import '../models/key_mapping.dart';

class ProfileRepository {
  static const String _storageKey = 'fps_keymapper_profiles';
  static const String _tempKey = 'fps_keymapper_profiles_temp';
  static const String _backupKey = 'fps_keymapper_profiles_backup';

  final SharedPreferences _prefs;

  ProfileRepository(this._prefs);

  Future<List<GameProfile>> loadAll() async {
    // Try to restore if main is missing but temp exists (crash during save)
    if (!_prefs.containsKey(_storageKey) && _prefs.containsKey(_tempKey)) {
      await _restoreFromTemp();
    }

    final String? jsonStr = _prefs.getString(_storageKey);
    if (jsonStr == null || jsonStr.isEmpty) {
      return [];
    }

    try {
      final List<dynamic> decoded = jsonDecode(jsonStr);
      return decoded.map((item) => GameProfile.fromJson(item)).toList();
    } catch (e) {
      // If primary is corrupt, try backup
      return await restore();
    }
  }

  Future<void> saveAll(List<GameProfile> profiles) async {
    final String jsonStr = jsonEncode(profiles.map((p) => p.toJson()).toList());

    // 1. Write to temp
    await _prefs.setString(_tempKey, jsonStr);

    // 2. Verify (simple check if it's the same)
    final String? verified = _prefs.getString(_tempKey);
    if (verified != jsonStr) {
      throw Exception('Verification failed during atomic write');
    }

    // 3. Backup current working state before overwriting
    await backup();

    // 4. Overwrite primary
    await _prefs.setString(_storageKey, jsonStr);

    // 5. Clear temp
    await _prefs.remove(_tempKey);
  }

  Future<void> backup() async {
    final String? current = _prefs.getString(_storageKey);
    if (current != null) {
      await _prefs.setString(_backupKey, current);
    }
  }

  Future<List<GameProfile>> restore() async {
    final String? backupStr = _prefs.getString(_backupKey);
    if (backupStr == null || backupStr.isEmpty) {
      return [];
    }

    try {
      final List<dynamic> decoded = jsonDecode(backupStr);
      final profiles = decoded.map((item) => GameProfile.fromJson(item)).toList();
      // If we successfully restored, put it back to primary
      await _prefs.setString(_storageKey, backupStr);
      return profiles;
    } catch (e) {
      return [];
    }
  }

  Future<void> _restoreFromTemp() async {
    final String? temp = _prefs.getString(_tempKey);
    if (temp != null) {
      await _prefs.setString(_storageKey, temp);
      await _prefs.remove(_tempKey);
    }
  }

  // --- Export/Import ---

  Future<String> exportToJson(GameProfile profile) async {
    final String jsonStr = jsonEncode(profile.toJson());
    final Directory? downloadsDir = await _getDownloadsDirectory();
    if (downloadsDir == null) {
      throw Exception('Could not access Downloads directory');
    }

    final File file = File('${downloadsDir.path}/${profile.name}_${profile.id}.json');
    await file.writeAsString(jsonStr);
    return file.path;
  }

  Future<GameProfile> importFromJson(String filePath) async {
    final File file = File(filePath);
    if (!await file.exists()) {
      throw Exception('File does not exist');
    }

    final String jsonStr = await file.readAsString();
    final dynamic decoded = jsonDecode(jsonStr);

    if (!isValidProfile(decoded)) {
      throw Exception('Invalid profile schema');
    }

    return GameProfile.fromJson(decoded);
  }

  bool isValidProfile(dynamic json) {
    if (json is! Map<String, dynamic>) return false;

    // Check required top-level fields
    if (json['id'] is! String ||
        json['name'] is! String ||
        json['mappings'] is! List) {
      return false;
    }

    // Check mappings
    for (final mapping in json['mappings']) {
      if (mapping is! Map<String, dynamic>) return false;
      if (mapping['keyCode'] is! int ||
          mapping['keyLabel'] is! String ||
          mapping['x'] is! num ||
          mapping['y'] is! num ||
          mapping['actionType'] is! String) {
        return false;
      }

      // Validate actionType enum
      final actionTypeStr = mapping['actionType'] as String;
      if (!ActionType.values.any((e) => e.name == actionTypeStr)) {
        return false;
      }

      // Validate joystickDirection if present
      if (mapping['joystickDirection'] != null) {
        final dirStr = mapping['joystickDirection'] as String;
        if (!JoystickDirection.values.any((e) => e.name == dirStr)) {
          return false;
        }
      }
    }

    return true;
  }

  Future<Directory?> _getDownloadsDirectory() async {
    if (Platform.isAndroid) {
      // Common way to get external storage downloads
      return Directory('/storage/emulated/0/Download');
    } else {
      return getDownloadsDirectory();
    }
  }
}
