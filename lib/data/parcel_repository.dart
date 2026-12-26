import '../core/cargo_exception.dart';
import '../core/parcel_rules.dart';
import '../core/price.dart';
import '../core/validators.dart';
import '../models/app_user.dart';
import '../models/owned_parcel.dart';
import '../models/parcel.dart';
import '../models/parcel_details.dart';
import '../models/parcel_status.dart';
import 'local/parcel_dao.dart';

class ParcelRepository {
  ParcelRepository(this._dao);

  final ParcelDao _dao;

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
    checkWeigh(user, await _find(user, id), weightGrams);
    await _dao.setWeight(
      id,
      weightGrams: weightGrams,
      price: calculatePrice(weightGrams),
    );
  }

  Future<void> changeStatus(AppUser user, int id, ParcelStatus to) async {
    final parcel = await _find(user, id);
    checkTransition(user, parcel, to);
    await _dao.changeStatus(
      id,
      from: parcel.status,
      to: to,
      now: DateTime.now(),
    );
  }

  Future<void> add(
    AppUser user, {
    required String trackCode,
    required String description,
  }) async {
    _checkInput(trackCode, description);
    await _dao.insert(
      ownerId: user.id,
      trackCode: normalizeTrackCode(trackCode),
      description: description.trim(),
      now: DateTime.now(),
    );
  }

  Future<void> update(
    AppUser user,
    int id, {
    required String trackCode,
    required String description,
  }) async {
    checkModify(user, await _find(user, id));
    _checkInput(trackCode, description);
    await _dao.updateInfo(
      id,
      trackCode: normalizeTrackCode(trackCode),
      description: description.trim(),
    );
  }

  Future<void> delete(AppUser user, int id) async {
    checkModify(user, await _find(user, id));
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
