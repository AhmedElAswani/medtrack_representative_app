import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';

class MapPreview extends StatelessWidget {
  const MapPreview({
    super.key,
    required this.height,
    this.showAccuracyCircle = false,
    this.distanceLabel,
  });

  final double height;
  final bool showAccuracyCircle;
  final String? distanceLabel;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(size: Size.infinite, painter: _MapPainter()),
            if (showAccuracyCircle)
              Container(
                width: height * 0.72,
                height: height * 0.72,
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.secondary.withValues(alpha: 0.5),
                    width: 1.5,
                  ),
                ),
              ),
            const Icon(Icons.location_on, color: AppColors.primary, size: 38),
            if (showAccuracyCircle)
              Positioned(
                right: 24,
                top: 24,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    distanceLabel ?? '100 m',
                    style: const TextStyle(
                      color: AppColors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(const Color(0xFFE8ECEA), BlendMode.src);

    final blockPaint = Paint()..color = const Color(0xFFD8EBDD);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * 0.04,
          size.height * 0.08,
          size.width * 0.2,
          size.height * 0.23,
        ),
        const Radius.circular(8),
      ),
      blockPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * 0.71,
          size.height * 0.62,
          size.width * 0.22,
          size.height * 0.25,
        ),
        const Radius.circular(8),
      ),
      blockPaint,
    );

    final roadPaint = Paint()
      ..color = AppColors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18
      ..strokeCap = StrokeCap.round;
    final thinRoadPaint = Paint()
      ..color = AppColors.white.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;

    final mainRoad = Path()
      ..moveTo(size.width * 0.1, size.height * 0.85)
      ..lineTo(size.width * 0.42, size.height * 0.52)
      ..lineTo(size.width * 0.92, size.height * 0.18);
    canvas.drawPath(mainRoad, roadPaint);

    final crossRoad = Path()
      ..moveTo(size.width * 0.2, size.height * 0.05)
      ..lineTo(size.width * 0.55, size.height * 0.45)
      ..lineTo(size.width * 0.82, size.height * 0.95);
    canvas.drawPath(crossRoad, roadPaint);

    final sideRoads = Path()
      ..moveTo(size.width * 0.05, size.height * 0.42)
      ..lineTo(size.width * 0.95, size.height * 0.58)
      ..moveTo(size.width * 0.36, size.height * 0.02)
      ..lineTo(size.width * 0.12, size.height * 0.98);
    canvas.drawPath(sideRoads, thinRoadPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
