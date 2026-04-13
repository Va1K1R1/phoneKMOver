import 'package:uuid/uuid.dart';

enum ActionType {
  tap,
  hold,
  joystick,
  swipe,
  mouseMove,
}

enum JoystickDirection {
  up,
  down,
  left,
  right,
}

class KeyMapping {
  final String id;
  final int keyCode;
  final String keyLabel;
  final double x;
  final double y;
  final ActionType actionType;

  // Parameters for specific action types
  final int? holdIntervalMs;
  final double? joystickRadius;
  final JoystickDirection? joystickDirection;
  final double? swipeEndX;
  final double? swipeEndY;
  final int? swipeDurationMs;
  final double? mouseSensitivity;
  final bool? invertY;

  KeyMapping({
    String? id,
    required this.keyCode,
    required this.keyLabel,
    required this.x,
    required this.y,
    required this.actionType,
    this.holdIntervalMs,
    this.joystickRadius,
    this.joystickDirection,
    this.swipeEndX,
    this.swipeEndY,
    this.swipeDurationMs,
    this.mouseSensitivity,
    this.invertY,
  }) : id = id ?? const Uuid().v4();

  factory KeyMapping.fromJson(Map<String, dynamic> json) {
    return KeyMapping(
      id: json['id'] as String,
      keyCode: json['keyCode'] as int,
      keyLabel: json['keyLabel'] as String,
      x: (json['x'] as num).toDouble(),
      y: (json['y'] as num).toDouble(),
      actionType: ActionType.values.byName(json['actionType'] as String),
      holdIntervalMs: json['holdIntervalMs'] as int?,
      joystickRadius: (json['joystickRadius'] as num?)?.toDouble(),
      joystickDirection: json['joystickDirection'] != null 
          ? JoystickDirection.values.byName(json['joystickDirection'] as String) 
          : null,
      swipeEndX: (json['swipeEndX'] as num?)?.toDouble(),
      swipeEndY: (json['swipeEndY'] as num?)?.toDouble(),
      swipeDurationMs: json['swipeDurationMs'] as int?,
      mouseSensitivity: (json['mouseSensitivity'] as num?)?.toDouble(),
      invertY: json['invertY'] as bool?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'keyCode': keyCode,
      'keyLabel': keyLabel,
      'x': x,
      'y': y,
      'actionType': actionType.name,
      if (holdIntervalMs != null) 'holdIntervalMs': holdIntervalMs,
      if (joystickRadius != null) 'joystickRadius': joystickRadius,
      if (joystickDirection != null) 'joystickDirection': joystickDirection?.name,
      if (swipeEndX != null) 'swipeEndX': swipeEndX,
      if (swipeEndY != null) 'swipeEndY': swipeEndY,
      if (swipeDurationMs != null) 'swipeDurationMs': swipeDurationMs,
      if (mouseSensitivity != null) 'mouseSensitivity': mouseSensitivity,
      if (invertY != null) 'invertY': invertY,
    };
  }
}
