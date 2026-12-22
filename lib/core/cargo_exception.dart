/// Системийн дүрэм зөрчигдсөн үеийн алдаа.
/// [message]-ийг хэрэглэгчид шууд харуулж болно.
class CargoException implements Exception {
  const CargoException(this.message);

  final String message;

  @override
  String toString() => message;
}
