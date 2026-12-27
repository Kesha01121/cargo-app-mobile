import 'package:sqflite/sqflite.dart';

import '../../core/cargo_exception.dart';
import '../../models/app_user.dart';
import '../../models/cloud_parcel.dart';
import '../../models/owned_parcel.dart';
import '../../models/parcel.dart';
import '../../models/parcel_status.dart';
import '../../models/status_change.dart';

class ParcelDao {
  ParcelDao(this._db);

  final Database _db;

  static const _selectWithOwner = '''
      SELECT parcels.*, users.name AS owner_name, users.phone AS owner_phone
      FROM parcels
      JOIN users ON users.id = parcels.owner_id''';

  Future<int> insert({
    required int ownerId,
    required String trackCode,
    required String description,
    required DateTime now,
  }) => _guardTrackCode(
    () => _db.transaction((txn) async {
      final id = await txn.insert('parcels', {
        'owner_id': ownerId,
        'track_code': trackCode,
        'description': description,
        'status': ParcelStatus.registered.name,
        'created_at': now.toIso8601String(),
      });
      await _insertHistory(txn, id, ParcelStatus.registered, now);
      return id;
    }),
  );

  Future<Parcel?> getById(int id) async {
    final rows = await _db.query('parcels', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : Parcel.fromMap(rows.first);
  }

  Future<List<Parcel>> getByOwner(int ownerId) async {
    final rows = await _db.query(
      'parcels',
      where: 'owner_id = ?',
      whereArgs: [ownerId],
      orderBy: 'created_at DESC, id DESC',
    );
    return rows.map(Parcel.fromMap).toList();
  }

  Future<List<OwnedParcel>> getAll({
    required String search,
    ParcelStatus? status,
  }) async {
    final rows = await _db.rawQuery(
      '''
      $_selectWithOwner
      WHERE (instr(parcels.track_code, ?) > 0 OR instr(users.phone, ?) > 0)
        ${status == null ? '' : 'AND parcels.status = ?'}
      ORDER BY parcels.created_at DESC, parcels.id DESC
      ''',
      [search, search, ?status?.name],
    );
    return rows.map(OwnedParcel.fromMap).toList();
  }

  Future<OwnedParcel> getWithOwner(int id) async {
    final rows = await _db.rawQuery('$_selectWithOwner WHERE parcels.id = ?', [
      id,
    ]);
    return OwnedParcel.fromMap(rows.single);
  }

  Future<Map<ParcelStatus, int>> countByStatus() async {
    final rows = await _db.rawQuery(
      'SELECT status, COUNT(*) AS total FROM parcels GROUP BY status',
    );
    return {
      for (final row in rows)
        ParcelStatus.values.byName(row['status'] as String):
            row['total'] as int,
    };
  }

  Future<List<StatusChange>> getHistory(int parcelId) async {
    final rows = await _db.query(
      'status_history',
      where: 'parcel_id = ?',
      whereArgs: [parcelId],
      orderBy: 'id',
    );
    return rows.map(StatusChange.fromMap).toList();
  }

  Future<void> updateInfo(
    int id, {
    required String trackCode,
    required String description,
  }) => _guardTrackCode(() async {
    final count = await _db.update(
      'parcels',
      {'track_code': trackCode, 'description': description},
      where: 'id = ? AND status = ?',
      whereArgs: [id, ParcelStatus.registered.name],
    );
    _expectChanged(count);
  });

  Future<void> delete(int id) async {
    final count = await _db.delete(
      'parcels',
      where: 'id = ? AND status = ?',
      whereArgs: [id, ParcelStatus.registered.name],
    );
    _expectChanged(count);
  }

  Future<void> setWeight(
    int id, {
    required int weightGrams,
    required int price,
  }) async {
    final count = await _db.update(
      'parcels',
      {'weight_grams': weightGrams, 'price': price},
      where: 'id = ? AND status = ?',
      whereArgs: [id, ParcelStatus.arrived.name],
    );
    _expectChanged(count);
  }

  Future<void> changeStatus(
    int id, {
    required ParcelStatus from,
    required ParcelStatus to,
    required DateTime now,
  }) => _db.transaction((txn) async {
    final count = await txn.update(
      'parcels',
      {'status': to.name},
      where: 'id = ? AND status = ?',
      whereArgs: [id, from.name],
    );
    _expectChanged(count);
    await _insertHistory(txn, id, to, now);
  });

  Future<void> replaceAll(List<CloudParcel> parcels, {required int? ownerId}) =>
      _db.transaction((txn) async {
        final saved = await txn.query(
          'parcels',
          columns: ['id', 'track_code'],
          where: ownerId == null ? null : 'owner_id = ?',
          whereArgs: [?ownerId],
        );
        final codes = parcels.map((p) => p.trackCode).toSet();
        for (final row in saved) {
          if (codes.contains(row['track_code'])) continue;
          await txn.delete('parcels', where: 'id = ?', whereArgs: [row['id']]);
        }
        for (final parcel in parcels) {
          await _save(txn, parcel);
        }
      });

  Future<void> _save(Transaction txn, CloudParcel parcel) async {
    final values = {
      'owner_id': await _ownerId(txn, parcel),
      'track_code': parcel.trackCode,
      'description': parcel.description,
      'status': parcel.status.name,
      'weight_grams': parcel.weightGrams,
      'price': parcel.price,
      'created_at': parcel.history[ParcelStatus.registered]!.toIso8601String(),
    };
    final rows = await txn.query(
      'parcels',
      columns: ['id'],
      where: 'track_code = ?',
      whereArgs: [parcel.trackCode],
    );
    final int id;
    if (rows.isEmpty) {
      id = await txn.insert('parcels', values);
    } else {
      id = rows.first['id'] as int;
      await txn.update('parcels', values, where: 'id = ?', whereArgs: [id]);
    }
    await txn.delete('status_history', where: 'parcel_id = ?', whereArgs: [id]);
    for (final MapEntry(key: status, value: time) in parcel.history.entries) {
      await _insertHistory(txn, id, status, time);
    }
  }

  Future<int> _ownerId(Transaction txn, CloudParcel parcel) async {
    final rows = await txn.query(
      'users',
      columns: ['id'],
      where: 'phone = ?',
      whereArgs: [parcel.ownerPhone],
    );
    if (rows.isNotEmpty) return rows.first['id'] as int;
    return txn.insert('users', {
      'name': parcel.ownerName,
      'phone': parcel.ownerPhone,
      'password_hash': '',
      'password_salt': '',
      'role': UserRole.customer.name,
    });
  }

  Future<void> _insertHistory(
    Transaction txn,
    int parcelId,
    ParcelStatus status,
    DateTime now,
  ) => txn.insert('status_history', {
    'parcel_id': parcelId,
    'status': status.name,
    'changed_at': now.toIso8601String(),
  });

  void _expectChanged(int count) {
    if (count == 0) {
      throw const CargoException(
        'Ачаа олдсонгүй эсвэл төлөв нь өөрчлөгдсөн байна',
      );
    }
  }

  Future<T> _guardTrackCode<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError('parcels.track_code')) {
        throw const CargoException('Энэ трак код бүртгэлтэй байна');
      }
      rethrow;
    }
  }
}
