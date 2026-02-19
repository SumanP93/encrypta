part of 'key_management_bloc.dart';

abstract class KeyManagementEvent extends Equatable {
  const KeyManagementEvent();

  @override
  List<Object> get props => [];
}

class LoadLastKey extends KeyManagementEvent {}

class GenerateNewKey extends KeyManagementEvent {}
