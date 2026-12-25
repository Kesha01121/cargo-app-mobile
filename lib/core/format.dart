// Дэлгэцэд харуулах хэлбэрүүд.

/// 1234567 → «1,234,567₮».
String formatMoney(int amount) {
  final digits = amount.toString();
  final result = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) result.write(',');
    result.write(digits[i]);
  }
  return '$result₮';
}

/// Жинлээгүй ачааны үнэ null байна.
String formatPrice(int? price) =>
    price == null ? 'Жинлээгүй' : formatMoney(price);

/// 2500 → «2.5 кг», 3000 → «3 кг».
String formatWeight(int? grams) {
  if (grams == null) return 'Жинлээгүй';
  final kg = (grams / 1000).toString().replaceFirst(RegExp(r'\.0$'), '');
  return '$kg кг';
}

/// «2026.12.26 21:05»
String formatDate(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}.${two(d.month)}.${two(d.day)} ${two(d.hour)}:${two(d.minute)}';
}
