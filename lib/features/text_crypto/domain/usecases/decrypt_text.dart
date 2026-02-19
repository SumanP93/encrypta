import 'package:dartz/dartz.dart';
import 'package:encrypt/encrypt.dart';
import 'package:encrypta/core/error/failures.dart';
import 'package:encrypta/core/usecases/usecase.dart';
// Use the shared CryptoRepository
import 'package:encrypta/features/file_crypto/domain/repositories/crypto_repository.dart';
import 'package:equatable/equatable.dart';

class DecryptText implements UseCase<String, DecryptTextParams> {
  final CryptoRepository repository;

  DecryptText(this.repository);

  @override
  Future<Either<Failure, String>> call(DecryptTextParams params) async {
    // Basic validation for base64 could be added here, but repo/datasource handles actual crypto errors
    if (params.encryptedBase64.isEmpty) {
      return Left(CryptoFailure("Encrypted text cannot be empty."));
    }
    // Regex check for basic Base64 characters (not foolproof validation)
    if (!RegExp(r'^[A-Za-z0-9+/=]+$').hasMatch(params.encryptedBase64)) {
      return Left(CryptoFailure("Invalid Base64 format for encrypted text."));
    }

    return await repository.decryptText(params.encryptedBase64, params.key, params.iv);
  }
}

class DecryptTextParams extends Equatable {
  final String encryptedBase64;
  final Key key;
  final IV iv;

  const DecryptTextParams({required this.encryptedBase64, required this.key, required this.iv});

  @override
  List<Object?> get props => [encryptedBase64, key.base64, iv.base64]; // Use base64 for comparison
}
