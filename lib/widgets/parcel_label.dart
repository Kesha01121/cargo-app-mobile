import 'package:material_ui/material_ui.dart';

import '../core/format.dart';
import '../models/parcel.dart';
import 'barcode.dart';
import 'label_card.dart';

class ParcelLabel extends StatelessWidget {
  const ParcelLabel({super.key, required this.parcel, this.owner});

  final Parcel parcel;
  final String? owner;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return LabelCard(
      stub: Barcode(parcel.trackCode),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(parcel.description, style: text.titleLarge),
          if (owner != null) Text(owner!),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _fact(text, 'Жин', formatWeight(parcel.weightGrams)),
              ),
              Expanded(child: _fact(text, 'Үнэ', formatPrice(parcel.price))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _fact(TextTheme text, String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label),
      Text(value, style: text.titleMedium),
    ],
  );
}
