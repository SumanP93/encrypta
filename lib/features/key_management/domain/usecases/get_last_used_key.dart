import 'package:dartz/dartz.dart';
import 'package:encrypta/core/error/failures.dart';
import 'package:encrypta/core/usecases/usecase.dart';
import 'package:encrypta/features/key_management/domain/entities/encryption_key.dart';
import 'package:encrypta/features/key_management/domain/repositories/key_repository.dart';

class GetLastUsedKey implements UseCase<EncryptionKey?, NoParams> {
  final KeyRepository repository;

  GetLastUsedKey(this.repository);

  @override
  Future<Either<Failure, EncryptionKey?>> call(NoParams params) async {
    return await repository.getLastUsedKey();
  }
}
