import 'package:flutter/material.dart';

/// Widget vectoriel affichant le logo officiel Google aux 4 couleurs
class GoogleLogo extends StatelessWidget {
  final double size;

  const GoogleLogo({super.key, this.size = 20});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _GoogleLogoPainter(),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final Offset center = Offset(w / 2, h / 2);
    final double radius = w / 2;

    final Paint bluePaint = Paint()..color = const Color(0xFF4285F4);
    final Paint redPaint = Paint()..color = const Color(0xFFEA4335);
    final Paint yellowPaint = Paint()..color = const Color(0xFFFBBC05);
    final Paint greenPaint = Paint()..color = const Color(0xFF34A853);

    final Path redPath = Path()
      ..moveTo(center.dx, center.dy)
      ..lineTo(center.dx - radius * 0.75, center.dy - radius * 0.75)
      ..arcTo(
        Rect.fromCircle(center: center, radius: radius),
        -2.356, // -135 deg
        1.57,  // 90 deg
        false,
      )
      ..close();
    canvas.drawPath(redPath, redPaint);

    final Path yellowPath = Path()
      ..moveTo(center.dx, center.dy)
      ..lineTo(center.dx - radius, center.dy)
      ..arcTo(
        Rect.fromCircle(center: center, radius: radius),
        3.14159, // 180 deg
        -0.785, // -45 deg
        false,
      )
      ..close();
    canvas.drawPath(yellowPath, yellowPaint);

    final Path greenPath = Path()
      ..moveTo(center.dx, center.dy)
      ..lineTo(center.dx - radius * 0.75, center.dy + radius * 0.75)
      ..arcTo(
        Rect.fromCircle(center: center, radius: radius),
        0.785, // 45 deg
        1.57, // 90 deg
        false,
      )
      ..close();
    canvas.drawPath(greenPath, greenPaint);

    final Path bluePath = Path()
      ..moveTo(center.dx, center.dy)
      ..lineTo(center.dx + radius, center.dy)
      ..arcTo(
        Rect.fromCircle(center: center, radius: radius),
        0,
        0.785,
        false,
      )
      ..close();
    canvas.drawPath(bluePath, bluePaint);

    // Découpe centrale blanche pour former le "G"
    final Paint cutoutPaint = Paint()..color = Colors.white;
    canvas.drawCircle(center, radius * 0.55, cutoutPaint);

    // Barre horizontale du "G"
    final Rect barRect = Rect.fromLTWH(
      center.dx - radius * 0.1,
      center.dy - radius * 0.22,
      radius * 1.1,
      radius * 0.44,
    );
    canvas.drawRect(barRect, bluePaint);

    // Petit angle droit supérieur pour fermer la découpe du G
    final Path clearTop = Path()
      ..moveTo(center.dx, center.dy - radius * 0.22)
      ..lineTo(center.dx + radius * 0.9, center.dy - radius * 0.22)
      ..lineTo(center.dx + radius * 0.9, center.dy - radius * 0.9)
      ..lineTo(center.dx, center.dy - radius * 0.9)
      ..close();
    canvas.drawPath(clearTop, cutoutPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

