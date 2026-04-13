import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:controllwkey/models/game_profile.dart';
import 'package:controllwkey/repositories/profile_repository.dart';
import 'package:controllwkey/services/profile_notifier.dart';

void main() {
  late SharedPreferences prefs;
  late ProfileRepository repository;
  late ProfileNotifier notifier;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    repository = ProfileRepository(prefs);
    notifier = ProfileNotifier(repository);
  });

  group('Data Layer Integration Tests', () {
    test('D-009: Create -> Save -> Reload -> Verify', () async {
      // 1. Create a profile
      const profileName = 'Test Profile';
      await notifier.createProfile(profileName);
      
      final createdId = notifier.profiles.first.id;
      expect(notifier.profiles.length, 1);
      expect(notifier.profiles.first.name, profileName);

      // 2. Simulate app restart by re-initializing
      final newRepository = ProfileRepository(prefs);
      final newNotifier = ProfileNotifier(newRepository);
      await newNotifier.loadProfiles();

      // 3. Verify data intact
      expect(newNotifier.profiles.length, 1);
      expect(newNotifier.profiles.first.id, createdId);
      expect(newNotifier.profiles.first.name, profileName);
    });

    test('D-009: Atomic write ensures data integrity (simulated)', () async {
      await notifier.createProfile('Original');
      
      // Simulate partial write failure by putting something in temp
      await prefs.setString('fps_keymapper_profiles_temp', '[{"id":"temp","name":"Corrupt"}]');
      await prefs.remove('fps_keymapper_profiles'); // Main gone
      
      final newRepository = ProfileRepository(prefs);
      final profiles = await newRepository.loadAll();
      
      // Should have restored from temp
      expect(profiles.length, 1);
      expect(profiles.first.name, 'Corrupt');
    });

    test('D-010: Export -> Clear -> Import -> Verify Identical', () async {
      await notifier.createProfile('To Export');
      final original = notifier.profiles.first;

      // Simulate export (json string)
      final jsonStr = jsonEncode(original.toJson());
      
      // Simulate import
      final decoded = jsonDecode(jsonStr);
      expect(repository.isValidProfile(decoded), true);
      
      final imported = GameProfile.fromJson(decoded);
      expect(imported.id, original.id);
      expect(imported.name, original.name);
    });
  });

  group('Import/Export validation', () {
    test('D-007: JSON schema validator rejects malformed profiles', () {
      final malformed = {
        'id': '123',
        'name': 'Bad',
        'mappings': [
          {'keyCode': 'not-int', 'keyLabel': 'W', 'x': 0, 'y': 0, 'actionType': 'tap'}
        ]
      };
      expect(repository.isValidProfile(malformed), false);
    });

    test('D-007: JSON schema validator accepts valid profiles', () {
      final valid = {
        'id': '123',
        'name': 'Good',
        'mappings': [
          {'keyCode': 87, 'keyLabel': 'W', 'x': 0.5, 'y': 0.5, 'actionType': 'tap'}
        ]
      };
      expect(repository.isValidProfile(valid), true);
    });
  });
  });
}
