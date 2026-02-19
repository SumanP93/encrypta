import 'package:dartz/dartz.dart';
import 'package:encrypt/encrypt.dart';
import 'package:encrypta/core/error/failures.dart';
import 'package:encrypta/core/usecases/usecase.dart';
// Shared models
import 'package:encrypta/features/file_crypto/data/models/crypto_models.dart';
// Shared repo
import 'package:encrypta/features/file_crypto/domain/repositories/crypto_repository.dart';
import 'package:equatable/equatable.dart';

class DecryptFile implements StreamUseCase<FileProgress, DecryptFileParams> {
  final CryptoRepository repository;

  DecryptFile(this.repository);

  @override
  Stream<Either<Failure, FileProgress>> call(DecryptFileParams params) {
    // Basic path validation
    if (params.inputPath.isEmpty || params.outputPath.isEmpty) {
      return Stream.value(Left(FileSystemFailure("Input or output path cannot be empty.")));
    }
    if (params.inputPath == params.outputPath) {
      return Stream.value(Left(FileSystemFailure("Input and output paths cannot be the same.")));
    }
    // Add check: Input file for decryption should likely exist (handled better in datasource/isolate)
    // File(params.inputPath).exists() // Avoid file IO in use case if possible

    // The IV passed here is not directly used for decryption itself,
    // as the correct IV must be read from the input file.
    // However, it's kept for consistency in the Params structure.
    return repository.decryptFile(params.inputPath, params.outputPath, params.key, params.iv);
  }
}

class DecryptFileParams extends Equatable {
  final String inputPath;
  final String outputPath;
  final Key key;
  final IV iv; // IV provided here is mainly for param consistency

  const DecryptFileParams({required this.inputPath, required this.outputPath, required this.key, required this.iv});

  @override
  List<Object?> get props => [inputPath, outputPath, key.base64, iv.base64];
}
