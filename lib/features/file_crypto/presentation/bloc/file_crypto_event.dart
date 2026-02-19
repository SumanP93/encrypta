part of 'file_crypto_bloc.dart';

abstract class FileCryptoEvent extends Equatable {
  const FileCryptoEvent();
  @override
  List<Object> get props => [];
}

class EncryptFileRequested extends FileCryptoEvent {
  final String inputPath;
  final String outputPath;
  final Key key;
  final IV iv;
  const EncryptFileRequested({required this.inputPath, required this.outputPath, required this.key, required this.iv});
  @override
  List<Object> get props => [inputPath, outputPath, key, iv];
}

class DecryptFileRequested extends FileCryptoEvent {
  final String inputPath;
  final String outputPath;
  final Key key;
  final IV iv;
  const DecryptFileRequested({required this.inputPath, required this.outputPath, required this.key, required this.iv});
  @override
  List<Object> get props => [inputPath, outputPath, key, iv];
}

class ResetFileCrypto extends FileCryptoEvent {}

// Internal events for stream handling
class _FileCryptoProgressUpdate extends FileCryptoEvent {
  final FileProgress progress;
  const _FileCryptoProgressUpdate(this.progress);
  @override
  List<Object> get props => [progress];
}

class _FileCryptoCompleted extends FileCryptoEvent {
  // May not be needed now
  final String message;
  const _FileCryptoCompleted(this.message);
  @override
  List<Object> get props => [message];
}

class _FileCryptoError extends FileCryptoEvent {
  final String message;
  const _FileCryptoError(this.message);
  @override
  List<Object> get props => [message];
}
