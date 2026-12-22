/// Аппын тогтмол утгууд.
class AppConfig {
  AppConfig._();

  /// Оюутны код. Тариф үүний сүүлийн цифрээс бодогдоно.
  static const studentCode = '23B1NUM0577';

  /// Хамгийн бага үнэ, ₮.
  static const minPrice = 3000;

  /// Нэг ачааны дээд жин, грамм (1000 кг).
  static const maxWeightGrams = 1000 * 1000;

  /// 1 кг-ийн тариф, ₮.
  static final int tariffPerKg = tariffFor(studentCode);

  /// Тариф = 2500 + 100 × (кодын сүүлийн цифр).
  static int tariffFor(String code) {
    final lastDigit = int.parse(code[code.length - 1]);
    return 2500 + 100 * lastDigit;
  }
}
