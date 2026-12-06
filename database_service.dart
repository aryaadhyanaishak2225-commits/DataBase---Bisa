import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/customer.dart';

class DatabaseService {
  DatabaseService._();
  static final DatabaseService instance = DatabaseService._();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    final dbPath = await getDatabasesPath();
    _database = await openDatabase(
      p.join(dbPath, 'data_bisa.db'),
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE customers (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            phone TEXT NOT NULL,
            contract_number TEXT NOT NULL UNIQUE,
            submission_date TEXT NOT NULL,
            limit_amount INTEGER NOT NULL DEFAULT 0,
            promo TEXT NOT NULL DEFAULT '',
            tenor_months INTEGER NOT NULL,
            vas_json TEXT NOT NULL DEFAULT '[]',
            device TEXT NOT NULL DEFAULT '',
            created_at TEXT NOT NULL
          )
        ''');
        await db.execute('CREATE INDEX idx_customers_name ON customers(name)');
        await db.execute('CREATE INDEX idx_customers_date ON customers(submission_date)');
      },
    );
    return _database!;
  }

  Future<List<Customer>> getAll() async {
    final db = await database;
    final rows = await db.query('customers', orderBy: 'submission_date DESC, id DESC');
    return rows.map(Customer.fromMap).toList();
  }

  Future<List<Customer>> search(String query) async {
    final db = await database;
    final clean = query.trim();
    if (clean.isEmpty) return getAll();
    final rows = await db.query(
      'customers',
      where: 'name LIKE ? OR contract_number LIKE ? OR phone LIKE ?',
      whereArgs: ['%$clean%', '%$clean%', '%$clean%'],
      orderBy: 'submission_date DESC, id DESC',
    );
    return rows.map(Customer.fromMap).toList();
  }

  Future<int> insert(Customer customer) async {
    final db = await database;
    final map = customer.toMap()..remove('id');
    return db.insert('customers', map, conflictAlgorithm: ConflictAlgorithm.abort);
  }

  Future<int> update(Customer customer) async {
    if (customer.id == null) throw ArgumentError('ID konsumen tidak tersedia.');
    final db = await database;
    final map = customer.toMap()..remove('id');
    return db.update('customers', map, where: 'id = ?', whereArgs: [customer.id]);
  }

  Future<int> delete(int id) async {
    final db = await database;
    return db.delete('customers', where: 'id = ?', whereArgs: [id]);
  }
}
