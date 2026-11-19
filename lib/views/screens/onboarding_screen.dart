import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../widgets/primary_button.dart';
import 'login_screen.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  void _openLogin(BuildContext context) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => _openLogin(context),
                      child: const Text('Skip'),
                    ),
                  ),
                  Expanded(child: Center(child: _buildIllustration())),
                  Text(
                    'Track Your Visits',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontSize: 22),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Stay on track with your daily tasks and visits.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _OnboardingDot(selected: true),
                      SizedBox(width: 6),
                      _OnboardingDot(),
                      SizedBox(width: 6),
                      _OnboardingDot(),
                    ],
                  ),
                  const SizedBox(height: 22),
                  PrimaryButton(
                    label: 'Next',
                    onPressed: () => _openLogin(context),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIllustration() {
    return SizedBox(
      width: 270,
      height: 270,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 230,
            height: 230,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [AppColors.lightGreen, Color(0xFFE7FBF4)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          Positioned(
            right: 28,
            top: 35,
            child: Container(
              width: 66,
              height: 66,
              decoration: BoxDecoration(
                color: AppColors.white.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.location_on,
                color: AppColors.secondary,
                size: 40,
              ),
            ),
          ),
          const Positioned(
            left: 52,
            bottom: 52,
            child: Icon(Icons.person, color: AppColors.darkGreen, size: 160),
          ),
          Positioned(
            left: 35,
            top: 60,
            child: Icon(
              Icons.add_location_alt,
              color: AppColors.primary.withValues(alpha: 0.65),
              size: 30,
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingDot extends StatelessWidget {
  const _OnboardingDot({this.selected = false});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: selected ? 16 : 5,
      height: 5,
      decoration: BoxDecoration(
        color: selected ? AppColors.primary : AppColors.lightGreen,
        borderRadius: BorderRadius.circular(5),
      ),
    );
  }
}
