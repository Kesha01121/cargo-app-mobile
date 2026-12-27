class CargoException implements Exception {
  const CargoException(this.message);

  final String message;

  @override
  String toString() => message;
}

class OfflineException extends CargoException {
  const OfflineException() : super('Интернэт холболтоо шалгана уу');
}
