import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/tasks/task_bloc.dart';
import '../../controllers/report_controller.dart';
import '../../models/user_model.dart';
import '../../theme/app_colors.dart';
import '../widgets/app_card.dart';
import '../widgets/representative_illustration.dart';
import 'login_screen.dart';
import 'performance_dashboard_screen.dart';
import 'settings_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.user,
    required this.reportController,
  });

  final UserModel user;
  final ReportController reportController;

  void _openPersonalInformation(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Personal Information'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDetail('Name', user.name),
            const SizedBox(height: 14),
            _buildDetail('Email address', user.email),
            const SizedBox(height: 14),
            _buildDetail('Role', user.displayRole),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _openPerformance(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            PerformanceDashboardScreen(reportController: reportController),
      ),
    );
  }

  void _openSettings(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen()));
  }

  void _logout(BuildContext context) {
    reportController.clear();
    context.read<TaskBloc>().add(TaskListCleared());
    context.read<AuthBloc>().add(LogoutRequested());
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  void _openHelp(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Help & Support'),
        content: const Text('Contact your manager for assistance.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                AppCard(
                  child: Column(
                    children: [
                      const RepresentativeAvatar(),
                      const SizedBox(height: 12),
                      Text(
                        user.name,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user.displayRole,
                        style: const TextStyle(color: AppColors.secondaryText),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      _buildProfileAction(
                        icon: Icons.person_outline,
                        label: 'Personal Information',
                        onTap: () => _openPersonalInformation(context),
                      ),
                      const Divider(height: 1),
                      _buildProfileAction(
                        icon: Icons.bar_chart_outlined,
                        label: 'Performance',
                        onTap: () => _openPerformance(context),
                      ),
                      const Divider(height: 1),
                      _buildProfileAction(
                        icon: Icons.settings_outlined,
                        label: 'Settings',
                        onTap: () => _openSettings(context),
                      ),
                      const Divider(height: 1),
                      _buildProfileAction(
                        icon: Icons.help_outline,
                        label: 'Help & Support',
                        onTap: () => _openHelp(context),
                      ),
                      const Divider(height: 1),
                      _buildProfileAction(
                        icon: Icons.logout,
                        label: 'Log Out',
                        onTap: () => _logout(context),
                      ),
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

  ListTile _buildProfileAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primary),
      title: Text(label),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }

  Widget _buildDetail(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: AppColors.secondaryText)),
        const SizedBox(height: 3),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
      ],
    );
  }
}
