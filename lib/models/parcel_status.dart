/// Ачааны төлөв. Дараалал нь enum-ийн дараалалтай ижил.
enum ParcelStatus {
  registered('Бүртгүүлсэн'),
  arrived('Агуулахад ирсэн'),
  inTransit('Тээвэрлэж байна'),
  inUb('УБ-д ирсэн'),
  delivered('Олгосон');

  const ParcelStatus(this.label);

  /// Дэлгэцэд харуулах нэр. Өгөгдлийн санд [name]-ийг хадгална.
  final String label;

  /// Дараагийн шат; «Олгосон» бол null.
  ParcelStatus? get next => switch (this) {
    registered => arrived,
    arrived => inTransit,
    inTransit => inUb,
    inUb => delivered,
    delivered => null,
  };
}
