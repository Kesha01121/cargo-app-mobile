import 'package:flutter/foundation.dart';

import '../core/cargo_exception.dart';
import '../data/parcel_repository.dart';
import '../models/app_user.dart';
import '../models/parcel.dart';
import '../models/parcel_details.dart';
import '../models/parcel_status.dart';

class MyParcelsProvider extends ChangeNotifier {
  MyParcelsProvider(this._repository);

  final ParcelRepository _repository;

  late AppUser _user;
  List<Parcel> _parcels = [];
  bool _isLoading = true;
  bool _hasError = false;
  String? _syncError;

  List<Parcel> get parcels => _parcels;
  bool get isLoading => _isLoading;
  bool get hasError => _hasError || (_syncError != null && _parcels.isEmpty);
  String? get syncError => _syncError;

  Iterable<Parcel> get _active =>
      _parcels.where((p) => p.status != ParcelStatus.delivered);

  int get totalDue => _active.fold(0, (sum, p) => sum + (p.price ?? 0));

  int get unweighedCount => _active.where((p) => p.price == null).length;

  void open(AppUser user) {
    _user = user;
    _parcels = [];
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

  Future<ParcelDetails> getDetails(int id) => _repository.getDetails(_user, id);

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
    final user = _user;
    try {
      final parcels = await _repository.getMine(user);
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
