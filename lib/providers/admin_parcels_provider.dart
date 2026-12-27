import 'package:flutter/foundation.dart';

import '../core/cargo_exception.dart';
import '../data/parcel_repository.dart';
import '../models/app_user.dart';
import '../models/owned_parcel.dart';
import '../models/parcel_details.dart';
import '../models/parcel_status.dart';

class AdminParcelsProvider extends ChangeNotifier {
  AdminParcelsProvider(this._repository);

  final ParcelRepository _repository;

  late AppUser _user;
  List<OwnedParcel> _parcels = [];
  Map<ParcelStatus, int> _counts = {};
  String _search = '';
  ParcelStatus? _status;
  bool _isLoading = true;
  bool _hasError = false;
  String? _syncError;

  List<OwnedParcel> get parcels => _parcels;
  ParcelStatus? get status => _status;
  bool get isLoading => _isLoading;
  bool get hasError =>
      _hasError || (_syncError != null && _parcels.isEmpty && !isFiltered);
  String? get syncError => _syncError;
  bool get isFiltered => _search.isNotEmpty || _status != null;

  int countOf(ParcelStatus status) => _counts[status] ?? 0;

  void open(AppUser user) {
    _user = user;
    _parcels = [];
    _counts = {};
    _search = '';
    _status = null;
    _isLoading = true;
    _hasError = false;
    _syncError = null;
    _syncAndLoad();
  }

  void refresh() {
    _isLoading = true;
    _hasError = false;
    notifyListeners();
    _syncAndLoad();
  }

  void setSearch(String value) {
    _search = value.trim();
    _load();
  }

  void toggleStatus(ParcelStatus status) {
    _status = _status == status ? null : status;
    notifyListeners();
    _load();
  }

  Future<ParcelDetails> getDetails(int id) => _repository.getDetails(_user, id);

  Future<void> setWeight(int id, int weightGrams) async {
    await _repository.setWeight(_user, id, weightGrams);
    await _load();
  }

  Future<void> changeStatus(int id, ParcelStatus to) async {
    await _repository.changeStatus(_user, id, to);
    await _load();
  }

  Future<void> _syncAndLoad() async {
    final user = _user;
    String? error;
    try {
      await _repository.sync(user);
    } on CargoException catch (e) {
      error = e.message;
    } catch (e) {
      debugPrint('Серверээс уншихад алдаа: $e');
      error = 'Серверээс уншиж чадсангүй';
    }
    if (user.id != _user.id) return;
    _syncError = error;
    await _load();
  }

  Future<void> _load() async {
    final search = _search;
    final status = _status;
    try {
      final counts = await _repository.countByStatus(_user);
      final parcels = await _repository.getAll(
        _user,
        search: search,
        status: status,
      );
      if (search != _search || status != _status) return;
      _counts = counts;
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
