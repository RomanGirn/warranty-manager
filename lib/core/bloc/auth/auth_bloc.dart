import 'package:flutter_bloc/flutter_bloc.dart';
import '../../l10n/app_localizations.dart';
import '../../models/user_profile.dart';
import '../../repositories/auth_repository.dart';
import '../../repositories/user_profile_repository.dart';
import '../../services/local_storage_service.dart';
import '../../utils/app_formatters.dart';

// --- Події авторизації (Auth Events) ---
abstract class AuthEvent {
  const AuthEvent();
}

class AuthCheckRequested extends AuthEvent {
  const AuthCheckRequested();
}

class AuthLoginSubmitted extends AuthEvent {
  final String email;
  final String password;
  final bool rememberMe;

  const AuthLoginSubmitted({
    required this.email,
    required this.password,
    this.rememberMe = true,
  });
}

class AuthRegisterSubmitted extends AuthEvent {
  final String firstName;
  final String lastName;
  final String email;
  final String phone;
  final String password;

  const AuthRegisterSubmitted({
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
    required this.password,
  });
}

class AuthGoogleSignInSubmitted extends AuthEvent {
  const AuthGoogleSignInSubmitted();
}

class AuthPasswordResetSubmitted extends AuthEvent {
  final String email;
  const AuthPasswordResetSubmitted({required this.email});
}

class AuthLogoutSubmitted extends AuthEvent {
  const AuthLogoutSubmitted();
}

class AuthDeleteAccountSubmitted extends AuthEvent {
  const AuthDeleteAccountSubmitted();
}

// --- Стани авторизації (Auth States) ---
abstract class AuthState {
  const AuthState();
}

class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthLoading extends AuthState {
  const AuthLoading();
}

class AuthAuthenticated extends AuthState {
  final String email;
  final String displayName;

  const AuthAuthenticated({
    required this.email,
    required this.displayName,
  });
}

class AuthUnauthenticated extends AuthState {
  final String savedEmail;
  final bool rememberMe;

  const AuthUnauthenticated({
    this.savedEmail = '',
    this.rememberMe = true,
  });
}

class AuthPasswordResetSuccess extends AuthState {
  final String email;
  const AuthPasswordResetSuccess(this.email);
}

class AuthFailure extends AuthState {
  final String message;
  const AuthFailure(this.message);
}

// --- BLoC для реєстрації та логіну користувача ---
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository _authRepository;
  final UserProfileRepository _profileRepository;
  final LocalStorageService _storage;

  AuthBloc({
    AuthRepository? authRepository,
    UserProfileRepository? profileRepository,
    LocalStorageService? storage,
  })  : _authRepository = authRepository ?? AuthRepository.instance,
        _profileRepository =
            profileRepository ?? FirestoreUserProfileRepository(),
        _storage = storage ?? LocalStorageService.instance,
        super(const AuthInitial()) {
    on<AuthCheckRequested>(_onAuthCheckRequested);
    on<AuthLoginSubmitted>(_onLoginSubmitted);
    on<AuthRegisterSubmitted>(_onRegisterSubmitted);
    on<AuthGoogleSignInSubmitted>(_onGoogleSignInSubmitted);
    on<AuthPasswordResetSubmitted>(_onPasswordResetSubmitted);
    on<AuthLogoutSubmitted>(_onLogoutSubmitted);
    on<AuthDeleteAccountSubmitted>(_onDeleteAccountSubmitted);
  }

  Future<void> _onAuthCheckRequested(
    AuthCheckRequested event,
    Emitter<AuthState> emit,
  ) async {
    final user = _authRepository.currentUser;
    if (user != null) {
      emit(AuthAuthenticated(
        email: user.email ?? '',
        displayName: user.displayName ?? AppLocalizations.tr('common.user_default'),
      ));
    } else {
      emit(AuthUnauthenticated(
        savedEmail: _storage.getSavedEmail(),
        rememberMe: _storage.getRememberMe(),
      ));
    }
  }

  Future<void> _onLoginSubmitted(
    AuthLoginSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      await _storage.setRememberMe(event.rememberMe);
      if (event.rememberMe) {
        await _storage.setSavedEmail(event.email.trim());
      } else {
        await _storage.setSavedEmail('');
      }

      final credential = await _authRepository.signIn(
        email: event.email,
        password: event.password,
      );
      emit(AuthAuthenticated(
        email: credential.user?.email ?? event.email,
        displayName: credential.user?.displayName ?? AppLocalizations.tr('common.user_default'),
      ));
    } catch (e) {
      emit(AuthFailure(e.toString()));
    }
  }

  Future<void> _onRegisterSubmitted(
    AuthRegisterSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final fullName = '${event.firstName.trim()} ${event.lastName.trim()}'.trim();
      final credential = await _authRepository.signUp(
        email: event.email,
        password: event.password,
        fullName: fullName,
      );

      await _storage.setFirstName(event.firstName.trim());
      await _storage.setLastName(event.lastName.trim());
      await _storage.setPhone('+380 ${event.phone.trim()}');
      await _storage.setSavedEmail(event.email.trim());

      final uid = credential.user?.uid;
      if (uid != null) {
        final dateStr = AppFormatters.today();
        try {
          await _profileRepository.saveProfile(
            UserProfileModel(
              uid: uid,
              firstName: event.firstName.trim(),
              lastName: event.lastName.trim(),
              email: event.email.trim(),
              phone: '+380 ${event.phone.trim()}',
              registrationDate: dateStr,
            ),
            isNew: true,
          );
        } catch (_) {}
      }

      emit(AuthAuthenticated(
        email: credential.user?.email ?? event.email,
        displayName: fullName,
      ));
    } catch (e) {
      emit(AuthFailure(e.toString()));
    }
  }

  Future<void> _onGoogleSignInSubmitted(
    AuthGoogleSignInSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final credential = await _authRepository.signInWithGoogle();
      emit(AuthAuthenticated(
        email: credential.user?.email ?? '',
        displayName: credential.user?.displayName ?? AppLocalizations.tr('common.user_default'),
      ));
    } catch (e) {
      emit(AuthFailure(e.toString()));
    }
  }

  Future<void> _onPasswordResetSubmitted(
    AuthPasswordResetSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      await _authRepository.sendPasswordResetEmail(email: event.email);
      emit(AuthPasswordResetSuccess(event.email.trim()));
    } catch (e) {
      emit(AuthFailure(e.toString()));
    }
  }

  Future<void> _onLogoutSubmitted(
    AuthLogoutSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    await _authRepository.signOut();
    emit(AuthUnauthenticated(
      savedEmail: _storage.getSavedEmail(),
      rememberMe: _storage.getRememberMe(),
    ));
  }

  Future<void> _onDeleteAccountSubmitted(
    AuthDeleteAccountSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      await _authRepository.deleteAccount();
      emit(const AuthUnauthenticated());
    } catch (e) {
      emit(AuthFailure(e.toString()));
    }
  }
}
