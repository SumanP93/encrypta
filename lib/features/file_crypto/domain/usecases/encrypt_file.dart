import 'package:dartz/dartz.dart';
import 'package:encrypt/encrypt.dart';
import 'package:encrypta/core/error/failures.dart';
import 'package:encrypta/core/usecases/usecase.dart';
import 'package:encrypta/features/file_crypto/data/models/crypto_models.dart'; // Shared models
import 'package:encrypta/features/file_crypto/domain/repositories/crypto_repository.dart'; // Shared repo
import 'package:equatable/equatable.dart';

class EncryptFile implements StreamUseCase<FileProgress, EncryptFileParams> {
  final CryptoRepository repository;
  EncryptFile(this.repository);

  @override
  Stream<Either<Failure, FileProgress>> call(EncryptFileParams params) {
    // Basic path validation (more robust checks needed in real app)
    if (params.inputPath.isEmpty || params.outputPath.isEmpty) {
      return Stream.value(Left(FileSystemFailure("Input or output path cannot be empty.")));
    }
    if (params.inputPath == params.outputPath) {
      return Stream.value(Left(FileSystemFailure("Input and output paths cannot be the same.")));
    }
    return repository.encryptFile(params.inputPath, params.outputPath, params.key, params.iv);
  }
}

class EncryptFileParams extends Equatable {
  final String inputPath;
  final String outputPath;
  final Key key;
  final IV iv;

  const EncryptFileParams({required this.inputPath, required this.outputPath, required this.key, required this.iv});

  @override
  List<Object?> get props => [inputPath, outputPath, key.base64, iv.base64];
}
