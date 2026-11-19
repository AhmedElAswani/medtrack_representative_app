import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../widgets/app_card.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notificationsEnabled = true;
  bool _locationServicesEnabled = true;
  void _showAbout() {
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
                        value: _notificationsEnabled,
                        activeThumbColor: AppColors.primary,
                        onChanged: (value) =>
                            setState(() => _notificationsEnabled = value),
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        secondary: const Icon(
                          Icons.location_on_outlined,
                          color: AppColors.primary,
                        ),
                        title: const Text('Location Services'),
                        value: _locationServicesEnabled,
                        activeThumbColor: AppColors.primary,
                        onChanged: (value) =>
                            setState(() => _locationServicesEnabled = value),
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
                        onTap: _showAbout,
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
