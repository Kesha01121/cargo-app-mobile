import 'parcel.dart';
import 'status_change.dart';

/// Дэлгэрэнгүй дэлгэцэд хэрэгтэй бүхэн: ачаа ба түүний төлөвийн түүх.
class ParcelDetails {
  const ParcelDetails({required this.parcel, required this.history});

  final Parcel parcel;
  final List<StatusChange> history;
}
