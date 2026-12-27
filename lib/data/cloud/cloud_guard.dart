import 'dart:async';

import 'package:firebase_core/firebase_core.dart';

import '../../core/cargo_exception.dart';

Future<T> guardCloud<T>(Future<T> Function() action) async {
  try {
    return await action().timeout(const Duration(seconds: 15));
  } on TimeoutException {
    throw const OfflineException();
  } on FirebaseException catch (e) {
    throw switch (e.code) {
      'unavailable' || 'network-request-failed' => const OfflineException(),
      'email-already-in-use' => const CargoException(
        'Энэ утас бүртгэлтэй байна',
      ),
      'invalid-credential' || 'wrong-password' || 'user-not-found' =>
        const CargoException('Утас эсвэл нууц үг буруу байна'),
      'too-many-requests' => const CargoException(
        'Олон удаа оролдлоо. Түр хүлээгээд дахин оролдоно уу',
      ),
      'permission-denied' => const CargoException(
        'Сервер зөвшөөрсөнгүй. Жагсаалтаа шинэчлээд дахин оролдоно уу',
      ),
      'not-found' => const CargoException(
        'Ачаа олдсонгүй. Жагсаалтаа шинэчилнэ үү',
      ),
      _ => CargoException('Серверийн алдаа: ${e.code}'),
    };
  }
}
