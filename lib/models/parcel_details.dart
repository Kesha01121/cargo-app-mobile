import 'parcel.dart';
import 'status_change.dart';

class ParcelDetails {
  const ParcelDetails({
    required this.parcel,
    required this.ownerName,
    required this.ownerPhone,
    required this.history,
  });

  final Parcel parcel;
  final String ownerName;
  final String ownerPhone;
  final List<StatusChange> history;
}
