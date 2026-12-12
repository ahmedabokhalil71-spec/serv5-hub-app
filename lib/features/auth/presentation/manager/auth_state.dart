import '../../domain/entities/current_user.dart';

sealed class AuthState {
  const AuthState();
}

final class AuthInitial extends AuthState {
  const AuthInitial();
}

final class AuthSubmitting extends AuthState {
  const AuthSubmitting();
}

final class AuthUserLoading extends AuthState {
  const AuthUserLoading();
}

final class AuthUserLoaded extends AuthState {
  const AuthUserLoaded(this.user);

  final CurrentUser user;
}

final class AuthFailure extends AuthState {
  const AuthFailure(this.message);

  final String message;
}

final class AuthSignInFailure extends AuthFailure {
  const AuthSignInFailure(super.message);
}

final class AuthUserFailure extends AuthFailure {
  const AuthUserFailure(super.message, {this.user});

  final CurrentUser? user;
}

final class AuthLoggingOut extends AuthState {
  const AuthLoggingOut({this.user});

  final CurrentUser? user;
}

final class AuthLoggedOut extends AuthState {
  const AuthLoggedOut();
}

final class AuthLogoutFailure extends AuthFailure {
  const AuthLogoutFailure(super.message);
}

CurrentUser? userFromAuthState(AuthState state) => switch (state) {
  AuthUserLoaded(:final CurrentUser user) => user,
  AuthUserFailure(:final CurrentUser? user) => user,
  AuthLoggingOut(:final CurrentUser? user) => user,
  _ => null,
};
