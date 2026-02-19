part of 'key_management_bloc.dart';

abstract class KeyManagementState extends Equatable {
  const KeyManagementState();

  @override
  List<Object?> get props => [];
}

class KeyManagementInitial extends KeyManagementState {}

class KeyManagementLoading extends KeyManagementState {}

class KeyManagementLoaded extends KeyManagementState {
  final EncryptionKey currentKey;

  const KeyManagementLoaded(this.currentKey);

  @override
  List<Object?> get props => [currentKey];
}

// State indicating a key *must* be generated (though auto-generation handles this now)
// class KeyManagementRequiresGeneration extends KeyManagementState {
//   final String message;
//   const KeyManagementRequiresGeneration(this.message);
//   @override List<Object?> get props => [message];
// }

class KeyManagementError extends KeyManagementState {
  final String message;

  const KeyManagementError(this.message);

  @override
  List<Object?> get props => [message];
}
