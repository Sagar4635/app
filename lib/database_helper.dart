
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;

  static Database? _database;

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'field_data.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) {
        return db.execute(
          'CREATE TABLE field_data(id INTEGER PRIMARY KEY, implementWidth REAL, operatingSpeed REAL, fieldEfficiency REAL, tfc REAL, efc REAL, latitude REAL, longitude REAL, timestamp TEXT)',
        );
      },
    );
  }

  Future<void> insertFieldData(Map<String, dynamic> data) async {
    final db = await database;
    await db.insert('field_data', data,
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> getFieldData() async {
    final db = await database;
    return await db.query('field_data');
  }
}
