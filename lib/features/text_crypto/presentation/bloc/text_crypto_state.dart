part of 'text_crypto_bloc.dart';

abstract class TextCryptoState extends Equatable {
  const TextCryptoState();
  @override
  List<Object> get props => [];
}

class TextCryptoInitial extends TextCryptoState {}

class TextCryptoProcessing extends TextCryptoState {}

class TextCryptoSuccess extends TextCryptoState {
  final String result;
  final bool isEncryption; // To know if the result is encrypted or decrypted text
  const TextCryptoSuccess(this.result, {required this.isEncryption});
  @override
  List<Object> get props => [result, isEncryption];
}

class TextCryptoFailure extends TextCryptoState {
  final String message;
  const TextCryptoFailure(this.message);
  @override
  List<Object> get props => [message];
}
