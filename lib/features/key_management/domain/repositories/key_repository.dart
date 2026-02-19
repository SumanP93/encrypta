import 'package:dartz/dartz.dart';
import 'package:encrypta/core/error/failures.dart';
import 'package:encrypta/features/key_management/domain/entities/encryption_key.dart';

abstract class KeyRepository {
  Future<Either<Failure, EncryptionKey>> generateAndSaveKey();
  Future<Either<Failure, EncryptionKey?>> getLastUsedKey();
  // No save method exposed, generation implies saving
}
