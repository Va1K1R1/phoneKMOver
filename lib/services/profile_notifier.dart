import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/game_profile.dart';
import '../repositories/profile_repository.dart';

import '../models/key_mapping.dart';
import 'accessibility_bridge.dart';

class ProfileNotifier extends ChangeNotifier {
  final ProfileRepository _repository;
  final AccessibilityBridge _accessibilityBridge;
  final _uuid = const Uuid();

  List<GameProfile> _profiles = [];
  String? _activeProfileId;

  ProfileNotifier(this._repository, this._accessibilityBridge);

  List<GameProfile> get profiles => List.unmodifiable(_profiles);
  GameProfile? get activeProfile => 
    _activeProfileId != null ? _profiles.firstWhere((p) => p.id == _activeProfileId) : null;

  Future<void> loadProfiles() async {
    _profiles = await _repository.loadAll();
    await _accessibilityBridge.setAutoSwitchProfiles(_profiles);
    notifyListeners();
  }

  Future<void> createProfile(String name, {String? packageName}) async {
    final newProfile = GameProfile(
      id: _uuid.v4(),
      name: name,
      packageName: packageName,
      mappings: [],
    );
    _profiles.add(newProfile);
    await _repository.saveAll(_profiles);
    await _accessibilityBridge.setAutoSwitchProfiles(_profiles);
    notifyListeners();
  }

  Future<void> updateProfile(GameProfile profile, {double globalMouseSensitivity = 1.0}) async {
    final index = _profiles.indexWhere((p) => p.id == profile.id);
    if (index != -1) {
      _profiles[index] = profile;
      await _repository.saveAll(_profiles);
      await _accessibilityBridge.setAutoSwitchProfiles(_profiles);
      
      // If this is the active profile, push updates to native
      if (_activeProfileId == profile.id) {
        await activateProfile(profile.id, globalMouseSensitivity: globalMouseSensitivity);
      }
      
      notifyListeners();
    }
  }

  Future<void> deleteProfile(String id) async {
    _profiles.removeWhere((p) => p.id == id);
    if (_activeProfileId == id) {
      _activeProfileId = null;
    }
    await _repository.saveAll(_profiles);
    await _accessibilityBridge.setAutoSwitchProfiles(_profiles);
    notifyListeners();
  }

  Future<void> activateProfile(String id, {double globalMouseSensitivity = 1.0}) async {
    final profile = _profiles.firstWhere((p) => p.id == id);
    _activeProfileId = id;
    
    // Push to native
    await _accessibilityBridge.setMappings(profile.name, profile.mappings);
    
    // Find mouse mapping if exists
    final mouseMappings = profile.mappings.where((m) => m.actionType == ActionType.mouseMove).toList();
    if (mouseMappings.isNotEmpty) {
      await _accessibilityBridge.setMouseConfig(mouseMappings.first, globalSensitivity: globalMouseSensitivity);
    }
    
    await _accessibilityBridge.setActive(true);
    notifyListeners();
  }

  void handleAutoSwitch(String profileName) {
    // Look up by name (assuming names are unique for simplicity)
    final profile = _profiles.firstWhere((p) => p.name == profileName, orElse: () => _profiles.first);
    if (profile != null) {
      _activeProfileId = profile.id;
      notifyListeners();
    }
  }

  Future<void> deactivateProfile() async {
    _activeProfileId = null;
    await _accessibilityBridge.setActive(false);
    notifyListeners();
  }

  Future<void> duplicateProfile(String id) async {
    final index = _profiles.indexWhere((p) => p.id == id);
    if (index != -1) {
      final original = _profiles[index];
      final copy = original.copyWith(
        id: _uuid.v4(),
        name: '${original.name} (copy)',
      );
      _profiles.add(copy);
      await _repository.saveAll(_profiles);
      notifyListeners();
    }
  }

  Future<void> importProfile(String filePath) async {
    final imported = await _repository.importFromJson(filePath);
    // Add or update? Task U-107 says "import → show success/error".
    // I'll add as new if ID doesn't exist, otherwise update.
    final index = _profiles.indexWhere((p) => p.id == imported.id);
    if (index != -1) {
      _profiles[index] = imported;
    } else {
      _profiles.add(imported);
    }
    await _repository.saveAll(_profiles);
    await _accessibilityBridge.setAutoSwitchProfiles(_profiles);
    notifyListeners();
  }
}
