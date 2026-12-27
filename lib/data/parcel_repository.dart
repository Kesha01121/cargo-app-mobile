import '../core/cargo_exception.dart';
import '../core/parcel_rules.dart';
import '../core/price.dart';
import '../core/validators.dart';
import '../models/app_user.dart';
import '../models/owned_parcel.dart';
import '../models/parcel.dart';
import '../models/parcel_details.dart';
import '../models/parcel_status.dart';
import 'cloud/cloud_parcels.dart';
import 'local/parcel_dao.dart';

class ParcelRepository {
  ParcelRepository(this._dao, [this._cloud]);

  final ParcelDao _dao;
  final CloudParcels? _cloud;

  Future<void> sync(AppUser user) async {
    final cloud = _cloud;
    if (cloud == null) return;
    final parcels = await cloud.getAll(user);
    await _dao.replaceAll(parcels, ownerId: user.isAdmin ? null : user.id);
  }

  Future<List<Parcel>> getMine(AppUser user) => _dao.getByOwner(user.id);

  Future<List<OwnedParcel>> getAll(
    AppUser user, {
    String search = '',
    ParcelStatus? status,
  }) async {
    checkAdmin(user);
    return _dao.getAll(search: normalizeTrackCode(search), status: status);
  }

  Future<Map<ParcelStatus, int>> countByStatus(AppUser user) async {
    checkAdmin(user);
    return _dao.countByStatus();
  }

  Future<ParcelDetails> getDetails(AppUser user, int id) async {
    await _find(user, id);
    final item = await _dao.getWithOwner(id);
    return ParcelDetails(
      parcel: item.parcel,
      ownerName: item.ownerName,
      ownerPhone: item.ownerPhone,
      history: await _dao.getHistory(id),
    );
  }

  Future<void> setWeight(AppUser user, int id, int weightGrams) async {
    final parcel = await _find(user, id);
    checkWeigh(user, parcel, weightGrams);
    final price = calculatePrice(weightGrams);
    await _cloud?.setWeight(
      parcel.trackCode,
      weightGrams: weightGrams,
      price: price,
    );
    await _dao.setWeight(id, weightGrams: weightGrams, price: price);
  }

  Future<void> changeStatus(AppUser user, int id, ParcelStatus to) async {
    final parcel = await _find(user, id);
    checkTransition(user, parcel, to);
    final now = DateTime.now();
    await _cloud?.changeStatus(parcel.trackCode, to: to, now: now);
    await _dao.changeStatus(id, from: parcel.status, to: to, now: now);
  }

  Future<void> add(
    AppUser user, {
    required String trackCode,
    required String description,
  }) async {
    _checkInput(trackCode, description);
    final code = normalizeTrackCode(trackCode);
    final text = description.trim();
    final now = DateTime.now();
    await _cloud?.add(user, trackCode: code, description: text, now: now);
    await _dao.insert(
      ownerId: user.id,
      trackCode: code,
      description: text,
      now: now,
    );
  }

  Future<void> update(
    AppUser user,
    int id, {
    required String trackCode,
    required String description,
  }) async {
    final parcel = await _find(user, id);
    checkModify(user, parcel);
    _checkInput(trackCode, description);
    final code = normalizeTrackCode(trackCode);
    final text = description.trim();
    await _cloud?.update(user, parcel, trackCode: code, description: text);
    await _dao.updateInfo(id, trackCode: code, description: text);
  }

  Future<void> delete(AppUser user, int id) async {
    final parcel = await _find(user, id);
    checkModify(user, parcel);
    await _cloud?.delete(parcel.trackCode);
    await _dao.delete(id);
  }

  Future<Parcel> _find(AppUser user, int id) async {
    final parcel = await _dao.getById(id);
    if (parcel == null || !canView(user, parcel)) {
      throw const CargoException('Ачаа олдсонгүй');
    }
    return parcel;
  }

  void _checkInput(String trackCode, String description) {
    final error =
        validateTrackCode(trackCode) ?? validateDescription(description);
    if (error != null) throw CargoException(error);
  }
}
