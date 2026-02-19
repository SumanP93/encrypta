import 'package:encrypt/encrypt.dart';
import 'package:equatable/equatable.dart';

class EncryptionKey extends Equatable {
  final int? id; // Nullable for newly generated keys not yet saved
  final Key key;
  final IV iv;
  final DateTime createdAt;

  const EncryptionKey({this.id, required this.key, required this.iv, required this.createdAt});

  // Helper for display/storage
  String get keyBase64 => key.base64;
  String get ivBase64 => iv.base64;

  @override
  List<Object?> get props => [id, key.base64, iv.base64, createdAt]; // Use base64 for comparison
}
