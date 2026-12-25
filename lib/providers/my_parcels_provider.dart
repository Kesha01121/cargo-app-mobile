import 'package:flutter/foundation.dart';

import '../data/parcel_repository.dart';
import '../models/app_user.dart';
import '../models/parcel.dart';
import '../models/parcel_details.dart';
import '../models/parcel_status.dart';

/// Нэвтэрсэн хэрэглэгчийн ачаанууд. Нэмэх, засах, устгах бүрийн дараа
/// жагсаалтыг сангаас дахин уншина.
class MyParcelsProvider extends ChangeNotifier {
  MyParcelsProvider(this._repository);

  final ParcelRepository _repository;

  late AppUser _user;
  List<Parcel> _parcels = [];
  bool _isLoading = true;
  bool _hasError = false;

  List<Parcel> get parcels => _parcels;
  bool get isLoading => _isLoading;
  bool get hasError => _hasError;

  /// Олгогдоогүй ачаанууд.
  Iterable<Parcel> get _active =>
      _parcels.where((p) => p.status != ParcelStatus.delivered);

  /// Олгогдоогүй ачаануудын нийт төлбөр.
  int get totalDue => _active.fold(0, (sum, p) => sum + (p.price ?? 0));

  /// Жинлээгүй тул нийт төлбөрт ороогүй ачааны тоо.
  int get unweighedCount => _active.where((p) => p.price == null).length;

  /// Нүүр дэлгэц нээгдэхэд дуудна. Өмнөх хүний жагсаалт үлдэхгүй.
  void open(AppUser user) {
    _user = user;
    _parcels = [];
    _isLoading = true;
    _hasError = false;
    _load();
  }

  void retry() {
    _isLoading = true;
    _hasError = false;
    notifyListeners();
    _load();
  }

  Future<ParcelDetails> getDetails(int id) => _repository.getDetails(_user, id);

  // Доорх гурав дүрэм зөрчвөл CargoException шиднэ, дэлгэц нь харуулна.

  Future<void> add({
    required String trackCode,
    required String description,
  }) async {
    await _repository.add(
      _user,
      trackCode: trackCode,
      description: description,
    );
    await _load();
  }

  Future<void> update(
    int id, {
    required String trackCode,
    required String description,
  }) async {
    await _repository.update(
      _user,
      id,
      trackCode: trackCode,
      description: description,
    );
    await _load();
  }

  Future<void> delete(int id) async {
    await _repository.delete(_user, id);
    await _load();
  }

  Future<void> _load() async {
    final user = _user;
    try {
      final parcels = await _repository.getMine(user);
      // Уншиж байх зуур өөр хүн нэвтэрсэн бол хуучин хариуг хаяна.
      if (user.id != _user.id) return;
      _parcels = parcels;
      _hasError = false;
    } catch (e) {
      debugPrint('Ачаа уншихад алдаа: $e');
      _hasError = true;
    }
    _isLoading = false;
    notifyListeners();
  }
}
