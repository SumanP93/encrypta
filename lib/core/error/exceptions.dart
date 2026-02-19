class ServerException implements Exception {
  final String message;
  ServerException(this.message);
}

class CacheException implements Exception {
  final String message;
  CacheException(this.message);
}

class CryptoException implements Exception {
  final String message;
  CryptoException(this.message);
}

class FileSystemException implements Exception {
  final String message;
  FileSystemException(this.message);
}

class DatabaseException implements Exception {
  final String message;
  DatabaseException(this.message);
}
