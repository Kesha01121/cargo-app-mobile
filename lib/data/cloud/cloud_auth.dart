import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/cargo_exception.dart';
import '../../models/app_user.dart';
import 'cloud_guard.dart';

class CloudAuth {
  CloudAuth(this._auth, this._db);

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  bool get isSignedIn => _auth.currentUser != null;

  Future<void> register({
    required String name,
    required String phone,
    required String password,
  }) => guardCloud(() async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: _emailOf(phone),
      password: password,
    );
    final user = credential.user!;
    try {
      await _db.collection('users').doc(user.uid).set({
        'name': name,
        'phone': phone,
        'role': UserRole.customer.name,
      });
    } catch (_) {
      await user.delete();
      rethrow;
    }
  });

  Future<({String name, UserRole role})> login(String phone, String password) =>
      guardCloud(() async {
        final credential = await _auth.signInWithEmailAndPassword(
          email: _emailOf(phone),
          password: password,
        );
        final doc = await _db
            .collection('users')
            .doc(credential.user!.uid)
            .get();
        final data = doc.data();
        if (data == null) {
          await _auth.signOut();
          throw const CargoException('Хэрэглэгчийн мэдээлэл олдсонгүй');
        }
        return (
          name: data['name'] as String,
          role: UserRole.values.byName(data['role'] as String),
        );
      });

  Future<void> logout() => _auth.signOut();

  String _emailOf(String phone) => '$phone@test.com';
}
