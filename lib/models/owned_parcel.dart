import 'parcel.dart';

class OwnedParcel {
  const OwnedParcel({
    required this.parcel,
    required this.ownerName,
    required this.ownerPhone,
  });

  factory OwnedParcel.fromMap(Map<String, Object?> map) => OwnedParcel(
    parcel: Parcel.fromMap(map),
    ownerName: map['owner_name'] as String,
    ownerPhone: map['owner_phone'] as String,
  );

  final Parcel parcel;
  final String ownerName;
  final String ownerPhone;
}
