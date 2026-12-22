import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';

/// Ачааны анхааруулах тууз: бэх, улбар шар ташуу судал.
class TapeStripe extends StatelessWidget {
  const TapeStripe({super.key});

  @override
  Widget build(BuildContext context) => const ClipRect(
    child: CustomPaint(
      size: Size(double.infinity, 12),
      painter: _TapePainter(),
    ),
  );
}

class _TapePainter extends CustomPainter {
  const _TapePainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = CargoColors.tape);
    final ink = Paint()..color = CargoColors.ink;
    final h = size.height;
    for (var x = -h; x < size.width; x += 28) {
      canvas.drawPath(
        Path()..addPolygon([
          Offset(x, h),
          Offset(x + h, 0),
          Offset(x + h + 14, 0),
          Offset(x + 14, h),
        ], true),
        ink,
      );
    }
  }

  @override
  bool shouldRepaint(_TapePainter old) => false;
}
