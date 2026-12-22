import 'package:material_ui/material_ui.dart';

import '../core/code39.dart';
import '../core/theme.dart';

/// Уншуулж болох Code 39 баркод, доор нь бичвэр.
class Barcode extends StatelessWidget {
  const Barcode(this.text, {super.key, this.height = 56});

  final String text;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CustomPaint(
          size: Size(double.infinity, height),
          painter: _BarcodePainter(code39Bars(text)),
        ),
        const SizedBox(height: 4),
        Text(text, style: const TextStyle(letterSpacing: 4)),
      ],
    );
  }
}

class _BarcodePainter extends CustomPainter {
  _BarcodePainter(this.bars);

  final List<int> bars;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / bars.fold(0, (sum, bar) => sum + bar);
    final paint = Paint()
      ..color = CargoColors.ink
      ..isAntiAlias = false;
    var x = 0.0;
    for (var i = 0; i < bars.length; i++) {
      final width = bars[i] * unit;
      if (i.isEven) {
        canvas.drawRect(Rect.fromLTWH(x, 0, width, size.height), paint);
      }
      x += width;
    }
  }

  @override
  bool shouldRepaint(_BarcodePainter old) => old.bars != bars;
}
