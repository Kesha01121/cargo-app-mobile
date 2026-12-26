import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../models/parcel_status.dart';

class RouteFilter extends StatelessWidget {
  const RouteFilter({
    super.key,
    required this.countOf,
    required this.selected,
    required this.onTap,
  });

  final int Function(ParcelStatus) countOf;
  final ParcelStatus? selected;
  final void Function(ParcelStatus) onTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final stop in ParcelStatus.values)
          Expanded(child: _buildStop(stop)),
      ],
    );
  }

  Widget _buildStop(ParcelStatus stop) {
    final isSelected = stop == selected;
    return InkWell(
      onTap: () => onTap(stop),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                Row(
                  children: [
                    Expanded(child: _road(stop.index > 0)),
                    Expanded(child: _road(stop.next != null)),
                  ],
                ),
                CircleAvatar(
                  radius: 20,
                  backgroundColor: isSelected
                      ? CargoColors.tape
                      : CargoColors.ink,
                  foregroundColor: isSelected ? CargoColors.ink : Colors.white,
                  child: Text('${countOf(stop)}'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              stop.label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _road(bool visible) => Container(
    height: 3,
    color: visible ? CargoColors.line : Colors.transparent,
  );
}
