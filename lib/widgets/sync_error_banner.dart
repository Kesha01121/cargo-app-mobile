import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';

class SyncErrorBanner extends StatelessWidget {
  const SyncErrorBanner(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    color: CargoColors.tape,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: Text(
      '$message. Хадгалсан жагсаалтыг харуулж байна.',
      style: const TextStyle(color: CargoColors.ink),
    ),
  );
}
