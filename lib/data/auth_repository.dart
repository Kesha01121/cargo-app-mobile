import '../core/cargo_exception.dart';
import '../models/app_user.dart';
import 'local/session_storage.dart';
import 'local/user_dao.dart';

/// Нэвтрэлтийн үйлдлүүд: сан (UserDao) ба хадгалсан сешнийг нэгтгэнэ.
class AuthRepository {
  AuthRepository(this._users, this._session);

  final UserDao _users;
  final SessionStorage _session;

  /// Бүртгээд шууд нэвтрүүлнэ. Утас давхардвал CargoException.
  Future<AppUser> register({
    required String name,
    required String phone,
    required String password,
  }) async {
    final user = await _users.insertCustomer(
      name: name.trim(),
      phone: phone.trim(),
      password: password,
    );
    await _session.write(user.id);
    return user;
  }

  /// Утас, нууц үгийн аль нь буруу болохыг зориуд хэлэхгүй: эс тэгвээс
  /// ямар дугаар бүртгэлтэйг таах боломжтой болно.
  Future<AppUser> login(String phone, String password) async {
    final user = await _users.findByCredentials(phone.trim(), password);
    if (user == null) {
      throw const CargoException('Утас эсвэл нууц үг буруу байна');
    }
    await _session.write(user.id);
    return user;
  }

  /// Өмнө нэвтэрсэн хэрэглэгч; байхгүй бол null.
  Future<AppUser?> restore() async {
    final id = await _session.read();
    return id == null ? null : _users.getById(id);
  }

  Future<void> logout() => _session.clear();
}
