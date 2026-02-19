import 'dart:io';

import 'package:encrypta/core/error/exceptions.dart';
import 'package:encrypta/core/utils/logger.dart';
import 'package:encrypta/features/key_management/data/models/key_model.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

abstract class KeyLocalDataSource {
  Future<KeyModel?> getLastKey();
  Future<void> cacheKey(KeyModel keyToCache);
}

const String dbName = 'encrypta_keys.db';
const String keyTableName = 'keys';

class KeyLocalDataSourceImpl implements KeyLocalDataSource {
  Database? _database;

  Future<Database> get database async {
    print(_database?.path);
    if (_database != null) return _database!;
    _database = await _initDB();
    return _database!;
  }

  Future<Database> _initDB() async {
    // Initialize FFI for sqflite on desktop platforms
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      logger.i("Initializing sqflite FFI...");
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      logger.i("sqflite FFI initialized.");
    }
    final documentsDirectory = await getApplicationDocumentsDirectory();
    final path = join(documentsDirectory.path, dbName);

    logger.i('Database path: $path');

    return await databaseFactory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
              CREATE TABLE $keyTableName (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                key_value TEXT NOT NULL,
                iv_value TEXT NOT NULL,
                created_at TEXT NOT NULL
              )
              ''');
          logger.i('Database table $keyTableName created.');
        },
      ),
    );
  }

  @override
  Future<KeyModel?> getLastKey() async {
    try {
      final db = await database;
      final List<Map<String, dynamic>> maps = await db.query(keyTableName, orderBy: 'created_at DESC', limit: 1);

      if (maps.isNotEmpty) {
        logger.i('Last key loaded from DB.');
        return KeyModel.fromJson(maps.first);
      } else {
        logger.i('No keys found in DB.');
        return null;
      }
    } catch (e) {
      logger.e('Error loading last key from DB: $e');
      throw CacheException('Failed to load last key from database.');
    }
  }

  @override
  Future<void> cacheKey(KeyModel keyToCache) async {
    try {
      final db = await database;
      final id = await db.insert(
        keyTableName,
        keyToCache.toJsonForInsert(), // Use the method without ID
        conflictAlgorithm: ConflictAlgorithm.replace, // Or fail? Replace seems ok here.
      );
      logger.i('Key cached successfully with ID: $id');
    } catch (e) {
      logger.e('Error caching key to DB: $e');
      throw CacheException('Failed to cache key to database.');
    }
  }
}
