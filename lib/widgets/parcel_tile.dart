import 'package:material_ui/material_ui.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/parcel.dart';
import 'route_line.dart';

class ParcelTile extends StatelessWidget {
  const ParcelTile({super.key, required this.parcel, this.owner, this.onTap});

  final Parcel parcel;
  final String? owner;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Material(
      color: CargoColors.label,
      borderRadius: BorderRadius.circular(6),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      parcel.trackCode,
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(formatPrice(parcel.price)),
                ],
              ),
              Text(
                parcel.description,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (owner != null) Text(owner!, style: text.bodySmall),
              const SizedBox(height: 12),
              RouteLine(status: parcel.status),
              const SizedBox(height: 8),
              Text(parcel.status.label, style: text.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
