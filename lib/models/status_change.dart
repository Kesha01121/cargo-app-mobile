import 'parcel_status.dart';

/// Түүхийн нэг мөр: ачаа [status] төлөвт [changedAt]-д орсон.
class StatusChange {
  const StatusChange({required this.status, required this.changedAt});

  factory StatusChange.fromMap(Map<String, Object?> map) => StatusChange(
    status: ParcelStatus.values.byName(map['status'] as String),
    changedAt: DateTime.parse(map['changed_at'] as String),
  );

  final ParcelStatus status;
  final DateTime changedAt;
}
