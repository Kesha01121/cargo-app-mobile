import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';

/// Урагддаг ачааны шошго: дээд хэсэг [child], тасархай зураасны доорх
/// тасалбар [stub]. Хажуу талд нь хагас дугуй ухлаастай.
class LabelCard extends StatelessWidget {
  const LabelCard({super.key, required this.child, required this.stub});

  final Widget child;
  final Widget stub;

  static const _notch = 10.0;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _paper(
          const BorderRadius.vertical(top: Radius.circular(6)),
          Padding(padding: const EdgeInsets.all(20), child: child),
        ),
        const SizedBox(
          height: _notch * 2,
          child: CustomPaint(painter: _TearLinePainter(_notch)),
        ),
        _paper(
          const BorderRadius.vertical(bottom: Radius.circular(6)),
          Padding(padding: const EdgeInsets.all(20), child: stub),
        ),
      ],
    );
  }

  Widget _paper(BorderRadius radius, Widget child) =>
      Material(color: CargoColors.label, borderRadius: radius, child: child);
}

/// Хоёр талын ухлаас ба голын тасархай зураас.
class _TearLinePainter extends CustomPainter {
  const _TearLinePainter(this.notch);

  final double notch;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    final paper = Path()..addRect(Offset.zero & size);
    final holes = Path()
      ..addOval(Rect.fromCircle(center: Offset(0, y), radius: notch))
      ..addOval(Rect.fromCircle(center: Offset(size.width, y), radius: notch));
    canvas.drawPath(
      Path.combine(PathOperation.difference, paper, holes),
      Paint()..color = CargoColors.label,
    );
    final dash = Paint()
      ..color = CargoColors.line
      ..strokeWidth = 1.5;
    for (var x = notch + 6; x < size.width - notch - 6; x += 10) {
      canvas.drawLine(Offset(x, y), Offset(x + 5, y), dash);
    }
  }

  @override
  bool shouldRepaint(_TearLinePainter old) => old.notch != notch;
}
