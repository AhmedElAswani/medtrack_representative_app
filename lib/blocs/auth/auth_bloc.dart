import 'package:flutter_bloc/flutter_bloc.dart';

import '../../models/user_model.dart';
import '../../repositories/auth_repository.dart';

sealed class AuthEvent {}

final class LoginRequested extends AuthEvent {
  LoginRequested({required this.email, required this.password});

  final String email;
  final String password;
}

final class LogoutRequested extends AuthEvent {}

final class RestoreSessionRequested extends AuthEvent {}

final class SessionExpiredRequested extends AuthEvent {}

sealed class AuthState {}

final class AuthInitial extends AuthState {}

final class AuthLoading extends AuthState {}

final class AuthAuthenticated extends AuthState {
  AuthAuthenticated(this.user);

  final UserModel user;
}

final class AuthUnauthenticated extends AuthState {}

final class AuthSessionExpired extends AuthState {}

final class AuthFailure extends AuthState {
  AuthFailure(this.message);

  final String message;
}

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({required this.authGateway}) : super(AuthInitial()) {
    if (authGateway is SessionExpirationAwareAuthGateway) {
      (authGateway as SessionExpirationAwareAuthGateway)
          .setSessionExpiredHandler(() => add(SessionExpiredRequested()));
    }
    on<LoginRequested>(_onLoginRequested);
    on<LogoutRequested>(_onLogoutRequested);
    on<RestoreSessionRequested>(_onRestoreSessionRequested);
    on<SessionExpiredRequested>((event, emit) => emit(AuthSessionExpired()));
  }

  final AuthGateway authGateway;

  Future<void> _onLoginRequested(
    LoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      final user = await authGateway.login(
        email: event.email,
        password: event.password,
      );
      emit(AuthAuthenticated(user));
    } on AuthException catch (error) {
      emit(AuthFailure(error.message));
    }
  }

  Future<void> _onLogoutRequested(
    LogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      await authGateway.logout();
      emit(AuthUnauthenticated());
    } on AuthException catch (error) {
      emit(AuthFailure(error.message));
    }
  }

  Future<void> _onRestoreSessionRequested(
    RestoreSessionRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      final user = await authGateway.restoreSession();
      if (user == null) {
        emit(AuthUnauthenticated());
      } else {
        emit(AuthAuthenticated(user));
      }
    } catch (_) {
      emit(AuthFailure('Could not restore your session. Sign in again.'));
    }
  }
}
