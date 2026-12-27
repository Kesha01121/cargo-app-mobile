import 'parcel_status.dart';

class CloudParcel {
  const CloudParcel({
    required this.trackCode,
    required this.ownerName,
    required this.ownerPhone,
    required this.description,
    required this.status,
    required this.weightGrams,
    required this.price,
    required this.history,
  });

  final String trackCode;
  final String ownerName;
  final String ownerPhone;
  final String description;
  final ParcelStatus status;
  final int? weightGrams;
  final int? price;
  final Map<ParcelStatus, DateTime> history;
}
