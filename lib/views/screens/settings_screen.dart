import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../widgets/app_card.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _showAbout(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'MedTrack Representative',
      applicationVersion: '1.0.0',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      SwitchListTile(
                        secondary: const Icon(
                          Icons.notifications_none,
                          color: AppColors.primary,
                        ),
                        title: const Text('Notifications'),
                        subtitle: const Text(
                          'Notifications are not available in the Representative API.',
                        ),
                        value: false,
                        activeThumbColor: AppColors.primary,
                        onChanged: null,
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(
                          Icons.location_on_outlined,
                          color: AppColors.primary,
                        ),
                        title: const Text('Location Services'),
                        subtitle: const Text(
                          'Permission is requested when starting a visit.',
                        ),
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        secondary: const Icon(
                          Icons.dark_mode_outlined,
                          color: AppColors.primary,
                        ),
                        title: const Text('Dark Mode'),
                        subtitle: const Text(
                          'UI only — theme switching is not implemented.',
                        ),
                        value: false,
                        activeThumbColor: AppColors.primary,
                        onChanged: null,
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(
                          Icons.language,
                          color: AppColors.primary,
                        ),
                        title: const Text('Language'),
                        subtitle: const Text(
                          'Arabic localization is not implemented.',
                        ),
                        trailing: const Text('English'),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(
                          Icons.info_outline,
                          color: AppColors.primary,
                        ),
                        title: const Text('About App'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _showAbout(context),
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
}
