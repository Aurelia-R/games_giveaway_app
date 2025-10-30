import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  static const String _dbName = 'game_grabber.db';
  static const int _dbVersion = 1;

  static const String tableWishlist = 'wishlist';
  static const String columnWishlistId = 'id'; // game id

  static const String tableSettings = 'settings';
  static const String columnCurrencyCode = 'currency_code';
  static const String columnTimeZoneId = 'timezone_id';

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    var dbPath = await getDatabasesPath();
    var path = p.join(dbPath, _dbName);
    return openDatabase(path, version: _dbVersion, onCreate: _onCreate);
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableWishlist (
        $columnWishlistId INTEGER PRIMARY KEY
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableSettings (
        $columnCurrencyCode TEXT NOT NULL,
        $columnTimeZoneId TEXT NOT NULL
      )
    ''');

    await db.insert(tableSettings, {
      columnCurrencyCode: 'USD',
      columnTimeZoneId: 'UTC',
    });
  }

  // Wishlist operations
  Future<List<int>> getWishlistIds() async {
    var db = await database;
    var rows = await db.query(tableWishlist);
    var ids = <int>[];
    for (var row in rows) {
      ids.add(row[columnWishlistId] as int);
    }
    return ids;
  }

  Future<void> addToWishlist(int gameId) async {
    var db = await database;
    await db.insert(tableWishlist, {
      columnWishlistId: gameId,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<void> removeFromWishlist(int gameId) async {
    var db = await database;
    await db.delete(
      tableWishlist,
      where: '$columnWishlistId = ?',
      whereArgs: [gameId],
    );
  }

  // Settings operations
  Future<Map<String, String>> getSettings() async {
    var db = await database;
    var rows = await db.query(tableSettings, limit: 1);
    if (rows.isEmpty) {
      return {columnCurrencyCode: 'USD', columnTimeZoneId: 'UTC'};
    }
    var row = rows.first;
    return {
      columnCurrencyCode: (row[columnCurrencyCode] as String?) ?? 'USD',
      columnTimeZoneId: (row[columnTimeZoneId] as String?) ?? 'UTC',
    };
  }

  Future<void> saveSettings({
    required String currencyCode,
    required String timeZoneId,
  }) async {
    var db = await database;
    var exists = await db.query(tableSettings, limit: 1);
    if (exists.isEmpty) {
      await db.insert(tableSettings, {
        columnCurrencyCode: currencyCode,
        columnTimeZoneId: timeZoneId,
      });
    } else {
      await db.update(tableSettings, {
        columnCurrencyCode: currencyCode,
        columnTimeZoneId: timeZoneId,
      });
    }
  }
}
