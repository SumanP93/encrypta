import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'package:encrypt/encrypt.dart';
import 'package:encrypta/core/constants.dart';
import 'package:encrypta/core/error/exceptions.dart';
import 'package:encrypta/core/error/failures.dart'; // Import Failure classes
import 'package:encrypta/core/utils/logger.dart';
import 'package:encrypta/features/file_crypto/data/models/crypto_models.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:path/path.dart' as p;

// Define operation types
enum CryptoOperation { encrypt, decrypt }

// Data class for Isolate parameters
class FileCryptoParams {
  final String inputPath;
  final String outputPath;
  final Key key;
  final IV iv;
  final CryptoOperation operation;
  final SendPort sendPort; // Port to send progress/result back

  FileCryptoParams({
    required this.inputPath,
    required this.outputPath,
    required this.key,
    required this.iv,
    required this.operation,
    required this.sendPort,
  });
}

abstract class CryptoDataSource {
  // Text Encryption (runs on main isolate or short compute)
  Future<String> encryptText(String plainText, Key key, IV iv);
  Future<String> decryptText(String encryptedBase64, Key key, IV iv);

  // File Encryption (runs on dedicated isolate with progress)
  Stream<FileProgress> encryptFile(String inputPath, String outputPath, Key key, IV iv);
  Stream<FileProgress> decryptFile(String inputPath, String outputPath, Key key, IV iv);
  // Returns final output path on completion via FileResult inside the stream
}

class CryptoDataSourceImpl implements CryptoDataSource {
  // Initialize with dummy key, replace in methods. Use AES-256 length.
  final _encrypter = Encrypter(AES(Key.fromLength(32), mode: defaultAesMode, padding: 'PKCS7'));

  @override
  Future<String> encryptText(String plainText, Key key, IV iv) async {
    try {
      // compute is suitable for short, CPU-intensive tasks like text encryption
      return await compute(_encryptTextIsolate, {'plainText': plainText, 'keyBytes': key.bytes, 'ivBytes': iv.bytes});
    } catch (e) {
      logger.e("Text encryption failed: $e");
      if (e is CryptoException) rethrow; // Keep specific type if thrown by compute
      throw CryptoException("Text encryption failed: $e");
    }
  }

  // Static function for compute (text encryption)
  static String _encryptTextIsolate(Map<String, dynamic> params) {
    try {
      final key = Key(params['keyBytes'] as Uint8List);
      final iv = IV(params['ivBytes'] as Uint8List);
      final plainText = params['plainText'] as String;
      // Recreate encrypter within the isolate/compute context
      final encrypter = Encrypter(AES(key, mode: defaultAesMode, padding: 'PKCS7'));
      final encrypted = encrypter.encrypt(plainText, iv: iv);
      return encrypted.base64;
    } catch (e) {
      // Log or handle error specific to the isolate if needed
      // Re-throw as a specific exception type if possible
      throw CryptoException("Encryption error in compute: $e");
    }
  }

  @override
  Future<String> decryptText(String encryptedBase64, Key key, IV iv) async {
    try {
      // compute is suitable for short, CPU-intensive tasks like text decryption
      return await compute(_decryptTextIsolate, {
        'encryptedBase64': encryptedBase64,
        'keyBytes': key.bytes,
        'ivBytes': iv.bytes,
      });
    } catch (e) {
      logger.e("Text decryption failed: $e");
      // Check for common padding errors specifically if possible
      if (e is CryptoException && e.message.toLowerCase().contains('padding')) {
        throw CryptoException("Decryption failed. Invalid key, IV, or data (Padding Error).");
      }
      if (e is CryptoException) rethrow;
      throw CryptoException("Text decryption failed: $e");
    }
  }

  // Static function for compute (text decryption)
  static String _decryptTextIsolate(Map<String, dynamic> params) {
    try {
      final key = Key(params['keyBytes'] as Uint8List);
      final iv = IV(params['ivBytes'] as Uint8List);
      final encryptedBase64 = params['encryptedBase64'] as String;
      // Recreate encrypter within the isolate/compute context
      final encrypter = Encrypter(AES(key, mode: defaultAesMode, padding: 'PKCS7'));
      final encrypted = Encrypted.fromBase64(encryptedBase64);
      final decrypted = encrypter.decrypt(encrypted, iv: iv);
      return decrypted;
    } catch (e) {
      // Log or handle error specific to the isolate if needed
      logger.e("[Compute] Text decryption error: $e");
      // Re-throw as a specific exception type if possible
      if (e.toString().toLowerCase().contains('padding')) {
        throw CryptoException("Decryption failed (Compute). Invalid key, IV, or data (Padding Error).");
      }
      throw CryptoException("Decryption error in compute: $e");
    }
  }

