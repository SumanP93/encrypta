import 'core/utils/logger.dart';
import 'features/file_crypto/data/datasources/crypto_data_source.dart';
import 'features/file_crypto/data/repositories/crypto_repository_impl.dart';
import 'features/file_crypto/domain/repositories/crypto_repository.dart';
import 'features/file_crypto/domain/usecases/decrypt_file.dart';
import 'features/file_crypto/domain/usecases/encrypt_file.dart';
import 'features/file_crypto/presentation/bloc/file_crypto_bloc.dart';
import 'features/key_management/data/datasources/key_local_data_source.dart';
import 'features/key_management/data/repositories/key_repository_impl.dart';
import 'features/key_management/domain/repositories/key_repository.dart';
import 'features/key_management/domain/usecases/generate_and_save_key.dart';
import 'features/key_management/domain/usecases/get_last_used_key.dart';
import 'features/key_management/presentation/bloc/key_management_bloc.dart';
import 'features/text_crypto/domain/usecases/decrypt_text.dart';
import 'features/text_crypto/domain/usecases/encrypt_text.dart';
import 'features/text_crypto/presentation/bloc/text_crypto_bloc.dart';
import 'package:get_it/get_it.dart';

final sl = GetIt.instance; // Service Locator instance

Future<void> init() async {
  logger.i('Initializing dependency injection...');

  // Features - Order doesn't strictly matter unless one feature depends on another's BLoC

  // Key Management
  // Bloc
  sl.registerFactory(() => KeyManagementBloc(generateAndSaveKey: sl(), getLastUsedKey: sl()));
  // Use cases
  sl.registerLazySingleton(() => GenerateAndSaveKey(sl()));
  sl.registerLazySingleton(() => GetLastUsedKey(sl()));
  // Repository
  sl.registerLazySingleton<KeyRepository>(() => KeyRepositoryImpl(localDataSource: sl()));
  // Data sources
  sl.registerLazySingleton<KeyLocalDataSource>(() => KeyLocalDataSourceImpl()); // Initialize DB inside

  // Text Crypto
  // Bloc
  sl.registerFactory(() => TextCryptoBloc(encryptTextUseCase: sl(), decryptTextUseCase: sl()));
  // Use cases (depend on shared CryptoRepository)
  sl.registerLazySingleton(() => EncryptText(sl()));
  sl.registerLazySingleton(() => DecryptText(sl()));
  // Repository and DataSource registered under File Crypto (shared)

  // File Crypto
  // Bloc
  sl.registerFactory(() => FileCryptoBloc(encryptFileUseCase: sl(), decryptFileUseCase: sl()));
  // Use cases
  sl.registerLazySingleton(() => EncryptFile(sl()));
  sl.registerLazySingleton(() => DecryptFile(sl()));
  // Repository (Shared)
  sl.registerLazySingleton<CryptoRepository>(() => CryptoRepositoryImpl(dataSource: sl()));
  // Data sources (Shared)
  sl.registerLazySingleton<CryptoDataSource>(() => CryptoDataSourceImpl());

  // Core (No dependencies needed to register here for now)

  // External (No external libs like http needed registration here)

  logger.i('Dependency injection initialized successfully.');
}

// Helper to reset relevant singletons for hot restart if needed (optional)
Future<void> resetSingletons() async {
  logger.w('Resetting singletons...');
  // Careful with resetting datasources if DB connection needs explicit closing/reopening
  await sl.resetLazySingleton<KeyLocalDataSource>();
  await sl.resetLazySingleton<KeyRepository>();
  await sl.resetLazySingleton<GetLastUsedKey>();
  await sl.resetLazySingleton<GenerateAndSaveKey>();

  await sl.resetLazySingleton<CryptoDataSource>();
  await sl.resetLazySingleton<CryptoRepository>();
  await sl.resetLazySingleton<EncryptText>();
  await sl.resetLazySingleton<DecryptText>();
  await sl.resetLazySingleton<EncryptFile>();
  await sl.resetLazySingleton<DecryptFile>();
  logger.i('Singletons reset.');
}
