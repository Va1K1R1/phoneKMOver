import 'package:flutter/services.dart';

class KeyCodeMapper {
  /// Maps Flutter LogicalKeyboardKey to Android KeyCodes.
  static int? getAndroidKeyCode(LogicalKeyboardKey key) {
    // 1. Check if it's already an Android key code (Flutter often provides it in [keyId])
    // The keyId for Android is usually 0x1100000000 + keyCode.
    if ((key.keyId & 0xFF00000000) == 0x1100000000) {
      return key.keyId & 0xFFFFFFFF;
    }

    // 2. Manual mapping for common keys if the above fails or for cross-platform consistency
    final mapping = {
      LogicalKeyboardKey.keyA: 29,
      LogicalKeyboardKey.keyB: 30,
      LogicalKeyboardKey.keyC: 31,
      LogicalKeyboardKey.keyD: 32,
      LogicalKeyboardKey.keyE: 33,
      LogicalKeyboardKey.keyF: 34,
      LogicalKeyboardKey.keyG: 35,
      LogicalKeyboardKey.keyH: 36,
      LogicalKeyboardKey.keyI: 37,
      LogicalKeyboardKey.keyJ: 38,
      LogicalKeyboardKey.keyK: 39,
      LogicalKeyboardKey.keyL: 40,
      LogicalKeyboardKey.keyM: 41,
      LogicalKeyboardKey.keyN: 42,
      LogicalKeyboardKey.keyO: 43,
      LogicalKeyboardKey.keyP: 44,
      LogicalKeyboardKey.keyQ: 45,
      LogicalKeyboardKey.keyR: 46,
      LogicalKeyboardKey.keyS: 47,
      LogicalKeyboardKey.keyT: 48,
      LogicalKeyboardKey.keyU: 49,
      LogicalKeyboardKey.keyV: 50,
      LogicalKeyboardKey.keyW: 51,
      LogicalKeyboardKey.keyX: 52,
      LogicalKeyboardKey.keyY: 53,
      LogicalKeyboardKey.keyZ: 54,
      
      LogicalKeyboardKey.digit0: 7,
      LogicalKeyboardKey.digit1: 8,
      LogicalKeyboardKey.digit2: 9,
      LogicalKeyboardKey.digit3: 10,
      LogicalKeyboardKey.digit4: 11,
      LogicalKeyboardKey.digit5: 12,
      LogicalKeyboardKey.digit6: 13,
      LogicalKeyboardKey.digit7: 14,
      LogicalKeyboardKey.digit8: 15,
      LogicalKeyboardKey.digit9: 16,

      LogicalKeyboardKey.space: 62,
      LogicalKeyboardKey.enter: 66,
      LogicalKeyboardKey.escape: 111,
      LogicalKeyboardKey.tab: 61,
      LogicalKeyboardKey.backspace: 67,
      
      LogicalKeyboardKey.shiftLeft: 59,
      LogicalKeyboardKey.shiftRight: 60,
      LogicalKeyboardKey.controlLeft: 113,
      LogicalKeyboardKey.controlRight: 114,
      LogicalKeyboardKey.altLeft: 57,
      LogicalKeyboardKey.altRight: 58,
      
      LogicalKeyboardKey.arrowUp: 19,
      LogicalKeyboardKey.arrowDown: 20,
      LogicalKeyboardKey.arrowLeft: 21,
      LogicalKeyboardKey.arrowRight: 22,

      LogicalKeyboardKey.f1: 131,
      LogicalKeyboardKey.f2: 132,
      LogicalKeyboardKey.f3: 133,
      LogicalKeyboardKey.f4: 134,
      LogicalKeyboardKey.f5: 135,
      LogicalKeyboardKey.f6: 136,
      LogicalKeyboardKey.f7: 137,
      LogicalKeyboardKey.f8: 138,
      LogicalKeyboardKey.f9: 139,
      LogicalKeyboardKey.f10: 140,
      LogicalKeyboardKey.f11: 141,
      LogicalKeyboardKey.f12: 142,
    };

    return mapping[key];
  }

  /// Special constants for non-standard inputs
  static const int mouseLeftClick = -1;
  static const int mouseRightClick = -2;
  static const int mouseMiddleClick = -3;
  static const int mouseMove = -4;

  static String getLabel(int keyCode, String? defaultLabel) {
    if (keyCode == mouseLeftClick) return 'L-Click';
    if (keyCode == mouseRightClick) return 'R-Click';
    if (keyCode == mouseMiddleClick) return 'M-Click';
    if (keyCode == mouseMove) return 'Mouse-M';
    return defaultLabel ?? 'Key $keyCode';
  }
}
