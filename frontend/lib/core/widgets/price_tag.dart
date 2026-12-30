import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/format.dart';

/// Label harga berbentuk tag (ujung kiri lancip dengan lubang).
class PriceTag extends StatelessWidget {
  const PriceTag(this.price, {super.key, this.large = false});

  final int price;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const _TagPainter(),
      child: Padding(
        padding: large
            ? const EdgeInsets.fromLTRB(20, 6, 10, 6)
            : const EdgeInsets.fromLTRB(20, 4, 10, 4),
        child: Text(
          formatRupiah(price),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: Colors.white,
            fontSize: large ? 20 : 13,
            height: 1.3,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _TagPainter extends CustomPainter {
  const _TagPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const tip = 11.0;
    const radius = Radius.circular(5);
    final path = Path()
      ..moveTo(0, size.height / 2)
      ..lineTo(tip, 0)
      ..lineTo(size.width - radius.x, 0)
      ..arcToPoint(Offset(size.width, radius.y), radius: radius)
      ..lineTo(size.width, size.height - radius.y)
      ..arcToPoint(Offset(size.width - radius.x, size.height), radius: radius)
      ..lineTo(tip, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = AppTheme.primary);
    canvas.drawCircle(
      Offset(11, size.height / 2),
      2.5,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _TagPainter oldDelegate) => false;
}
