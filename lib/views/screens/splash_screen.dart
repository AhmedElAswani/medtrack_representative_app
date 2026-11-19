import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../widgets/medtrack_logo.dart';
import 'onboarding_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _navigationTimer;

  @override
  void initState() {
    super.initState();
    _navigationTimer = Timer(const Duration(seconds: 2), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const OnboardingScreen()),
      );
    });
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0.48, 1],
            colors: [AppColors.white, AppColors.lightGreen],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(),
              const MedTrackLogo(markSize: 72, titleSize: 28),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.only(bottom: 24),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildPageDot(isSelected: true),
                    const SizedBox(width: 6),
                    _buildPageDot(),
                    const SizedBox(width: 6),
                    _buildPageDot(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPageDot({bool isSelected = false}) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: isSelected ? 16 : 5,
      height: 5,
      decoration: BoxDecoration(
        color: isSelected ? AppColors.primary : AppColors.white,
        borderRadius: BorderRadius.circular(5),
      ),
    );
  }
}
