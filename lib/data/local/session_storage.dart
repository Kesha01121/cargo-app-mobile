import 'package:shared_preferences/shared_preferences.dart';

/// Нэвтэрсэн хэрэглэгчийн id-г хадгална: аппыг дахин нээхэд нэвтэрсэн хэвээр
/// байхад хэрэгтэй. Нууц үг, ролийг энд хадгалахгүй; ролийг үргэлж сангаас
/// уншина.
class SessionStorage {
  static const _key = 'session_user_id';

  Future<int?> read() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_key);
  }

  Future<void> write(int userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_key, userId);
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
