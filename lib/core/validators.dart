import 'config.dart';

// Формын шалгалт: зөв бол null, буруу бол харуулах мессеж буцаана.

String? validateName(String? value) {
  final v = value?.trim() ?? '';
  if (v.isEmpty) return 'Нэрээ оруулна уу';
  if (v.length < 2) return 'Хамгийн багадаа 2 тэмдэгт';
  return null;
}

/// 8 оронтой, 6–9-өөр эхэлнэ.
String? validatePhone(String? value) {
  final v = value?.trim() ?? '';
  if (v.isEmpty) return 'Утасны дугаараа оруулна уу';
  if (!RegExp(r'^[6-9][0-9]{7}$').hasMatch(v)) {
    return 'Утас 8 оронтой, 6–9-өөр эхэлнэ';
  }
  return null;
}

String? validatePassword(String? value) {
  final v = value ?? '';
  if (v.isEmpty) return 'Нууц үгээ оруулна уу';
  if (v.length < 6) return 'Хамгийн багадаа 6 тэмдэгт';
  return null;
}

/// Трак кодыг хадгалах хэлбэр: хоосон зайгүй, том үсгээр.
String normalizeTrackCode(String value) => value.trim().toUpperCase();

/// 8–20 тэмдэгт, зөвхөн латин үсэг ба тоо.
String? validateTrackCode(String? value) {
  final v = normalizeTrackCode(value ?? '');
  if (v.isEmpty) return 'Трак кодоо оруулна уу';
  if (!RegExp(r'^[A-Z0-9]+$').hasMatch(v)) {
    return 'Зөвхөн латин үсэг, тоо байна';
  }
  if (v.length < 8 || v.length > 20) return 'Трак код 8–20 тэмдэгт байна';
  return null;
}

String? validateDescription(String? value) {
  if ((value?.trim() ?? '').isEmpty) return 'Барааны тайлбар оруулна уу';
  return null;
}

/// «2.5» эсвэл «2,5» кг-ийг грамм болгоно. Тоо биш, эсвэл таслалаас хойш
/// 3-аас олон оронтой (граммаас нарийн) бол null.
int? parseWeightGrams(String? value) {
  final v = (value?.trim() ?? '').replaceAll(',', '.');
  final match = RegExp(r'^([0-9]{1,6})(?:\.([0-9]{1,3}))?$').firstMatch(v);
  if (match == null) return null;
  final kg = int.parse(match.group(1)!);
  final grams = int.parse((match.group(2) ?? '').padRight(3, '0'));
  return kg * 1000 + grams;
}

/// 0-ээс их, 1000 кг хүртэл.
String? validateWeight(String? value) {
  if ((value?.trim() ?? '').isEmpty) return 'Жин оруулна уу';
  final grams = parseWeightGrams(value);
  if (grams == null) return 'Жинг тоогоор бичнэ үү (жишээ: 2.5)';
  if (grams <= 0) return 'Жин 0-ээс их байна';
  if (grams > AppConfig.maxWeightGrams) return 'Жин 1000 кг-аас ихгүй байна';
  return null;
}
