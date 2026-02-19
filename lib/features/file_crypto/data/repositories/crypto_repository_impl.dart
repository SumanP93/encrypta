import 'package:dartz/dartz.dart';
import 'package:encrypt/encrypt.dart';
import 'package:encrypta/core/error/exceptions.dart';
import 'package:encrypta/core/error/failures.dart';
import 'package:encrypta/features/file_crypto/data/datasources/crypto_data_source.dart';
import 'package:encrypta/features/file_crypto/data/models/crypto_models.dart';
import 'package:encrypta/features/file_crypto/domain/repositories/crypto_repository.dart';
import 'package:encrypta/core/utils/logger.dart';

class CryptoRepositoryImpl implements CryptoRepository {
  final CryptoDataSource dataSource;

  CryptoRepositoryImpl({required this.dataSource});

  @override
  Future<Either<Failure, String>> encryptText(String plainText, Key key, IV iv) async {
    try {
      final result = await dataSource.encryptText(plainText, key, iv);
      return Right(result);
    } on CryptoException catch (e) {
      return Left(CryptoFailure(e.message));
    } catch (e) {
      logger.e("Unexpected text encrypt error in repo: $e");
      return Left(CryptoFailure("Unexpected error during text encryption: $e"));
    }
  }

  @override
  Future<Either<Failure, String>> decryptText(String encryptedBase64, Key key, IV iv) async {
    try {
      final result = await dataSource.decryptText(encryptedBase64, key, iv);
      return Right(result);
    } on CryptoException catch (e) {
      return Left(CryptoFailure(e.message));
    } catch (e) {
      logger.e("Unexpected text decrypt error in repo: $e");
      return Left(CryptoFailure("Unexpected error during text decryption: $e"));
    }
  }

  @override
  Stream<Either<Failure, FileProgress>> encryptFile(String inputPath, String outputPath, Key key, IV iv) {
    return dataSource
        .encryptFile(inputPath, outputPath, key, iv)
        .map<Either<Failure, FileProgress>>((progress) {
          return Right(progress);
        })
        .handleError((error) {
          logger.e("File encryption stream error in repo: $error");
          if (error is FileSystemFailure) {
            return Left<Failure, FileProgress>(error);
          } else if (error is CryptoFailure) {
            return Left<Failure, FileProgress>(error);
          } else {
            return Left<Failure, FileProgress>(FileSystemFailure("File encryption failed: $error"));
          }
        });
  }

  @override
  Stream<Either<Failure, FileProgress>> decryptFile(String inputPath, String outputPath, Key key, IV iv) {
    return dataSource
        .decryptFile(inputPath, outputPath, key, iv)
        .map<Either<Failure, FileProgress>>((progress) {
          return Right(progress);
        })
        .handleError((error) {
          logger.e("File decryption stream error in repo: $error");
          if (error is FileSystemFailure) {
            return Left<Failure, FileProgress>(error);
          } else if (error is CryptoFailure) {
            return Left<Failure, FileProgress>(error);
          } else {
            return Left<Failure, FileProgress>(FileSystemFailure("File decryption failed: $error"));
          }
        });
  }
}
