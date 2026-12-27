import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/cargo_exception.dart';
import '../../models/app_user.dart';
import '../../models/cloud_parcel.dart';
import '../../models/parcel.dart';
import '../../models/parcel_status.dart';
import 'cloud_guard.dart';

class CloudParcels {
  CloudParcels(this._auth, this._db);

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _parcels =>
      _db.collection('parcels');

  String get _uid {
    final user = _auth.currentUser;
    if (user == null) throw const CargoException('Гараад дахин нэвтэрнэ үү');
    return user.uid;
  }

  Future<List<CloudParcel>> getAll(AppUser user) => guardCloud(() async {
    final query = user.isAdmin
        ? _parcels
        : _parcels.where('ownerUid', isEqualTo: _uid);
    final result = await query.get(const GetOptions(source: Source.server));
    return result.docs.map(_fromDoc).toList();
  });

  Future<void> add(
    AppUser user, {
    required String trackCode,
    required String description,
    required DateTime now,
  }) => _create(
    trackCode,
    (tx) => tx.set(_parcels.doc(trackCode), _newParcel(user, description, now)),
  );

  Future<void> update(
    AppUser user,
    Parcel parcel, {
    required String trackCode,
    required String description,
  }) {
    final old = _parcels.doc(parcel.trackCode);
    if (trackCode == parcel.trackCode) {
      return _write((tx) => tx.update(old, {'description': description}));
    }
    return _create(trackCode, (tx) {
      tx.delete(old);
      tx.set(
        _parcels.doc(trackCode),
        _newParcel(user, description, parcel.createdAt),
      );
    });
  }

  Future<void> delete(String trackCode) =>
      _write((tx) => tx.delete(_parcels.doc(trackCode)));

  Future<void> setWeight(
    String trackCode, {
    required int weightGrams,
    required int price,
  }) => _write(
    (tx) => tx.update(_parcels.doc(trackCode), {
      'weightGrams': weightGrams,
      'price': price,
    }),
  );

  Future<void> changeStatus(
    String trackCode, {
    required ParcelStatus to,
    required DateTime now,
  }) => _write(
    (tx) => tx.update(_parcels.doc(trackCode), {
      'status': to.name,
      'history.${to.name}': Timestamp.fromDate(now),
    }),
  );

  Future<void> _create(
    String trackCode,
    void Function(Transaction tx) action,
  ) => guardCloud(() async {
    try {
      await _db.runTransaction((tx) async => action(tx));
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        throw const CargoException('Энэ трак код бүртгэлтэй байна');
      }
      rethrow;
    }
  });

  Future<void> _write(void Function(Transaction tx) action) =>
      guardCloud(() => _db.runTransaction((tx) async => action(tx)));

  Map<String, Object> _newParcel(
    AppUser user,
    String description,
    DateTime createdAt,
  ) => {
    'ownerUid': _uid,
    'ownerName': user.name,
    'ownerPhone': user.phone,
    'description': description,
    'status': ParcelStatus.registered.name,
    'history': {ParcelStatus.registered.name: Timestamp.fromDate(createdAt)},
  };

  CloudParcel _fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    final history = data['history'] as Map<String, dynamic>;
    return CloudParcel(
      trackCode: doc.id,
      ownerName: data['ownerName'] as String,
      ownerPhone: data['ownerPhone'] as String,
      description: data['description'] as String,
      status: ParcelStatus.values.byName(data['status'] as String),
      weightGrams: data['weightGrams'] as int?,
      price: data['price'] as int?,
      history: {
        for (final status in ParcelStatus.values)
          if (history[status.name] case final Timestamp time)
            status: time.toDate(),
      },
    );
  }
}
