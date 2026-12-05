import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';

import 'blocs/auth/auth_bloc.dart';
import 'blocs/tasks/task_bloc.dart';
import 'blocs/visits/visit_bloc.dart';
import 'controllers/report_controller.dart';
import 'core/network/api_client.dart';
import 'core/network/idempotency_storage.dart';
import 'core/network/token_storage.dart';
import 'repositories/auth_repository.dart';
import 'repositories/representative_insights_repository.dart';
import 'repositories/task_repository.dart';
import 'repositories/visit_repository.dart';
import 'services/location_service.dart';
import 'theme/app_theme.dart';
import 'views/screens/login_screen.dart';
import 'views/screens/splash_screen.dart';

final _navigatorKey = GlobalKey<NavigatorState>();

void main() {
  runApp(const MedTrackApp());
}

class MedTrackApp extends StatelessWidget {
  const MedTrackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<TokenStorage>(create: (_) => TokenStorage()),
        RepositoryProvider<ApiClient>(
          create: (context) =>
              ApiClient(tokenStorage: context.read<TokenStorage>()),
        ),
        RepositoryProvider<AuthRepository>(
          create: (context) => AuthRepository(
            apiClient: context.read<ApiClient>(),
            tokenStorage: context.read<TokenStorage>(),
          ),
        ),
        RepositoryProvider<TaskRepository>(
          create: (context) =>
              TaskRepository(apiClient: context.read<ApiClient>()),
        ),
        RepositoryProvider<IdempotencyStorage>(
          create: (_) => IdempotencyStorage(),
        ),
        RepositoryProvider<VisitRepository>(
          create: (context) => VisitRepository(
            apiClient: context.read<ApiClient>(),
            idempotencyStorage: context.read<IdempotencyStorage>(),
          ),
        ),
        RepositoryProvider<LocationGateway>(
          create: (_) => GeolocatorLocationService(),
        ),
      ],
      child: ChangeNotifierProvider<ReportController>(
        create: (context) => ReportController(
          repository: RepresentativeInsightsRepository(
            apiClient: context.read<ApiClient>(),
          ),
        ),
        child: MultiBlocProvider(
          providers: [
            BlocProvider<AuthBloc>(
              create: (context) =>
                  AuthBloc(authGateway: context.read<AuthRepository>()),
            ),
            BlocProvider<TaskBloc>(
              create: (context) =>
                  TaskBloc(taskGateway: context.read<TaskRepository>()),
            ),
            BlocProvider<VisitBloc>(
              create: (context) => VisitBloc(
                visitGateway: context.read<VisitRepository>(),
                locationGateway: context.read<LocationGateway>(),
              )..add(ActiveVisitRequested()),
            ),
          ],
          child: BlocListener<AuthBloc, AuthState>(
            listenWhen: (previous, current) =>
                (current is AuthSessionExpired &&
                    previous is! AuthSessionExpired) ||
                current is AuthUnauthenticated,
            listener: (context, state) {
              context.read<ReportController>().clear();
              context.read<TaskBloc>().add(TaskListCleared());
              if (state is AuthSessionExpired) {
                _navigatorKey.currentState?.pushAndRemoveUntil(
                  MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              }
            },
            child: MaterialApp(
              navigatorKey: _navigatorKey,
              title: 'MedTrack Representative',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.lightTheme,
              home: const SplashScreen(),
            ),
          ),
        ),
      ),
    );
  }
}
