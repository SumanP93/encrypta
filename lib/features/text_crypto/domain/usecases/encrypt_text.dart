import 'package:dartz/dartz.dart';
import 'package:encrypt/encrypt.dart';
import 'package:encrypta/core/error/failures.dart';
import 'package:encrypta/core/usecases/usecase.dart';
import 'package:encrypta/features/file_crypto/domain/repositories/crypto_repository.dart'; // Use shared repo
import 'package:equatable/equatable.dart';

class EncryptText implements UseCase<String, EncryptTextParams> {
  final CryptoRepository repository;
  EncryptText(this.repository);

  @override
  Future<Either<Failure, String>> call(EncryptTextParams params) async {
    return await repository.encryptText(params.plainText, params.key, params.iv);
  }
}

class EncryptTextParams extends Equatable {
  final String plainText;
  final Key key;
  final IV iv;

  const EncryptTextParams({required this.plainText, required this.key, required this.iv});

  @override
  List<Object?> get props => [plainText, key.base64, iv.base64]; // Use base64 for comparison
}
