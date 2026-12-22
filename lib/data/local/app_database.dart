import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../core/password_hasher.dart';

const _dbName = 'cargo.db';
const _dbVersion = 1;

/// Туршилтын админ. Сан анх үүсэхэд нэмэгдэнэ (README-д мөн бичсэн).
const seedAdminPhone = '99000000';
const seedAdminPassword = 'admin123';

/// Өгөгдлийн санг нээнэ; анх удаа бол хүснэгтүүд ба админыг үүсгэнэ.
/// Тестэд [factory], [path]-аар санах ойн сан өгнө.
Future<Database> openAppDatabase({
  DatabaseFactory? factory,
  String? path,
}) async {
  final f = factory ?? databaseFactory;
  final dbPath = path ?? p.join(await f.getDatabasesPath(), _dbName);
  return f.openDatabase(
    dbPath,
    options: OpenDatabaseOptions(
      version: _dbVersion,
      // SQLite-д гадаад түлхүүрийн шалгалт анхнаасаа унтраалттай байдаг.
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async {
        await _createTables(db);
        await _seedAdmin(db);
      },
    ),
  );
}

Future<void> _createTables(Database db) async {
  await db.execute('''
    CREATE TABLE users(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      phone TEXT NOT NULL UNIQUE,
      password_hash TEXT NOT NULL,
      password_salt TEXT NOT NULL,
      role TEXT NOT NULL CHECK(role IN ('customer', 'admin'))
    )''');
  await db.execute('''
    CREATE TABLE parcels(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      owner_id INTEGER NOT NULL REFERENCES users(id),
      track_code TEXT NOT NULL UNIQUE,
      description TEXT NOT NULL,
      status TEXT NOT NULL,
      weight_grams INTEGER CHECK(weight_grams > 0 AND weight_grams <= 1000000),
      price INTEGER,
      created_at TEXT NOT NULL
    )''');
  // Ачаа устахад түүх нь хамт устна (CASCADE). Төлөв бүрт нэг л удаа орно.
  await db.execute('''
    CREATE TABLE status_history(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      parcel_id INTEGER NOT NULL REFERENCES parcels(id) ON DELETE CASCADE,
      status TEXT NOT NULL,
      changed_at TEXT NOT NULL,
      UNIQUE(parcel_id, status)
    )''');
  await db.execute('CREATE INDEX idx_parcels_owner ON parcels(owner_id)');
}

Future<void> _seedAdmin(Database db) async {
  final salt = newSalt();
  await db.insert('users', {
    'name': 'Админ',
    'phone': seedAdminPhone,
    'password_hash': hashPassword(seedAdminPassword, salt),
    'password_salt': salt,
    'role': 'admin',
  });
}
