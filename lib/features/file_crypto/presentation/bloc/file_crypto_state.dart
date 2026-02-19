part of 'file_crypto_bloc.dart';

abstract class FileCryptoState extends Equatable {
  const FileCryptoState();
  @override
  List<Object> get props => [];
}

class FileCryptoInitial extends FileCryptoState {}

class FileCryptoProcessing extends FileCryptoState {
  final double progress; // 0.0 to 1.0
  final String message;
  const FileCryptoProcessing(this.progress, this.message);
  @override
  List<Object> get props => [progress, message];
}

class FileCryptoSuccess extends FileCryptoState {
  final String message; // Includes output path from FileResult
  const FileCryptoSuccess(this.message);
  @override
  List<Object> get props => [message];
}

class FileCryptoFailure extends FileCryptoState {
  final String message;
  const FileCryptoFailure(this.message);
  @override
  List<Object> get props => [message];
}
