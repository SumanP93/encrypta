import 'package:dartz/dartz.dart';
import 'package:encrypt/encrypt.dart';
import 'package:encrypta/core/error/failures.dart';
import 'package:encrypta/features/file_crypto/data/models/crypto_models.dart'; // Use shared models

abstract class CryptoRepository {
  Future<Either<Failure, String>> encryptText(String plainText, Key key, IV iv);
  Future<Either<Failure, String>> decryptText(String encryptedBase64, Key key, IV iv);
  Stream<Either<Failure, FileProgress>> encryptFile(String inputPath, String outputPath, Key key, IV iv);
  Stream<Either<Failure, FileProgress>> decryptFile(String inputPath, String outputPath, Key key, IV iv);
}
