import 'package:uuid/uuid.dart';
import 'key_mapping.dart';

class GameProfile {
  final String id;
  final String name;
  final String? packageName;
  final List<KeyMapping> mappings;
  final DateTime lastModified;

  GameProfile({
    String? id,
    required this.name,
    this.packageName,
    this.mappings = const [],
    DateTime? lastModified,
  })  : id = id ?? const Uuid().v4(),
        lastModified = lastModified ?? DateTime.now();

  GameProfile copyWith({
    String? name,
    String? packageName,
    List<KeyMapping>? mappings,
    DateTime? lastModified,
  }) {
    return GameProfile(
      id: id,
      name: name ?? this.name,
      packageName: packageName ?? this.packageName,
      mappings: mappings ?? this.mappings,
      lastModified: lastModified ?? DateTime.now(),
    );
  }

  factory GameProfile.fromJson(Map<String, dynamic> json) {
    return GameProfile(
      id: json['id'] as String,
      name: json['name'] as String,
      packageName: json['packageName'] as String?,
      mappings: (json['mappings'] as List<dynamic>)
          .map((m) => KeyMapping.fromJson(m as Map<String, dynamic>))
          .toList(),
      lastModified: DateTime.parse(json['lastModified'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'packageName': packageName,
      'mappings': mappings.map((m) => m.toJson()).toList(),
      'lastModified': lastModified.toIso8601String(),
    };
  }
}
