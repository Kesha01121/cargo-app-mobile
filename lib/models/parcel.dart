import 'parcel_status.dart';

/// Нэг ачаа (parcels хүснэгтийн мөр).
class Parcel {
  const Parcel({
    required this.id,
    required this.ownerId,
    required this.trackCode,
    required this.description,
    required this.status,
    required this.createdAt,
    this.weightGrams,
    this.price,
  });

  factory Parcel.fromMap(Map<String, Object?> map) => Parcel(
    id: map['id'] as int,
    ownerId: map['owner_id'] as int,
    trackCode: map['track_code'] as String,
    description: map['description'] as String,
    status: ParcelStatus.values.byName(map['status'] as String),
    weightGrams: map['weight_grams'] as int?,
    price: map['price'] as int?,
    createdAt: DateTime.parse(map['created_at'] as String),
  );

  final int id;
  final int ownerId;
  final String trackCode;
  final String description;
  final ParcelStatus status;
  final DateTime createdAt;

  /// Жинлээгүй бол null.
  final int? weightGrams;

  /// Жинлэх үед бодогдоно, түүнээс өмнө null.
  final int? price;
}
