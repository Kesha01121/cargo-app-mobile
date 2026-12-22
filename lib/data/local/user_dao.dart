import 'package:sqflite/sqflite.dart';

import '../../core/cargo_exception.dart';
import '../../core/password_hasher.dart';
import '../../models/app_user.dart';

/// users хүснэгттэй ажиллах цорын ганц газар.
class UserDao {
  UserDao(this._db);

  final Database _db;

  /// Шинэ хэрэглэгч. Роль параметр байхгүй: аппаас бүртгүүлсэн хүн
  /// үргэлж customer байна.
  Future<AppUser> insertCustomer({
    required String name,
    required String phone,
    required String password,
  }) async {
    final salt = newSalt();
    try {
      final id = await _db.insert('users', {
        'name': name,
        'phone': phone,
        'password_hash': hashPassword(password, salt),
        'password_salt': salt,
        'role': UserRole.customer.name,
      });
      return AppUser(id: id, name: name, phone: phone, role: UserRole.customer);
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw const CargoException('Энэ утас бүртгэлтэй байна');
      }
      rethrow;
    }
  }

  /// Утас, нууц үг таарвал хэрэглэгчийг, үгүй бол null буцаана.
  Future<AppUser?> findByCredentials(String phone, String password) async {
    final rows = await _db.query(
      'users',
      where: 'phone = ?',
      whereArgs: [phone],
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    final hash = hashPassword(password, row['password_salt'] as String);
    return hash == row['password_hash'] ? AppUser.fromMap(row) : null;
  }

  Future<AppUser?> getById(int id) async {
    final rows = await _db.query('users', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : AppUser.fromMap(rows.first);
  }
}
