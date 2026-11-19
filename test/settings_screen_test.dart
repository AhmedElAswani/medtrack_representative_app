import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medtrack_representative_app/views/screens/settings_screen.dart';

void main() {
  testWidgets('unsupported theme and Arabic options are clearly identified', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));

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
    expect(find.byType(DropdownButton<String>), findsNothing);
  });
}
