import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/consumption_model.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'consumption.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE consumption(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        userName TEXT NOT NULL,
        consumedEnergy REAL NOT NULL,
        timestamp TEXT NOT NULL
      )
    ''');
  }

  Future<int> insertConsumption(ConsumptionModel consumption) async {
    final db = await database;
    return await db.insert('consumption', consumption.toMap());
  }

  Future<List<ConsumptionModel>> getAllConsumptions() async {
    final db = await database;
    final maps = await db.query('consumption', orderBy: 'timestamp DESC');

    return List.generate(maps.length, (i) {
      return ConsumptionModel.fromMap(maps[i]);
    });
  }
}