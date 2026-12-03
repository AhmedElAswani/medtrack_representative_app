import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/auth/auth_bloc.dart';
import '../../controllers/report_controller.dart';
import '../../theme/app_colors.dart';
import '../widgets/medtrack_logo.dart';
import 'home_dashboard_screen.dart';
import 'login_screen.dart';
import 'onboarding_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    context.read<AuthBloc>().add(RestoreSessionRequested());
  }

  void _handleAuthState(BuildContext context, AuthState state) {
    final Widget destination;
    if (state is AuthAuthenticated) {
      destination = HomeDashboardScreen(
        user: state.user,
        reportController: context.read<ReportController>(),
      );
    } else if (state is AuthUnauthenticated) {
      destination = const OnboardingScreen();
    } else {
      destination = const LoginScreen();
    }

    Navigator.of(context)
        .pushReplacement(MaterialPageRoute<void>(builder: (_) => destination));
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (_, state) =>
          state is AuthAuthenticated ||
          state is AuthUnauthenticated ||
          state is AuthSessionExpired ||
          state is AuthFailure,
      listener: (context, state) => _handleAuthState(context, state),
      child: Scaffold(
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
