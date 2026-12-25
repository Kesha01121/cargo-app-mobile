import 'package:material_ui/material_ui.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/parcel_status.dart';
import '../models/status_change.dart';

/// Жагсаалтын жижиг маршрут: 5 зогсоол, ирсэн хүртэл нь улбар шар.
class RouteLine extends StatelessWidget {
  const RouteLine({super.key, required this.status});

  final ParcelStatus status;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final stop in ParcelStatus.values) ...[
          if (stop.index > 0)
            Expanded(child: Container(height: 3, color: _color(stop, status))),
          Container(
            width: stop == status ? 14 : 8,
            height: stop == status ? 14 : 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _color(stop, status),
            ),
          ),
        ],
      ],
    );
  }
}

/// Дэлгэрэнгүй маршрут: зогсоол бүрийн нэр, тэнд ирсэн огноо.
class RouteMap extends StatelessWidget {
  const RouteMap({super.key, required this.status, required this.history});

  final ParcelStatus status;
  final List<StatusChange> history;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [for (final stop in ParcelStatus.values) _buildStop(stop)],
    );
  }

  Widget _buildStop(ParcelStatus stop) {
    final isCurrent = stop == status;
    final isReached = stop.index <= status.index;
    final dates = [
      for (final change in history)
        if (change.status == stop) formatDate(change.changedAt),
    ];
    return SizedBox(
      height: 64,
      child: Row(
        children: [
          SizedBox(
            width: 40,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Зогсоолын дээд, доод талын зам.
                Column(
                  children: [
                    Expanded(child: _road(stop.index > 0, stop)),
                    Expanded(child: _road(stop.next != null, stop.next)),
                  ],
                ),
                CircleAvatar(
                  radius: isCurrent ? 18 : 8,
                  backgroundColor: _color(stop, status),
                  child: isCurrent
                      ? const Icon(
                          Icons.local_shipping,
                          size: 20,
                          color: Colors.white,
                        )
                      : null,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              stop.label,
              style: TextStyle(
                fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                color: isReached ? CargoColors.ink : Colors.black54,
              ),
            ),
          ),
          Text(dates.join()),
        ],
      ),
    );
  }

  Widget _road(bool visible, ParcelStatus? to) => Container(
    width: 4,
    color: visible ? _color(to!, status) : Colors.transparent,
  );
}

Color _color(ParcelStatus stop, ParcelStatus current) =>
    stop.index <= current.index ? CargoColors.tape : CargoColors.line;
