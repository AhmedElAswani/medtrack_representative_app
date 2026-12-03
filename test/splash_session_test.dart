import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medtrack_representative_app/blocs/auth/auth_bloc.dart';
import 'package:medtrack_representative_app/models/user_model.dart';
import 'package:medtrack_representative_app/repositories/auth_repository.dart';
import 'package:medtrack_representative_app/views/screens/onboarding_screen.dart';
import 'package:medtrack_representative_app/views/screens/splash_screen.dart';

void main() {
  testWidgets('splash waits for session restoration to finish', (tester) async {
    final restoration = Completer<UserModel?>();
    final authBloc = AuthBloc(
      authGateway: _DelayedRestoreGateway(restoration.future),
    );
    await tester.pumpWidget(
      BlocProvider<AuthBloc>(
        create: (_) => authBloc,
        child: const MaterialApp(home: SplashScreen()),
      ),
    );

    await tester.pump(const Duration(seconds: 3));
    expect(find.byType(SplashScreen), findsOneWidget);

    restoration.complete(null);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();

    expect(find.byType(OnboardingScreen), findsOneWidget);
  });
}

class _DelayedRestoreGateway implements AuthGateway {
  _DelayedRestoreGateway(this.restoration);

  final Future<UserModel?> restoration;

  @override
  Future<UserModel> login({required String email, required String password}) {
    throw UnimplementedError();
  }

  @override
  Future<void> logout() async {}

  @override
  Future<UserModel?> restoreSession() => restoration;
}