  // --- File Operations with Isolate ---

  @override
  Stream<FileProgress> encryptFile(String inputPath, String outputPath, Key key, IV iv) {
    return _processFile(inputPath, outputPath, key, iv, CryptoOperation.encrypt);
  }

  @override
  Stream<FileProgress> decryptFile(String inputPath, String outputPath, Key key, IV iv) {
    return _processFile(inputPath, outputPath, key, iv, CryptoOperation.decrypt);
  }

  Stream<FileProgress> _processFile(String inputPath, String outputPath, Key key, IV iv, CryptoOperation operation) {
    final ReceivePort receivePort = ReceivePort();
    final StreamController<FileProgress> progressController = StreamController<FileProgress>();

    final params = FileCryptoParams(
      inputPath: inputPath,
      outputPath: outputPath,
      key: key,
      iv: iv, // The IV to be written at the start by encryption
      operation: operation,
      sendPort: receivePort.sendPort,
    );

    // Listener setup (Unchanged)
    receivePort.listen(
      (message) {
        // ... (handle FileProgress, FileResult, Error:, done, unknown) ...
        if (message is FileProgress) {
          progressController.add(message);
        } else if (message is FileResult) {
          logger.i("File operation successful: ${message.message}");
          progressController.add(
            FileProgress(percentage: 1.0, message: "Success: ${message.message} Output: ${message.outputPath}"),
          );
          progressController.close();
          receivePort.close();
        } else if (message is String && message.startsWith("Error:")) {
          logger.e("File operation error from isolate: $message");
          final errorMessage = message.replaceFirst("Error: ", "");
          progressController.addError(FileSystemFailure(errorMessage), StackTrace.current);
          progressController.close();
          receivePort.close();
        } else if (message == "done") {
          logger.d("Isolate signaled completion.");
        } else {
          logger.w("Received unknown message type from isolate: ${message.runtimeType}");
        }
      },
      onError: (error) {
        // ... (handle receivePort listener errors) ...
        logger.e("Error on receivePort listener: $error");
        progressController.addError(FileSystemFailure("Isolate communication error: $error"), StackTrace.current);
        progressController.close();
        receivePort.close();
      },
      onDone: () {
        // ... (handle receivePort listener done) ...
        logger.d("ReceivePort listener is done.");
        if (!progressController.isClosed) {
          logger.w("ReceivePort closed but stream controller still open. Closing now.");
          progressController.close();
        }
      },
      cancelOnError: true,
    );

    // Spawn isolate (Unchanged)
    try {
      logger.i("Spawning file crypto isolate for $operation (using length-prepend method)...");
      Isolate.spawn(_fileCryptoIsolateEntry, params); // Call the refactored isolate entry point
      logger.i("Isolate spawn initiated.");
    } catch (e, stacktrace) {
      logger.e("FATAL: Failed to spawn isolate: $e", error: e, stackTrace: stacktrace);
      progressController.addError(
        FileSystemFailure("Critical error: Failed to start processing isolate: $e"),
        stacktrace,
      );
      progressController.close();
      receivePort.close();
    }

    return progressController.stream;
  }

