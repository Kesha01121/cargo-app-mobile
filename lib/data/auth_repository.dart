import '../core/cargo_exception.dart';
import '../models/app_user.dart';
import 'cloud/cloud_auth.dart';
import 'local/session_storage.dart';
import 'local/user_dao.dart';

class AuthRepository {
  AuthRepository(this._users, this._session, [this._cloud]);

  final UserDao _users;
  final SessionStorage _session;
  final CloudAuth? _cloud;

  Future<AppUser> register({
    required String name,
    required String phone,
    required String password,
  }) async {
    name = name.trim();
    phone = phone.trim();
    final cloud = _cloud;
    final AppUser user;
    if (cloud == null) {
      user = await _users.insertCustomer(
        name: name,
        phone: phone,
        password: password,
      );
    } else {
      await cloud.register(name: name, phone: phone, password: password);
      user = await _users.save(
        name: name,
        phone: phone,
        password: password,
        role: UserRole.customer,
      );
    }
    await _session.write(user.id);
    return user;
  }

  Future<AppUser> login(String phone, String password) async {
    phone = phone.trim();
    final user =
        await _loginToCloud(phone, password) ??
        await _users.findByCredentials(phone, password);
    if (user == null) {
      throw const CargoException('Утас эсвэл нууц үг буруу байна');
    }
    await _session.write(user.id);
    return user;
  }

  Future<AppUser?> _loginToCloud(String phone, String password) async {
    final cloud = _cloud;
    if (cloud == null) return null;
    try {
      final profile = await cloud.login(phone, password);
      return await _users.save(
        name: profile.name,
        phone: phone,
        password: password,
        role: profile.role,
      );
    } on OfflineException {
      return null;
    }
  }

  Future<AppUser?> restore() async {
    final cloud = _cloud;
    if (cloud != null && !cloud.isSignedIn) return null;
    final id = await _session.read();
    return id == null ? null : _users.getById(id);
  }

  Future<void> logout() async {
    await _cloud?.logout();
    await _session.clear();
  }
}
