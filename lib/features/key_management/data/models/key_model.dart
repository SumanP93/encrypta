import 'package:encrypt/encrypt.dart';
import 'package:encrypta/features/key_management/domain/entities/encryption_key.dart';

class KeyModel extends EncryptionKey {
  const KeyModel({super.id, required super.key, required super.iv, required super.createdAt});

  factory KeyModel.fromJson(Map<String, dynamic> json) {
    return KeyModel(
      id: json['id'] as int?,
      key: Key.fromBase64(json['key_value'] as String),
      iv: IV.fromBase64(json['iv_value'] as String),
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id, // May be null if not yet saved
      'key_value': key.base64,
      'iv_value': iv.base64,
      'created_at': createdAt.toIso8601String(),
    };
  }

  // To map without ID for insertion
  Map<String, dynamic> toJsonForInsert() {
    return {'key_value': key.base64, 'iv_value': iv.base64, 'created_at': createdAt.toIso8601String()};
  }

  factory KeyModel.fromEntity(EncryptionKey entity) {
    return KeyModel(id: entity.id, key: entity.key, iv: entity.iv, createdAt: entity.createdAt);
  }
}
