import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';

class MedTrackLogo extends StatelessWidget {
  const MedTrackLogo({super.key, this.markSize = 64, this.titleSize = 26});

  final double markSize;
  final double titleSize;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: markSize,
          height: markSize,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(Icons.add, size: markSize, color: AppColors.primary),
              Positioned(
                top: markSize * 0.04,
                right: markSize * 0.05,
                child: Icon(
                  Icons.eco,
                  size: markSize * 0.38,
                  color: AppColors.secondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'MedTrack',
          style: TextStyle(
            color: AppColors.darkGreen,
            fontSize: titleSize,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 2),
        const Text(
          'Manage. Monitor. Grow.',
          style: TextStyle(
            color: AppColors.secondaryText,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
