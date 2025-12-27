import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/category.dart';
import '../models/account.dart';
import '../models/transaction.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;

  factory DatabaseHelper() => _instance;

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'finper.db');
    return await openDatabase(
      path,
      version: 3,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE transactions ADD COLUMN destinationAccountId TEXT');
    }
    if (oldVersion < 3) {
      await db.execute('''
        CREATE TABLE debts(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          contactName TEXT,
          amount REAL,
          currency TEXT,
          type INTEGER,
          dueDate TEXT,
          isPaid INTEGER,
          note TEXT,
          createdAt TEXT
        )
      ''');
    }
  }

  Future _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE categories(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT,
        type INTEGER,
        icon TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE accounts(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT,
        type INTEGER,
        currency TEXT,
        balance REAL
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        amount REAL,
        currency TEXT,
        categoryId TEXT,
        accountId TEXT,
        destinationAccountId TEXT,
        type INTEGER,
        date TEXT,
        note TEXT,
        isRecurring INTEGER,
        recurrenceInterval INTEGER
      )
    ''');

    await db.execute('''
      CREATE TABLE debts(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        contactName TEXT,
        amount REAL,
        currency TEXT,
        type INTEGER,
        dueDate TEXT,
        isPaid INTEGER,
        note TEXT,
        createdAt TEXT
      )
    ''');

    // Insert default categories
    final defaultCategories = [
      {'name': 'Salario', 'type': TransactionType.income.index, 'icon': 'work'},
      {'name': 'Regalo', 'type': TransactionType.income.index, 'icon': 'card_giftcard'},
      {'name': 'Inversión', 'type': TransactionType.income.index, 'icon': 'trending_up'},
      {'name': 'Comida', 'type': TransactionType.expense.index, 'icon': 'restaurant'},
      {'name': 'Transporte', 'type': TransactionType.expense.index, 'icon': 'directions_car'},
      {'name': 'Vivienda', 'type': TransactionType.expense.index, 'icon': 'home'},
      {'name': 'Salud', 'type': TransactionType.expense.index, 'icon': 'medical_services'},
      {'name': 'Entretenimiento', 'type': TransactionType.expense.index, 'icon': 'movie'},
      {'name': 'Compras', 'type': TransactionType.expense.index, 'icon': 'shopping_bag'},
      {'name': 'Transferencia', 'type': TransactionType.transfer.index, 'icon': 'swap_horiz'},
    ];

    for (var cat in defaultCategories) {
      await db.insert('categories', cat);
    }

    // Insert a default cash account
    await db.insert('accounts', {
      'name': 'Efectivo',
      'type': AccountType.cash.index,
      'currency': 'USD',
      'balance': 0.0,
    });
  }

  // Generic CRUD helpers
  Future<int> insert(String table, Map<String, dynamic> data) async {
    Database db = await database;
    return await db.insert(table, data);
  }

  Future<List<Map<String, dynamic>>> queryAll(String table) async {
    Database db = await database;
    return await db.query(table);
  }

  Future<int> update(String table, Map<String, dynamic> data, int id) async {
    Database db = await database;
    return await db.update(table, data, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> delete(String table, int id) async {
    Database db = await database;
    return await db.delete(table, where: 'id = ?', whereArgs: [id]);
  }
}
