import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import '../l10n/app_localizations.dart';

class AuthRepository {
  AuthRepository._();
  static final AuthRepository instance = AuthRepository._();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  /// Реєстрація через Email та пароль
  Future<UserCredential> signUp({
    required String email,
    required String password,
    String? fullName,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      if (fullName != null && fullName.trim().isNotEmpty) {
        await credential.user?.updateDisplayName(fullName.trim());
        await credential.user?.reload();
      }

      await _analytics.logSignUp(signUpMethod: 'email_password');
      return credential;
    } on FirebaseAuthException catch (e, stack) {
      await _recordNonFatalError(e, stack, 'Помилка під час реєстрації');
      throw _mapAuthError(e.code);
    } catch (e, stack) {
      await _recordNonFatalError(e, stack, 'Невідома помилка реєстрації');
      throw AppLocalizations.tr('repo.auth.signup_fail');
    }
  }

  /// Вхід через Email та пароль
  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await _analytics.logLogin(loginMethod: 'email_password');
      return credential;
    } on FirebaseAuthException catch (e, stack) {
      await _recordNonFatalError(e, stack, 'Помилка під час входу');
      throw _mapAuthError(e.code);
    } catch (e, stack) {
      await _recordNonFatalError(e, stack, 'Невідома помилка входу');
      throw AppLocalizations.tr('repo.auth.signin_fail');
    }
  }

  /// Вхід через Google (OAuth) та зв'язування акаунтів за потреби
  Future<UserCredential> signInWithGoogle() async {
    try {
      final googleProvider = GoogleAuthProvider();
      UserCredential credential;

      if (kIsWeb) {
        credential = await _auth.signInWithPopup(googleProvider);
      } else {
        credential = await _auth.signInWithProvider(googleProvider);
      }

      await _analytics.logLogin(loginMethod: 'google');
      return credential;
    } on FirebaseAuthException catch (e, stack) {
      await _recordNonFatalError(e, stack, 'Помилка Google-авторизації');
      throw _mapAuthError(e.code);
    } catch (e, stack) {
      await _recordNonFatalError(e, stack, 'Невідома помилка Google Sign-In');
      throw AppLocalizations.tr('repo.auth.google_fail');
    }
  }

  /// Зв'язування поточного облікового запису з Google-провайдером (Завдання 3b)
  Future<UserCredential> linkGoogleAccount() async {
    final user = _auth.currentUser;
    if (user == null) throw AppLocalizations.tr('repo.auth.unauthorized');

    try {
      final googleProvider = GoogleAuthProvider();
      if (kIsWeb) {
        return await user.linkWithPopup(googleProvider);
      } else {
        return await user.linkWithProvider(googleProvider);
      }
    } on FirebaseAuthException catch (e, stack) {
      await _recordNonFatalError(e, stack, 'Помилка прив\'язки Google-акаунту');
      throw _mapAuthError(e.code);
    }
  }

  /// Відновлення пароля через електронну пошту
  Future<void> sendPasswordResetEmail({required String email}) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      await _analytics.logEvent(name: 'password_reset_requested');
    } on FirebaseAuthException catch (e, stack) {
      await _recordNonFatalError(e, stack, 'Помилка відновлення пароля');
      throw _mapAuthError(e.code);
    }
  }

  /// Оновлення даних профілю (Ім'я та URL фотографії)
  Future<void> updateProfile({String? displayName, String? photoUrl}) async {
    final user = _auth.currentUser;
    if (user == null) throw AppLocalizations.tr('repo.auth.session_expired');

    try {
      if (displayName != null) {
        await user.updateDisplayName(displayName.trim());
      }
      if (photoUrl != null) {
        await user.updatePhotoURL(photoUrl.trim());
      }
      await user.reload();
      await _analytics.logEvent(name: 'profile_updated');
    } on FirebaseAuthException catch (e, stack) {
      await _recordNonFatalError(e, stack, 'Помилка оновлення профілю');
      throw _mapAuthError(e.code);
    }
  }

  /// Зміна пароля з підтримкою повторної автентифікації (requires-recent-login)
  Future<void> updatePassword({
    required String newPassword,
    String? currentPassword,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw AppLocalizations.tr('repo.auth.session_expired');

    try {
      if (currentPassword != null &&
          currentPassword.isNotEmpty &&
          user.email != null) {
        final credential = EmailAuthProvider.credential(
          email: user.email!,
          password: currentPassword,
        );
        await user.reauthenticateWithCredential(credential);
      }
      await user.updatePassword(newPassword);
      await _analytics.logEvent(name: 'password_changed');
    } on FirebaseAuthException catch (e, stack) {
      await _recordNonFatalError(e, stack, 'Помилка зміни пароля');
      throw _mapAuthError(e.code);
    }
  }

  /// Вихід із системи
  Future<void> signOut() async {
    await _auth.signOut();
  }

  /// Видалення акаунту
  Future<void> deleteAccount() async {
    final user = _auth.currentUser;
    if (user == null) throw AppLocalizations.tr('repo.auth.unauthorized');
    try {
      await user.delete();
      await _analytics.logEvent(name: 'account_deleted');
    } on FirebaseAuthException catch (e, stack) {
      await _recordNonFatalError(e, stack, 'Помилка видалення акаунту');
      throw _mapAuthError(e.code);
    }
  }

  Future<void> _recordNonFatalError(
    Object error,
    StackTrace stackTrace,
    String reason,
  ) async {
    await Sentry.captureException(
      error,
      stackTrace: stackTrace,
      hint: Hint.withMap({'reason': reason}),
    );
  }

  String _mapAuthError(String code) {
    switch (code) {
      case 'invalid-email':
        return AppLocalizations.tr('repo.auth.err.invalid_email');
      case 'user-disabled':
        return AppLocalizations.tr('repo.auth.err.user_disabled');
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return AppLocalizations.tr('repo.auth.err.invalid_credential');
      case 'email-already-in-use':
        return AppLocalizations.tr('repo.auth.err.email_in_use');
      case 'weak-password':
        return AppLocalizations.tr('repo.auth.err.weak_password');
      case 'requires-recent-login':
        return AppLocalizations.tr('repo.auth.err.requires_recent_login');
      case 'credential-already-in-use':
      case 'provider-already-linked':
        return AppLocalizations.tr('repo.auth.err.already_linked');
      case 'too-many-requests':
        return AppLocalizations.tr('repo.auth.err.too_many_requests');
      case 'network-request-failed':
        return AppLocalizations.tr('repo.auth.err.network');
      default:
        return AppLocalizations.tr('repo.auth.err.default',
            params: {'code': code});
    }
  }
}