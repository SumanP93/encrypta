import 'dart:async';
import 'package:bloc/bloc.dart';
import 'package:dartz/dartz.dart';
import 'package:encrypt/encrypt.dart';
import 'package:encrypta/core/error/failures.dart';
import 'package:encrypta/features/file_crypto/data/models/crypto_models.dart';
import 'package:encrypta/features/file_crypto/domain/usecases/decrypt_file.dart';
import 'package:encrypta/features/file_crypto/domain/usecases/encrypt_file.dart';
import 'package:equatable/equatable.dart';
import 'package:encrypta/core/utils/logger.dart';

part 'file_crypto_event.dart';
part 'file_crypto_state.dart';

class FileCryptoBloc extends Bloc<FileCryptoEvent, FileCryptoState> {
  final EncryptFile encryptFileUseCase;
  final DecryptFile decryptFileUseCase;
  StreamSubscription? _cryptoSubscription; // To manage the stream

  FileCryptoBloc({required this.encryptFileUseCase, required this.decryptFileUseCase}) : super(FileCryptoInitial()) {
    on<EncryptFileRequested>(_onEncryptFileRequested);
    on<DecryptFileRequested>(_onDecryptFileRequested);
    on<ResetFileCrypto>(_onResetFileCrypto);
    on<_FileCryptoProgressUpdate>(_onProgressUpdate); // Internal event
    on<_FileCryptoCompleted>(_onCompleted); // Internal event
    on<_FileCryptoError>(_onError); // Internal event
  }

  @override
  Future<void> close() {
    _cryptoSubscription?.cancel();
    logger.d("FileCryptoBloc closed, subscription cancelled.");
    return super.close();
  }

  void _startProcessing(
    Emitter<FileCryptoState> emit,
    Stream<Either<Failure, FileProgress>> cryptoStream,
    String operationName,
  ) {
    _cryptoSubscription?.cancel(); // Cancel previous operation if any
    emit(FileCryptoProcessing(0.0, "Starting $operationName..."));
    logger.i("Starting file $operationName...");

    _cryptoSubscription = cryptoStream.listen(
      (failureOrProgress) {
        failureOrProgress.fold(
          (failure) => add(_FileCryptoError(failure.message)), // Trigger error event
          (progress) => add(_FileCryptoProgressUpdate(progress)), // Trigger progress event
        );
      },
      onError: (error) {
        // Handle errors originating from the stream itself (e.g., repo layer)
        logger.e("File $operationName stream error: $error");
        add(_FileCryptoError("Stream error during $operationName: ${error.toString()}"));
      },
      onDone: () {
        // Note: Completion is now primarily handled by the FileResult within FileProgress
        logger.i("File $operationName stream finished.");
        // We might not need a separate onDone handler if success is reported via FileResult
        // add(_FileCryptoCompleted("Operation stream finished. Check results.")); // Maybe remove this?
      },
      cancelOnError: true, // Stop listening on first error
    );
  }

  void _onEncryptFileRequested(EncryptFileRequested event, Emitter<FileCryptoState> emit) {
    final params = EncryptFileParams(
      inputPath: event.inputPath,
      outputPath: event.outputPath,
      key: event.key,
      iv: event.iv,
    );
    final stream = encryptFileUseCase(params);
    _startProcessing(emit, stream, "encryption");
  }

  void _onDecryptFileRequested(DecryptFileRequested event, Emitter<FileCryptoState> emit) {
    final params = DecryptFileParams(
      // Assuming DecryptFileParams exists
      inputPath: event.inputPath,
      outputPath: event.outputPath,
      key: event.key,
      iv: event.iv,
    );
    final stream = decryptFileUseCase(params);
    _startProcessing(emit, stream, "decryption");
  }

  void _onProgressUpdate(_FileCryptoProgressUpdate event, Emitter<FileCryptoState> emit) {
    // Check if the message indicates success (contains FileResult info)
    if (event.progress.message.startsWith("Success:")) {
      logger.i("File operation success reported via progress: ${event.progress.message}");
      // Extract output path if needed, though it's in the message
      // Example: final outputPath = event.progress.message.split("Output: ").last;
      emit(FileCryptoSuccess(event.progress.message)); // Final success state
      _cryptoSubscription?.cancel(); // Operation successful, clean up
    } else {
      // Regular progress update
      emit(FileCryptoProcessing(event.progress.percentage, event.progress.message));
    }
  }

  // This might be redundant if success is handled via _onProgressUpdate's FileResult check
  void _onCompleted(_FileCryptoCompleted event, Emitter<FileCryptoState> emit) {
    logger.w("File crypto stream completed (onDone), but success/failure should be handled via Progress/Error events.");
    // If the state is still 'Processing', maybe move to a default success state or an ambiguous state?
    if (state is FileCryptoProcessing) {
      // This case might occur if the isolate finishes but the FileResult message wasn't parsed correctly
      // Or if the stream just finishes without error or explicit success message.
      // Might indicate an issue in the isolate communication.
      logger.w("Stream completed while in Processing state. Assuming success?");
      // emit(FileCryptoSuccess("Operation finished.")); // Risky assumption
      emit(FileCryptoFailure("Operation finished, but final status unclear. Please verify the output file."));
    }
    _cryptoSubscription?.cancel(); // Clean up subscription
  }

  void _onError(_FileCryptoError event, Emitter<FileCryptoState> emit) {
    logger.e("File crypto failure state emitted: ${event.message}");
    emit(FileCryptoFailure(event.message));
    _cryptoSubscription?.cancel(); // Clean up subscription
  }

  void _onResetFileCrypto(ResetFileCrypto event, Emitter<FileCryptoState> emit) {
    _cryptoSubscription?.cancel(); // Cancel any ongoing operation
    emit(FileCryptoInitial());
    logger.d("File crypto state reset.");
  }
}
