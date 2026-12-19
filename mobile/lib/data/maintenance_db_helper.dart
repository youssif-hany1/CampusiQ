import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../features/maintenance/maintenance_report.dart';

/// SQLite helper for maintenance reports, same style as the
/// contacts database helper in the sections: a singleton with
/// insert / query / delete on one table.
class MaintenanceDatabase {
  static final MaintenanceDatabase instance = MaintenanceDatabase._init();
  static Database? _database;

  // private named constructor
  MaintenanceDatabase._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('campusiq.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);
    return openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
    CREATE TABLE maintenance_reports (
      id INTEGER PRIMARY KEY,
      userId INTEGER,
      title TEXT,
      body TEXT
    )
    ''');
  }

  // Insert (or replace) one report.
  Future<int> insertReport(MaintenanceReport report) async {
    final db = await instance.database;
    return db.insert(
      'maintenance_reports',
      report.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // Cache the whole list fetched from the API.
  Future<void> cacheReports(List<MaintenanceReport> reports) async {
    for (final report in reports) {
      await insertReport(report);
    }
  }

  Future<List<MaintenanceReport>> readAllReports() async {
    final db = await instance.database;
    final result = await db.query('maintenance_reports', orderBy: 'id ASC');
    return result.map(MaintenanceReport.fromMap).toList();
  }

  Future<int> deleteReport(int id) async {
    final db = await instance.database;
    return db.delete(
      'maintenance_reports',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> close() async {
    final db = await instance.database;
    await db.close();
    _database = null;
  }
}
