import 'package:bloc/bloc.dart';
import 'package:encrypt/encrypt.dart';
import 'package:encrypta/core/error/failures.dart';
import 'package:encrypta/features/text_crypto/domain/usecases/decrypt_text.dart';
import 'package:encrypta/features/text_crypto/domain/usecases/encrypt_text.dart';
import 'package:equatable/equatable.dart';
import 'package:encrypta/core/utils/logger.dart';

part 'text_crypto_event.dart';
part 'text_crypto_state.dart';

class TextCryptoBloc extends Bloc<TextCryptoEvent, TextCryptoState> {
  final EncryptText encryptTextUseCase;
  final DecryptText decryptTextUseCase;

  TextCryptoBloc({required this.encryptTextUseCase, required this.decryptTextUseCase}) : super(TextCryptoInitial()) {
    on<EncryptRequested>(_onEncryptRequested);
    on<DecryptRequested>(_onDecryptRequested);
    on<ResetTextCrypto>(_onResetTextCrypto);
  }

  Future<void> _onEncryptRequested(EncryptRequested event, Emitter<TextCryptoState> emit) async {
    emit(TextCryptoProcessing());
    logger.i("Encrypting text...");
    final failureOrResult = await encryptTextUseCase(
      EncryptTextParams(plainText: event.text, key: event.key, iv: event.iv),
    );

    failureOrResult.fold(
      (failure) {
        logger.e("Text encryption failed: ${failure.message}");
        emit(TextCryptoFailure(failure.message));
      },
      (encryptedText) {
        logger.i("Text encryption successful.");
        emit(TextCryptoSuccess(encryptedText, isEncryption: true));
      },
    );
  }

  Future<void> _onDecryptRequested(DecryptRequested event, Emitter<TextCryptoState> emit) async {
    emit(TextCryptoProcessing());
    logger.i("Decrypting text...");
    final failureOrResult = await decryptTextUseCase(
      DecryptTextParams(encryptedBase64: event.text, key: event.key, iv: event.iv),
    );

    failureOrResult.fold(
      (failure) {
        logger.e("Text decryption failed: ${failure.message}");
        emit(TextCryptoFailure(failure.message));
      },
      (decryptedText) {
        logger.i("Text decryption successful.");
        emit(TextCryptoSuccess(decryptedText, isEncryption: false));
      },
    );
  }

  void _onResetTextCrypto(ResetTextCrypto event, Emitter<TextCryptoState> emit) {
    emit(TextCryptoInitial());
    logger.d("Text crypto state reset.");
  }
}
