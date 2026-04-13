import 'package:flutter_test/flutter_test.dart';
import 'package:controllwkey/models/game_profile.dart';
import 'package:controllwkey/models/key_mapping.dart';

void main() {
  group('GameProfile Serialization', () {
    test('round-trip serialization/deserialization', () {
      final mapping = KeyMapping(
        keyCode: 87,
        keyLabel: 'W',
        x: 100.0,
        y: 200.0,
        actionType: ActionType.tap,
      );

      final profile = GameProfile(
        name: 'PUBG Mobile',
        packageName: 'com.tencent.ig',
        mappings: [mapping],
      );

      final json = profile.toJson();
      final decodedProfile = GameProfile.fromJson(json);

      expect(decodedProfile.id, profile.id);
      expect(decodedProfile.name, profile.name);
      expect(decodedProfile.packageName, profile.packageName);
      expect(decodedProfile.mappings.length, 1);
      expect(decodedProfile.mappings[0].keyLabel, 'W');
      expect(decodedProfile.lastModified.toIso8601String(),
          profile.lastModified.toIso8601String());
    });
  });
}
