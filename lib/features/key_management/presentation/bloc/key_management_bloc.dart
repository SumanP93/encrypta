import 'package:bloc/bloc.dart';
import 'package:encrypta/core/error/failures.dart';
import 'package:encrypta/core/usecases/usecase.dart';
import 'package:encrypta/features/key_management/domain/entities/encryption_key.dart';
import 'package:encrypta/features/key_management/domain/usecases/generate_and_save_key.dart';
import 'package:encrypta/features/key_management/domain/usecases/get_last_used_key.dart';
import 'package:equatable/equatable.dart';
import 'package:encrypta/core/utils/logger.dart';

part 'key_management_event.dart';
part 'key_management_state.dart';

class KeyManagementBloc extends Bloc<KeyManagementEvent, KeyManagementState> {
  final GenerateAndSaveKey generateAndSaveKey;
  final GetLastUsedKey getLastUsedKey;

  KeyManagementBloc({required this.generateAndSaveKey, required this.getLastUsedKey}) : super(KeyManagementInitial()) {
    on<LoadLastKey>(_onLoadLastKey);
    on<GenerateNewKey>(_onGenerateNewKey);
  }

  Future<void> _onLoadLastKey(LoadLastKey event, Emitter<KeyManagementState> emit) async {
    emit(KeyManagementLoading());
    logger.i('Loading last key...');
    final failureOrKey = await getLastUsedKey(NoParams());
    failureOrKey.fold(
      (failure) {
        logger.e('Failed to load last key: ${failure.message}');
        emit(KeyManagementError(failure.message));
      },
      (key) {
        if (key != null) {
          logger.i('Last key loaded successfully.');
          emit(KeyManagementLoaded(key));
        } else {
          logger.w('No key found in storage. Requesting generation.');
          // Automatically trigger generation if no key exists
          add(GenerateNewKey());
          // emit(KeyManagementRequiresGeneration("No key found. Please generate one."));
        }
      },
    );
  }

  Future<void> _onGenerateNewKey(GenerateNewKey event, Emitter<KeyManagementState> emit) async {
    emit(KeyManagementLoading());
    logger.i('Generating new key...');
    final failureOrKey = await generateAndSaveKey(NoParams());
    failureOrKey.fold(
      (failure) {
        logger.e('Failed to generate key: ${failure.message}');
        // If generation fails, maybe revert to initial or show error asking to retry
        emit(KeyManagementError("Failed to generate key: ${failure.message}. Please try again."));
      },
      (key) {
        logger.i('New key generated and loaded.');
        emit(KeyManagementLoaded(key));
      },
    );
  }
}
