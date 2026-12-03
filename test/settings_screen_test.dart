import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medtrack_representative_app/views/screens/settings_screen.dart';

void main() {
  testWidgets('unsupported settings controls are clearly identified', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));

    expect(
      find.text('Notifications are not available in the Representative API.'),
      findsOneWidget,
    );
    expect(
      find.text('Permission is requested when starting a visit.'),
      findsOneWidget,
    );
    expect(
      find.text('UI only — theme switching is not implemented.'),
      findsOneWidget,
    );
    expect(
      find.text('Arabic localization is not implemented.'),
      findsOneWidget,
    );

    final darkModeSwitch = tester.widget<SwitchListTile>(
      find.widgetWithText(SwitchListTile, 'Dark Mode'),
    );
    expect(darkModeSwitch.value, isFalse);
    expect(darkModeSwitch.onChanged, isNull);
    final notificationsSwitch = tester.widget<SwitchListTile>(
      find.widgetWithText(SwitchListTile, 'Notifications'),
    );
    expect(notificationsSwitch.value, isFalse);
    expect(notificationsSwitch.onChanged, isNull);
    expect(
      find.widgetWithText(SwitchListTile, 'Location Services'),
      findsNothing,
    );
    expect(find.byType(DropdownButton<String>), findsNothing);
  });
}
