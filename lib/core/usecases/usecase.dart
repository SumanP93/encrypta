import 'package:dartz/dartz.dart';
import 'package:encrypta/core/error/failures.dart';
import 'package:equatable/equatable.dart';

abstract class UseCase<T, Params> {
  Future<Either<Failure, T>> call(Params params);
}

// Used when no parameters are needed
class NoParams extends Equatable {
  @override
  List<Object> get props => [];
}

// Used for streaming progress (e.g., file encryption)
abstract class StreamUseCase<T, Params> {
  Stream<Either<Failure, T>> call(Params params);
}
