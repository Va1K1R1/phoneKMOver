import 'package:flutter/services.dart';
import '../models/key_mapping.dart';
import '../models/game_profile.dart';

class AccessibilityBridge {
  static const MethodChannel _channel = MethodChannel('keymapper/service');
  static const EventChannel _eventChannel = EventChannel('keymapper/events');

  Stream<dynamic> get eventStream => _eventChannel.receiveBroadcastStream();

  Future<void> setMappings(String profileName, List<KeyMapping> mappings) async {
    final payload = {
      'profileName': profileName,
      'mappings': mappings.map((m) => m.toJson()).toList(),
    };
    await _channel.invokeMethod('setMappings', payload);
  }

  Future<void> setActive(bool active) async {
    await _channel.invokeMethod('setActive', active);
  }

  Future<void> setMouseConfig(KeyMapping mouseMapping, {double globalSensitivity = 1.0}) async {
    await _channel.invokeMethod('setMouseConfig', {
      'x': mouseMapping.x,
      'y': mouseMapping.y,
      'mouseSensitivity': (mouseMapping.mouseSensitivity ?? 1.0) * globalSensitivity,
      'invertY': mouseMapping.invertY ?? false,
    });
  }

  Future<Map<String, bool>> checkPermissions() async {
    final result = await _channel.invokeMapMethod<String, bool>('checkPermissions');
    return result ?? {'overlay': false, 'accessibility': false};
  }

  Future<void> openOverlaySettings() async {
    await _channel.invokeMethod('openOverlaySettings');
  }

  Future<void> openAccessibilitySettings() async {
    await _channel.invokeMethod('openAccessibilitySettings');
  }

  Future<void> setAutoSwitchProfiles(List<GameProfile> profiles) async {
    final payload = profiles.map((p) => p.toJson()).toList();
    await _channel.invokeMethod('setAutoSwitchProfiles', payload);
  }
}
