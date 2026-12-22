import 'config.dart';

/// Үнэ = жин × тариф, бүхэл төгрөгт дугуйлна, доод тал нь 3000₮.
///
/// Жинг граммаар (бүхэл тоо) авдаг: 1.234 * 2500 гэх мэт бутархай үржвэрт
/// гардаг double-ийн алдаанаас зайлсхийнэ. 500 нэмээд 1000-д бүхлээр
/// хуваах нь ойрын бүхэл рүү дугуйлж байгаа хэрэг.
int calculatePrice(int weightGrams, {int? tariffPerKg}) {
  final tariff = tariffPerKg ?? AppConfig.tariffPerKg;
  final price = (weightGrams * tariff + 500) ~/ 1000;
  return price < AppConfig.minPrice ? AppConfig.minPrice : price;
}
