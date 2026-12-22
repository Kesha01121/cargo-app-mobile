import 'package:flutter/foundation.dart';

import '../core/cargo_exception.dart';
import '../data/auth_repository.dart';
import '../models/app_user.dart';

/// Хэн нэвтэрсэн бэ гэдэг төлөв. Router үүнийг сонсож (refreshListenable)
/// нэвтрэх, гарах үед зөв дэлгэц рүү шилжүүлнэ.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._repository);

  final AuthRepository _repository;

  AppUser? _user;
  bool _isRestoring = true;
  bool _isBusy = false;
  String? _error;

  AppUser? get user => _user;

  /// Апп нээгдээд хадгалсан сешнийг уншиж байгаа үе.
  bool get isRestoring => _isRestoring;

  /// Нэвтрэх эсвэл бүртгүүлэх үйлдэл явж байна.
  bool get isBusy => _isBusy;

  /// Сүүлийн үйлдлийн алдаа.
  String? get error => _error;

  Future<void> restore() async {
    try {
      _user = await _repository.restore();
    } catch (e) {
      // Сешнийг уншиж чадаагүй бол дахин нэвтрүүлнэ.
      debugPrint('Сешн сэргээж чадсангүй: $e');
    }
    _isRestoring = false;
    notifyListeners();
  }

  Future<void> login(String phone, String password) =>
      _run(() => _repository.login(phone, password));

  Future<void> register({
    required String name,
    required String phone,
    required String password,
  }) => _run(
    () => _repository.register(name: name, phone: phone, password: password),
  );

  Future<void> logout() async {
    await _repository.logout();
    _user = null;
    notifyListeners();
  }

  /// Нэвтрэх, бүртгүүлэх дэлгэц хооронд шилжихэд хуучин алдааг арилгана.
  void clearError() {
    if (_error == null) return;
    _error = null;
    notifyListeners();
  }

  Future<void> _run(Future<AppUser> Function() action) async {
    if (_isBusy) return;
    _isBusy = true;
    _error = null;
    notifyListeners();
    try {
      _user = await action();
    } on CargoException catch (e) {
      _error = e.message;
    } catch (e) {
      debugPrint('Нэвтрэлтийн алдаа: $e');
      _error = 'Алдаа гарлаа. Дахин оролдоно уу';
    }
    _isBusy = false;
    notifyListeners();
  }
}