  static Future<void> _fileCryptoIsolateEntry(FileCryptoParams params) async {
    final inputFile = File(params.inputPath);
    final outputFile = File(params.outputPath);
    IOSink? outputFileSink;
    int totalInputBytes = 0; // Track original file size for progress reporting
    int processedInputBytes = 0; // Bytes read from input file (encryption) or encrypted file (decryption)

    // AES Settings - **Assuming CBC with PKCS7 padding was the 'working' mode**
    // If CTR was intended, change AESMode and remove padding here.
    final aesMode = AESMode.cbc;
    final aesPadding = 'PKCS7'; // Use null for CTR
    // final aesMode = AESMode.ctr;
    // final aesPadding = null;

    // Initialize Encrypter within the isolate
    late Encrypter encrypter;
    try {
      encrypter = Encrypter(AES(params.key, mode: aesMode, padding: aesPadding));
      logger.d("[Isolate] Encrypter initialized. Mode: $aesMode, Padding: $aesPadding");
    } catch (e) {
      logger.e("[Isolate] Failed to initialize Encrypter: $e");
      params.sendPort.send("Error: Failed to initialize encryption engine: $e");
      Isolate.exit(params.sendPort); // Exit if encrypter fails
      // return;
    }

    try {
      logger.d("[Isolate] Starting ${params.operation} for ${params.inputPath} -> ${params.outputPath}");
      logger.i("[Isolate] Using Key (Base64): ${params.key.base64}");

      // --- Ensure input exists ---
      if (!await inputFile.exists()) {
        throw FileSystemException("[Isolate] Input file not found: ${params.inputPath}");
      }
      totalInputBytes = await inputFile.length(); // Size of the file being read

      // --- Ensure output directory exists ---
      final outputDir = Directory(p.dirname(params.outputPath));
      if (!await outputDir.exists()) {
        await outputDir.create(recursive: true);
        logger.d("[Isolate] Created output directory: ${outputDir.path}");
      }
      outputFileSink = outputFile.openWrite(mode: FileMode.write); // Overwrite existing

      // =============================
      // === ENCRYPTION LOGIC ====
      // =============================
      if (params.operation == CryptoOperation.encrypt) {
        logger.i("[Isolate] Using IV for Encryption (Base64): ${params.iv.base64}");

        // 1. Write the IV to the output file first (16 bytes)
        if (params.iv.bytes.length != 16) {
          throw CryptoException(
            "[Isolate] Invalid IV length for encryption: ${params.iv.bytes.length}. Expected 16 bytes.",
          );
        }
        outputFileSink.add(params.iv.bytes);
        logger.d("[Isolate] IV prepended to output file.");

        // 2. Process input file in chunks
        final int chunkSize = 1 * 1024 * 1024; // 1MB read chunks
        final Stream<List<int>> inputStream = inputFile.openRead();
        List<int> buffer = [];
        processedInputBytes = 0; // Bytes read from original file

        await for (List<int> chunk in inputStream) {
          buffer.addAll(chunk);

          while (buffer.length >= chunkSize) {
            final chunkToProcess = Uint8List.fromList(buffer.sublist(0, chunkSize)); // Process a full chunk
            buffer = buffer.sublist(chunkSize); // Keep remaining bytes

            // Encrypt the chunk
            final encrypted = encrypter.encryptBytes(chunkToProcess, iv: params.iv); // Use same IV

            // Write the length of the encrypted bytes (4 bytes, Big Endian)
            final lengthBytes = ByteData(4)..setUint32(0, encrypted.bytes.length, Endian.big);
            outputFileSink.add(lengthBytes.buffer.asUint8List());

            // Write the encrypted bytes
            outputFileSink.add(encrypted.bytes);

            processedInputBytes += chunkSize; // Progress based on input read
            double progress = (totalInputBytes > 0) ? (processedInputBytes / totalInputBytes).clamp(0.0, 1.0) : 0.0;
            params.sendPort.send(
              FileProgress(percentage: progress, message: "[Encrypt] ${(progress * 100).toStringAsFixed(1)}%..."),
            );
          } // end while buffer >= chunkSize
        } // end await for inputStream

        // 3. Process any remaining bytes in the buffer
        if (buffer.isNotEmpty) {
          logger.d("[Isolate] Processing final buffer of size ${buffer.length}");
          final encrypted = encrypter.encryptBytes(Uint8List.fromList(buffer), iv: params.iv); // Use same IV

          // Write the length of the encrypted bytes
          final lengthBytes = ByteData(4)..setUint32(0, encrypted.bytes.length, Endian.big);
          outputFileSink.add(lengthBytes.buffer.asUint8List());

          // Write the encrypted bytes
          outputFileSink.add(encrypted.bytes);
          processedInputBytes += buffer.length; // Add remaining bytes to progress
        }

        logger.i("[Isolate] Encryption processing finished.");

        // =============================
        // === DECRYPTION LOGIC ====
        // =============================
      } else {
        // Decrypt
        final RandomAccessFile inputRaf = await inputFile.open(mode: FileMode.read);
        final int encryptedFileSize = totalInputBytes; // Input file is the encrypted one
        processedInputBytes = 0; // Bytes read from encrypted file

        // 1. Read IV/Nonce from the beginning of the file (16 bytes)
        if (encryptedFileSize < 16) {
          throw CryptoException(
            "[Isolate] Cannot decrypt file: File size ($encryptedFileSize bytes) is smaller than IV length (16 bytes).",
          );
        }
        final Uint8List ivBytesFromFile = Uint8List(16);
        await inputRaf.readInto(ivBytesFromFile, 0, 16);
        final IV decryptionIV = IV(ivBytesFromFile); // IV/Nonce read from file
        processedInputBytes += 16;
        logger.i("[Isolate] IV Read from File (Base64): ${decryptionIV.base64}");

        // 2. Process the rest of the file chunk by chunk based on length prefix
        while (processedInputBytes < encryptedFileSize) {
          // Read 4 bytes for the length of the next encrypted chunk
          if (processedInputBytes + 4 > encryptedFileSize) {
            // This indicates corruption or an incomplete file if we expect more data
            if (processedInputBytes == encryptedFileSize) break; // Normal end if exactly at end
            throw CryptoException(
              "[Isolate] Corrupted file: Not enough bytes remaining to read chunk length. Processed: $processedInputBytes, Size: $encryptedFileSize",
            );
          }
          final Uint8List lengthBytesData = Uint8List(4);
          await inputRaf.readInto(lengthBytesData, 0, 4);
          processedInputBytes += 4;
          final int encryptedChunkLength = ByteData.sublistView(lengthBytesData).getUint32(0, Endian.big);

          // Basic sanity check for chunk length
          if (encryptedChunkLength <= 0) {
            throw CryptoException("[Isolate] Corrupted file: Invalid chunk length found ($encryptedChunkLength).");
          }
          if (processedInputBytes + encryptedChunkLength > encryptedFileSize) {
            throw CryptoException(
              "[Isolate] Corrupted file: Chunk length ($encryptedChunkLength) exceeds remaining file size. Processed: $processedInputBytes, Size: $encryptedFileSize",
            );
          }

          // Read the encrypted chunk
          final Uint8List encryptedBytes = Uint8List(encryptedChunkLength);
          await inputRaf.readInto(encryptedBytes, 0, encryptedChunkLength);
          processedInputBytes += encryptedChunkLength;

          // Decrypt the chunk
          final decryptedBytes = encrypter.decryptBytes(Encrypted(encryptedBytes), iv: decryptionIV); // Use same IV

          // Write decrypted data to output file
          outputFileSink.add(decryptedBytes);

          // Send progress update based on reading the encrypted file
          double progress = (encryptedFileSize > 0) ? (processedInputBytes / encryptedFileSize).clamp(0.0, 1.0) : 0.0;
          params.sendPort.send(
            FileProgress(percentage: progress, message: "[Decrypt] ${(progress * 100).toStringAsFixed(1)}%..."),
          );
        } // end while decryption loop

        await inputRaf.close(); // Close input file for decryption
        logger.i("[Isolate] Decryption processing finished.");

        // Sanity check: did we process the whole file?
        if (processedInputBytes != encryptedFileSize) {
          logger.w(
            "[Isolate] Potential decryption issue: Processed bytes ($processedInputBytes) does not match encrypted file size ($encryptedFileSize). File might be truncated or structure incorrect.",
          );
          // Decide whether to throw an error here or just warn
          // throw CryptoException("[Isolate] Decryption finished, but processed byte count mismatch indicates potential file corruption.");
        }
      }

      // --- Finalization ---
      await outputFileSink.flush();
      await outputFileSink.close();
      outputFileSink = null; // Mark as closed
      logger.i("[Isolate] Output file closed successfully: ${params.outputPath}.");

      // Send success result
      params.sendPort.send(
        FileResult(
          outputPath: params.outputPath,
          message:
              "${params.operation.name.substring(0, 1).toUpperCase()}${params.operation.name.substring(1)} completed successfully.",
        ),
      );
    } catch (e, stacktrace) {
      logger.e(
        "[Isolate] Error during file processing (${params.operation}): ${e.runtimeType}: $e",
        error: e,
        stackTrace: stacktrace,
      );
      params.sendPort.send("Error: ${e.toString()}"); // Send specific error

      // Cleanup output file on error
      try {
        // Ensure sink is closed if it exists and wasn't closed successfully
        await outputFileSink?.close();
      } catch (_) {} // Ignore errors during cleanup close
      try {
        if (await outputFile.exists()) {
          await outputFile.delete();
          logger.w("[Isolate] Incomplete/corrupted output file deleted: ${params.outputPath}");
        }
      } catch (deleteError) {
        logger.e("[Isolate] Error deleting incomplete output file: $deleteError");
      }
    } finally {
      // Ensure sink is definitely closed if something went very wrong
      try {
        await outputFileSink?.close();
      } catch (_) {}

      // Signal isolate completion
      params.sendPort.send("done");
      logger.d("[Isolate] Exiting.");
      Isolate.exit(params.sendPort); // Close the port and exit
    }
  }
} // End of CryptoDataSourceImpl
