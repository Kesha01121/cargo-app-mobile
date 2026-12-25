import '../core/cargo_exception.dart';
import '../core/parcel_rules.dart';
import '../core/validators.dart';
import '../models/app_user.dart';
import '../models/parcel.dart';
import '../models/parcel_details.dart';
import 'local/parcel_dao.dart';

/// Ачааны үйлдлүүд. Санд хандахын өмнө энд эрх, дүрмийг шалгана: дэлгэц
/// товчоо нуугаагүй байсан ч дүрэм зөрчигдөхгүй.
class ParcelRepository {
  ParcelRepository(this._dao);

  final ParcelDao _dao;

  Future<List<Parcel>> getMine(AppUser user) => _dao.getByOwner(user.id);

  Future<ParcelDetails> getDetails(AppUser user, int id) async {
    final parcel = await _find(user, id);
    return ParcelDetails(parcel: parcel, history: await _dao.getHistory(id));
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

  /// Бусдын ачааг «байхгүй» гэж хариулна.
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
