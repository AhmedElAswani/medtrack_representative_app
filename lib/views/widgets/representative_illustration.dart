import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';

class RepresentativeIllustration extends StatelessWidget {
  const RepresentativeIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 300,
      height: 270,
      child: CustomPaint(painter: _RepresentativeScenePainter()),
    );
  }
}

class RepresentativeAvatar extends StatelessWidget {
  const RepresentativeAvatar({super.key, this.size = 76});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RepresentativeAvatarPainter(),
        size: Size.square(size),
      ),
    );
  }
}

class _RepresentativeScenePainter extends CustomPainter {
  const _RepresentativeScenePainter();

  static const _skin = Color(0xFFF1B58F);
  static const _hair = Color(0xFF193D3A);
  static const _shirt = Color(0xFF13A979);
  static const _shirtShade = Color(0xFF078F5B);
  static const _tablet = Color(0xFF193D3A);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 300, size.height / 270);

    _drawBackdrop(canvas);
    _drawTrees(canvas);
    _drawMapCard(canvas);
    _drawRepresentative(canvas);

    canvas.restore();
  }

  void _drawBackdrop(Canvas canvas) {
    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFE4FAF1), Color(0xFFCCF3E4)],
      ).createShader(const Rect.fromLTWH(0, 0, 300, 270));
    canvas.drawOval(const Rect.fromLTWH(8, 8, 284, 252), paint);
    canvas.drawOval(
      const Rect.fromLTWH(30, 188, 240, 56),
      Paint()..color = const Color(0xFFB7EBD7).withValues(alpha: 0.7),
    );
  }

  void _drawTrees(Canvas canvas) {
    _drawTree(canvas, 38, 178, 0.82);
    _drawTree(canvas, 262, 170, 1);
  }

  void _drawTree(Canvas canvas, double x, double y, double scale) {
    final trunk = Paint()..color = const Color(0xFF77C99F);
    final leaves = Paint()..color = const Color(0xFF8CDBB9);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x - 3 * scale, y + 22 * scale, 6 * scale, 30 * scale),
        const Radius.circular(3),
      ),
      trunk,
    );
    canvas.drawCircle(Offset(x, y + 10 * scale), 15 * scale, leaves);
    canvas.drawCircle(
      Offset(x - 10 * scale, y + 17 * scale),
      10 * scale,
      Paint()..color = const Color(0xFFB1E9D1),
    );
    canvas.drawCircle(
      Offset(x + 10 * scale, y + 18 * scale),
      10 * scale,
      Paint()..color = const Color(0xFF72CFA4),
    );
  }

  void _drawMapCard(Canvas canvas) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(207, 27, 70, 91),
        const Radius.circular(14),
      ),
      Paint()..color = AppColors.white.withValues(alpha: 0.82),
    );
    final mapLine = Paint()
      ..color = const Color(0xFFA8DDC6)
      ..strokeWidth = 2;
    canvas.drawLine(const Offset(214, 55), const Offset(268, 55), mapLine);
    canvas.drawLine(const Offset(214, 82), const Offset(268, 82), mapLine);
    canvas.drawLine(const Offset(235, 34), const Offset(235, 111), mapLine);

    final pin = Path()
      ..moveTo(251, 91)
      ..cubicTo(245, 82, 239, 74, 239, 64)
      ..arcToPoint(
        const Offset(263, 64),
        radius: const Radius.circular(12),
        clockwise: false,
      )
      ..cubicTo(263, 74, 257, 82, 251, 91)
      ..close();
    canvas.drawPath(pin, Paint()..color = AppColors.primary);
    canvas.drawCircle(
      const Offset(251, 64),
      4,
      Paint()..color = AppColors.white,
    );
  }

  void _drawRepresentative(Canvas canvas) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(108, 214, 83, 47),
        const Radius.circular(12),
      ),
      Paint()..color = const Color(0xFF356D61),
    );

    final leftArm = Path()
      ..moveTo(116, 131)
      ..cubicTo(102, 139, 99, 161, 108, 180)
      ..lineTo(122, 176)
      ..lineTo(133, 144)
      ..close();
    canvas.drawPath(leftArm, Paint()..color = _skin);
    final rightArm = Path()
      ..moveTo(179, 132)
      ..cubicTo(193, 139, 196, 159, 188, 178)
      ..lineTo(174, 175)
      ..lineTo(164, 144)
      ..close();
    canvas.drawPath(rightArm, Paint()..color = _skin);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(137, 108, 27, 31),
        const Radius.circular(8),
      ),
      Paint()..color = _skin,
    );

    final shirt = Path()
      ..moveTo(132, 124)
      ..lineTo(116, 130)
      ..cubicTo(103, 134, 101, 146, 98, 164)
      ..lineTo(89, 222)
      ..cubicTo(119, 236, 181, 236, 211, 222)
      ..lineTo(202, 164)
      ..cubicTo(199, 146, 197, 134, 184, 130)
      ..lineTo(168, 124)
      ..lineTo(150, 143)
      ..close();
    canvas.drawPath(shirt, Paint()..color = _shirt);

    final sleeveShade = Paint()..color = _shirtShade;
    canvas.drawPath(
      Path()
        ..moveTo(116, 132)
        ..lineTo(100, 140)
        ..lineTo(97, 165)
        ..lineTo(116, 169)
        ..lineTo(126, 145)
        ..close(),
      sleeveShade,
    );
    canvas.drawPath(
      Path()
        ..moveTo(184, 132)
        ..lineTo(200, 140)
        ..lineTo(203, 165)
        ..lineTo(184, 169)
        ..lineTo(174, 145)
        ..close(),
      sleeveShade,
    );
    canvas.drawPath(
      Path()
        ..moveTo(139, 129)
        ..lineTo(150, 143)
        ..lineTo(161, 129)
        ..lineTo(157, 151)
        ..lineTo(143, 151)
        ..close(),
      Paint()..color = const Color(0xFFDBF5E9),
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(117, 158, 70, 58),
        const Radius.circular(7),
      ),
      Paint()..color = _tablet,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(122, 163, 60, 47),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFFE6F7F0),
    );
    canvas.drawLine(
      const Offset(128, 173),
      const Offset(175, 173),
      Paint()
        ..color = const Color(0xFF9BDCC1)
        ..strokeWidth = 3,
    );
    canvas.drawCircle(const Offset(116, 184), 8, Paint()..color = _skin);
    canvas.drawCircle(const Offset(188, 184), 8, Paint()..color = _skin);

    canvas.drawCircle(const Offset(150, 84), 29, Paint()..color = _skin);
    canvas.drawCircle(const Offset(121, 86), 5, Paint()..color = _skin);
    canvas.drawCircle(const Offset(179, 86), 5, Paint()..color = _skin);

    final hair = Path()
      ..moveTo(121, 83)
      ..cubicTo(119, 65, 130, 53, 146, 52)
      ..cubicTo(164, 49, 179, 62, 179, 79)
      ..lineTo(173, 86)
      ..cubicTo(166, 78, 159, 75, 151, 75)
      ..cubicTo(140, 75, 133, 80, 126, 89)
      ..close();
    canvas.drawPath(hair, Paint()..color = _hair);
    canvas.drawCircle(const Offset(141, 86), 2, Paint()..color = _hair);
    canvas.drawCircle(const Offset(159, 86), 2, Paint()..color = _hair);
    canvas.drawLine(
      const Offset(143, 100),
      const Offset(157, 100),
      Paint()
        ..color = const Color(0xFFB86453)
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant _RepresentativeScenePainter oldDelegate) =>
      false;
}

