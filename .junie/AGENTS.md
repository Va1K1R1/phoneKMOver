# Developer Guide: FPS KeyMapper

This document provides essential development and configuration information for the **FPS KeyMapper** project. It is intended for advanced developers who are familiar with Flutter and Android development.

---

## 1. Build & Configuration Instructions

The project follows a standard Flutter-Android architecture. To set up the project from scratch, follow these steps:

### 1.1 Flutter Project Initialization
- Ensure Flutter SDK version `3.0.0` or higher is installed.
- Initialize the project: `flutter create --org com.example.keymapper controllwkey`
- Configure `pubspec.yaml` with the following key dependencies:
  - `shared_preferences`, `provider`, `permission_handler`, `flutter_overlay_window`, `image_picker`, `uuid`, `path_provider`.

### 1.2 Android Native Configuration
- **Android SDK:** `minSdk 26` (Android 8.0), `targetSdk 34` (Android 14).
- **Required Permissions:** Add the following to `AndroidManifest.xml`:
  - `SYSTEM_ALERT_WINDOW` (Overlay)
  - `BIND_ACCESSIBILITY_SERVICE` (Input Interception)
  - `FOREGROUND_SERVICE` (Persistent Service)
  - `RECEIVE_BOOT_COMPLETED` (Auto-restart)
- **Accessibility Service:** Register `KeyMapperAccessibilityService` in the manifest and provide an `accessibility_service_config.xml` with `canPerformGestures` and `canRequestFilterKeyEvents` enabled.

---

## 2. Testing Information

Testing is split into Dart unit/integration tests and Native Android instrumented tests.

### 2.1 Dart Unit Tests
- **Focus:** Model serialization/deserialization and repository logic.
- **Command:** `flutter test`
- **Guidelines:** Every new model field must be added to both `toJson()` and `fromJson()`, and a corresponding test case must be added to the serialization test suite to prevent field drift.

### 2.2 Native Instrumented Tests
- **Focus:** Accessibility service key interception and touch injection.
- **Command:** `./gradlew connectedAndroidTest` (requires a connected device/emulator).
- **Guidelines:** Use Mockito to verify that `dispatchGesture()` is called with the correct `GestureDescription` when simulated key events are dispatched.

### 2.3 Verified Test Example
The following test demonstrates the serialization/deserialization logic for the `KeyMapping` model:

```dart
// test/key_mapping_test.dart
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:controllwkey/models/key_mapping.dart';

void main() {
  group('KeyMapping Serialization', () {
    test('round-trip serialization/deserialization', () {
      final mapping = KeyMapping(
        keyCode: 87, // 'W' key
        keyLabel: 'W',
        x: 100.0,
        y: 200.0,
        actionType: ActionType.tap,
      );

      final json = mapping.toJson();
      final decodedMapping = KeyMapping.fromJson(json);

      expect(decodedMapping.id, mapping.id);
      expect(decodedMapping.keyCode, mapping.keyCode);
      expect(decodedMapping.keyLabel, mapping.keyLabel);
      expect(decodedMapping.actionType, ActionType.tap);
    });
  });
}
```

---

## 3. Additional Development Information

### 3.1 Architectural Patterns
- **Flutter:** Use **Provider** or **Riverpod** for state management. Follow a clean architecture with separate models, services, and repositories.
- **Native Android (Kotlin):** Use **MVVM** pattern. Ensure all `MethodChannel` calls are handled on the main looper using `Handler(Looper.getMainLooper())`.

### 3.2 MethodChannel API Contract
The main communication channel is `keymapper/service`. Key methods include:
- `setMappings`: Pushes the full mapping list to the native service.
- `setActive`: Enables or disables input interception.
- `setJoystickConfig` & `setMouseConfig`: Updates real-time parameters for complex input types.

### 3.3 Key Risks & Debugging
- **Touch Latency:** Aim for ≤ 16 ms latency from key event to touch injection. Monitor this using `SystemClock.elapsedRealtimeNanos()` in the native layer.
- **OEM Overlay Blocking:** Devices from Samsung, Xiaomi, or Huawei may require additional manual settings to allow overlays. Provide clear instructions in the onboarding flow.
- **Anti-Cheat:** Be aware that some games may detect Accessibility-injected touches as non-human input.
