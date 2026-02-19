part of 'text_crypto_bloc.dart';

abstract class TextCryptoEvent extends Equatable {
  const TextCryptoEvent();
  @override
  List<Object> get props => [];
}

class EncryptRequested extends TextCryptoEvent {
  final String text;
  final Key key;
  final IV iv;
  const EncryptRequested({required this.text, required this.key, required this.iv});
  @override
  List<Object> get props => [text, key, iv];
}

class DecryptRequested extends TextCryptoEvent {
  final String text;
  final Key key;
  final IV iv;
  const DecryptRequested({required this.text, required this.key, required this.iv});
  @override
  List<Object> get props => [text, key, iv];
}

class ResetTextCrypto extends TextCryptoEvent {} // To clear results