class _RepresentativeAvatarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);

    canvas.drawCircle(
      const Offset(50, 50),
      50,
      Paint()..color = AppColors.lightGreen,
    );
    canvas.drawOval(
      const Rect.fromLTWH(20, 57, 60, 53),
      Paint()..color = const Color(0xFF13A979),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(43, 48, 14, 19),
        const Radius.circular(5),
      ),
      Paint()..color = const Color(0xFFF1B58F),
    );
    canvas.drawOval(
      const Rect.fromLTWH(29, 17, 42, 48),
      Paint()..color = const Color(0xFFF1B58F),
    );

    final hair = Path()
      ..moveTo(29, 42)
      ..cubicTo(28, 20, 41, 10, 55, 12)
      ..cubicTo(70, 13, 76, 26, 71, 42)
      ..lineTo(65, 37)
      ..cubicTo(54, 29, 42, 31, 33, 42)
      ..close();
    canvas.drawPath(hair, Paint()..color = const Color(0xFF193D3A));
    canvas.drawCircle(
      const Offset(42, 42),
      1.8,
      Paint()..color = const Color(0xFF193D3A),
    );
    canvas.drawCircle(
      const Offset(58, 42),
      1.8,
      Paint()..color = const Color(0xFF193D3A),
    );
    canvas.drawLine(
      const Offset(44, 53),
      const Offset(56, 53),
      Paint()
        ..color = const Color(0xFFB86453)
        ..strokeWidth = 1.8,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RepresentativeAvatarPainter oldDelegate) =>
      false;
}
