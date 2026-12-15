import 'package:flutter/material.dart';
import '../theme/theme.dart';

class CalistryMark extends StatelessWidget {
  const CalistryMark({super.key});
  @override
  Widget build(BuildContext context) => const FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        CustomPaint(size: Size(42, 44), painter: _Lever()),
        SizedBox(width: 8),
        Text('Calistry',
            style: TextStyle(
                fontFamily: 'Space Grotesk',
                fontWeight: FontWeight.w700,
                fontSize: 26,
                letterSpacing: -1,
                color: Color(0xffF5F7F6)))
      ]));
}

// Atleta suspendido en front lever.
class _Lever extends CustomPainter {
  const _Lever();
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = AppTheme.primary
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
        const Offset(10, 6), const Offset(31, 6), stroke..strokeWidth = 3);
    canvas.drawPath(
        Path()
          ..moveTo(18, 7)
          ..lineTo(10, 25)
          ..lineTo(37, 25)
          ..moveTo(12, 24)
          ..lineTo(25, 7),
        stroke..strokeWidth = 4);
    canvas.drawLine(
        const Offset(11, 25), const Offset(20, 25), stroke..strokeWidth = 7);
    canvas.drawCircle(
        const Offset(4, 24), 3.7, stroke..style = PaintingStyle.fill);
  }

  @override
  bool shouldRepaint(_Lever oldDelegate) => false;
}
