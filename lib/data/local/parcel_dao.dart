import 'package:sqflite/sqflite.dart';

import '../../core/cargo_exception.dart';
import '../../models/parcel.dart';
import '../../models/parcel_status.dart';
import '../../models/status_change.dart';

/// parcels, status_history хүснэгтийн үйлдлүүд. Эрхийн дүрмийг энд
/// шалгахгүй (core/parcel_rules.dart). WHERE-ийн утгыг үргэлж `?`-ээр дамжуулна.
class ParcelDao {
  ParcelDao(this._db);

  final Database _db;

  /// Ачаа ба түүхийн эхний мөрийг («Бүртгүүлсэн») нэг transaction-д бичнэ.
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

  /// Нэг хэрэглэгчийн ачаанууд, шинэ нь эхэндээ.
  Future<List<Parcel>> getByOwner(int ownerId) async {
    final rows = await _db.query(
      'parcels',
      where: 'owner_id = ?',
      whereArgs: [ownerId],
      orderBy: 'created_at DESC, id DESC',
    );
    return rows.map(Parcel.fromMap).toList();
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

  // Доорх засвар, устгал, жин, төлөв бүр WHERE-д хүлээгдэж буй төлөвийг
  // давхар шалгана. Дэлгэц нээлттэй байх зуур төлөв нь өөрчлөгдсөн бол
  // 0 мөр өөрчлөгдөж, алдаа шиднэ.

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

  /// Төлөв ба түүхийг нэг transaction-д бичнэ: аль нэг нь амжилтгүй бол
  /// хоёулаа буцна.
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

  /// track_code-ийн UNIQUE алдааг ойлгомжтой мессеж болгоно.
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
