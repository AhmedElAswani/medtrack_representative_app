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
  bool _taskRemindersEnabled = true;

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
                Text(
                  'Notifications',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: const Text('Push notifications'),
                        subtitle: const Text('Receive app notifications'),
                        value: _notificationsEnabled,
                        activeThumbColor: AppColors.primary,
                        onChanged: (value) =>
                            setState(() => _notificationsEnabled = value),
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        title: const Text('Task reminders'),
                        subtitle: const Text(
                          'Get reminders for scheduled tasks',
                        ),
                        value: _taskRemindersEnabled,
                        activeThumbColor: AppColors.primary,
                        onChanged: (value) =>
                            setState(() => _taskRemindersEnabled = value),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text('About', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 10),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: const ListTile(
                    leading: Icon(Icons.info_outline, color: AppColors.primary),
                    title: Text('MedTrack Representative'),
                    subtitle: Text('Version 1.0.0'),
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
