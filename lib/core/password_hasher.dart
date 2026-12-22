import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

// Нууц үгийг ил хадгалахгүй: PBKDF2-HMAC-SHA256 аргаар hash хийнэ.

/// Хэрэглэгч бүрд өөр санамсаргүй утга. Ижил нууц үгтэй хоёр хүний hash
/// үүний ачаар өөр гарна.
String newSalt() {
  final random = Random.secure();
  return base64Encode(List.generate(16, (_) => random.nextInt(256)));
}

/// Hash-ийг [iterations] удаа давтаж, өмнөх үр дүнтэй нь XOR хийнэ. Олон
/// давталт нь нууц үгийг таах оролдлогыг удаашруулна.
String hashPassword(String password, String salt, {int iterations = 10000}) {
  final hmac = Hmac(sha256, utf8.encode(password));
  var block = hmac.convert([...base64Decode(salt), 0, 0, 0, 1]).bytes;
  final result = [...block];
  for (var i = 1; i < iterations; i++) {
    block = hmac.convert(block).bytes;
    for (var j = 0; j < result.length; j++) {
      result[j] ^= block[j];
    }
  }
  return base64Encode(result);
}
