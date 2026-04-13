import 'package:flutter_test/flutter_test.dart';
import 'package:controllwkey/models/key_mapping.dart';

void main() {
  group('KeyMapping Serialization', () {
    test('round-trip serialization/deserialization for Tap', () {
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
      expect(decodedMapping.x, mapping.x);
      expect(decodedMapping.y, mapping.y);
      expect(decodedMapping.actionType, ActionType.tap);
    });

    test('round-trip for Joystick with parameters', () {
      final mapping = KeyMapping(
        keyCode: 87,
        keyLabel: 'W',
        x: 150.0,
        y: 150.0,
        actionType: ActionType.joystick,
        joystickRadius: 100.0,
      );

      final json = mapping.toJson();
      final decodedMapping = KeyMapping.fromJson(json);

      expect(decodedMapping.actionType, ActionType.joystick);
      expect(decodedMapping.joystickRadius, 100.0);
    });

    test('round-trip for Swipe with parameters', () {
      final mapping = KeyMapping(
        keyCode: 83, // 'S' key
        keyLabel: 'S',
        x: 100.0,
        y: 100.0,
        actionType: ActionType.swipe,
        swipeEndX: 200.0,
        swipeEndY: 200.0,
        swipeDurationMs: 300,
      );

      final json = mapping.toJson();
      final decodedMapping = KeyMapping.fromJson(json);

      expect(decodedMapping.actionType, ActionType.swipe);
      expect(decodedMapping.swipeEndX, 200.0);
      expect(decodedMapping.swipeEndY, 200.0);
      expect(decodedMapping.swipeDurationMs, 300);
    });
  });
}
