import 'package:dartz/dartz.dart';
import 'package:encrypt/encrypt.dart';
import 'package:encrypta/core/constants.dart';
import 'package:encrypta/core/error/exceptions.dart';
import 'package:encrypta/core/error/failures.dart';
import 'package:encrypta/core/utils/logger.dart';
import 'package:encrypta/features/key_management/data/datasources/key_local_data_source.dart';
import 'package:encrypta/features/key_management/data/models/key_model.dart';
import 'package:encrypta/features/key_management/domain/entities/encryption_key.dart';
import 'package:encrypta/features/key_management/domain/repositories/key_repository.dart';

class KeyRepositoryImpl implements KeyRepository {
  final KeyLocalDataSource localDataSource;

  KeyRepositoryImpl({required this.localDataSource});

  @override
  Future<Either<Failure, EncryptionKey>> generateAndSaveKey() async {
    try {
      final keyLength = EncryptionAlgorithm.AES.defaultKeyLength;
      final ivLength = EncryptionAlgorithm.AES.defaultIvLength;

      final newKey = Key.fromSecureRandom(keyLength);
      final newIv = IV.fromSecureRandom(ivLength);
      final now = DateTime.now();

      final keyModel = KeyModel(key: newKey, iv: newIv, createdAt: now);

      await localDataSource.cacheKey(keyModel);
      // Fetch again to get the ID assigned by DB? Optional, depends if ID is needed immediately.
      // For now, return the generated one without ID.
      logger.i('Generated and saved new key.');
      return Right(keyModel); // Returning the model which extends the entity
    } on CacheException catch (e) {
      logger.e('Failed to save generated key: ${e.message}');
      return Left(DatabaseFailure('Failed to save generated key: ${e.message}'));
    } catch (e) {
      logger.e('Unexpected error generating key: $e');
      return Left(CryptoFailure('Unexpected error generating key: $e'));
    }
  }

  @override
  Future<Either<Failure, EncryptionKey?>> getLastUsedKey() async {
    try {
      final localKey = await localDataSource.getLastKey();
      if (localKey != null) {
        logger.i('Last key retrieved.');
        return Right(localKey); // Model is an EncryptionKey
      } else {
        logger.i('No last key found.');
        return const Right(null); // Explicitly return null inside Right
      }
    } on CacheException catch (e) {
      logger.e('Failed to get last used key: ${e.message}');
      return Left(DatabaseFailure('Failed to retrieve last key: ${e.message}'));
    } catch (e) {
      logger.e('Unexpected error getting last key: $e');
      return Left(CacheFailure('Unexpected error retrieving last key: $e'));
    }
  }
}
