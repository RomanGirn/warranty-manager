import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/mock_data.dart';
import '../../l10n/app_localizations.dart';
import '../../models/user_profile.dart';
import '../../repositories/auth_repository.dart';
import '../../repositories/user_profile_repository.dart';
import '../../services/local_storage_service.dart';
import '../../utils/app_formatters.dart';

// --- Події профілю (Profile Events) ---
abstract class ProfileEvent {
  const ProfileEvent();
}

class LoadProfileEvent extends ProfileEvent {
  const LoadProfileEvent();
}

class UpdateProfileInfoEvent extends ProfileEvent {
  final String firstName;
  final String lastName;
  final String phone;
  final String? photoUrl;

  const UpdateProfileInfoEvent({
    required this.firstName,
    required this.lastName,
    required this.phone,
    this.photoUrl,
  });
}

class UpdateAvatarEvent extends ProfileEvent {
  final String photoUrl;
  const UpdateAvatarEvent(this.photoUrl);
}

class UpdateAppSettingsEvent extends ProfileEvent {
  final String? language;
  final int? themeIndex;
  final bool? pushEnabled;
  final bool? emailReminders;
  final bool? monthlyReport;

  const UpdateAppSettingsEvent({
    this.language,
    this.themeIndex,
    this.pushEnabled,
    this.emailReminders,
    this.monthlyReport,
  });
}

class ChangePasswordEvent extends ProfileEvent {
  final String currentPassword;
  final String newPassword;

  const ChangePasswordEvent({
    required this.currentPassword,
    required this.newPassword,
  });
}

// --- Стан профілю (Profile State) ---
class ProfileState {
  final String firstName;
  final String lastName;
  final String email;
  final String phone;
  final String registrationDate;
  final String? photoUrl;
  final String language;
  final int themeIndex;
  final bool pushEnabled;
  final bool emailReminders;
  final bool monthlyReport;
  final bool isLoading;
  final bool isSaving;
  final bool isUpdatingPassword;
  final String? successMessage;
  final String? errorMessage;

  const ProfileState({
    this.firstName = MockData.firstName,
    this.lastName = MockData.lastName,
    this.email = MockData.email,
    this.phone = MockData.phone,
    this.registrationDate = MockData.registrationDate,
    this.photoUrl,
    this.language = 'Українська UA',
    this.themeIndex = 0,
    this.pushEnabled = true,
    this.emailReminders = true,
    this.monthlyReport = false,
    this.isLoading = false,
    this.isSaving = false,
    this.isUpdatingPassword = false,
    this.successMessage,
    this.errorMessage,
  });

  String get fullName {
    final full = '${firstName.trim()} ${lastName.trim()}'.trim();
    return full.isNotEmpty ? full : 'Користувач';
  }

  String get initials {
    final f = firstName.trim();
    final l = lastName.trim();
    if (f.isNotEmpty && l.isNotEmpty) {
      return '${f[0]}${l[0]}'.toUpperCase();
    } else if (f.isNotEmpty) {
      return f[0].toUpperCase();
    }
    return MockData.initials;
  }

  ProfileState copyWith({
    String? firstName,
    String? lastName,
    String? email,
    String? phone,
    String? registrationDate,
    String? photoUrl,
    String? language,
    int? themeIndex,
    bool? pushEnabled,
    bool? emailReminders,
    bool? monthlyReport,
    bool? isLoading,
    bool? isSaving,
    bool? isUpdatingPassword,
    String? successMessage,
    String? errorMessage,
    bool clearMessages = false,
  }) {
    return ProfileState(
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      registrationDate: registrationDate ?? this.registrationDate,
      photoUrl: photoUrl ?? this.photoUrl,
      language: language ?? this.language,
      themeIndex: themeIndex ?? this.themeIndex,
      pushEnabled: pushEnabled ?? this.pushEnabled,
      emailReminders: emailReminders ?? this.emailReminders,
      monthlyReport: monthlyReport ?? this.monthlyReport,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      isUpdatingPassword: isUpdatingPassword ?? this.isUpdatingPassword,
      successMessage:
          clearMessages ? null : (successMessage ?? this.successMessage),
      errorMessage: clearMessages ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// BLoC для профілю користувача із синхронізацією у Cloud Firestore (`users/{uid}`)
/// та локальним кешем `SharedPreferences`.
class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  final AuthRepository _authRepository;
  final UserProfileRepository _profileRepository;
  final LocalStorageService _storage;

  ProfileBloc({
    AuthRepository? authRepository,
    UserProfileRepository? profileRepository,
    LocalStorageService? storage,
  })  : _authRepository = authRepository ?? AuthRepository.instance,
        _profileRepository =
            profileRepository ?? FirestoreUserProfileRepository(),
        _storage = storage ?? LocalStorageService.instance,
        super(const ProfileState()) {
    on<LoadProfileEvent>(_onLoadProfile);
    on<UpdateProfileInfoEvent>(_onUpdateProfileInfo);
    on<UpdateAvatarEvent>(_onUpdateAvatar);
    on<UpdateAppSettingsEvent>(_onUpdateAppSettings);
    on<ChangePasswordEvent>(_onChangePassword);
  }

  Future<void> _onLoadProfile(
    LoadProfileEvent event,
    Emitter<ProfileState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, clearMessages: true));
    await _storage.init();

    final user = _authRepository.currentUser;
    UserProfileModel? remoteProfile;

    if (user != null) {
      try {
        remoteProfile = await _profileRepository.getProfile(user.uid);
      } catch (_) {
        // Офлайн або правила ще не активовані — використовуємо локальний кеш
      }
    }

    final fullName = (user?.displayName ?? '').trim();
    final parts = fullName.isNotEmpty ? fullName.split(' ') : <String>[];
    final firebaseFirst = parts.isNotEmpty ? parts.first : '';
    final firebaseLast = parts.length > 1 ? parts.sublist(1).join(' ') : '';

    final created = user?.metadata.creationTime;
    final formattedDate = created != null
        ? AppFormatters.formatDate(created)
        : MockData.registrationDate;

    final firstName = (remoteProfile != null && remoteProfile.firstName.isNotEmpty)
        ? remoteProfile.firstName
        : (_storage.getFirstName()?.isNotEmpty == true
            ? _storage.getFirstName()!
            : (firebaseFirst.isNotEmpty ? firebaseFirst : MockData.firstName));

    final lastName = (remoteProfile != null && remoteProfile.lastName.isNotEmpty)
        ? remoteProfile.lastName
        : (_storage.getLastName()?.isNotEmpty == true
            ? _storage.getLastName()!
            : (firebaseLast.isNotEmpty
                ? firebaseLast
                : (firebaseFirst.isNotEmpty ? '' : MockData.lastName)));

    final email = remoteProfile?.email.isNotEmpty == true
        ? remoteProfile!.email
        : (user?.email ?? MockData.email);

    final phone = (remoteProfile != null && remoteProfile.phone.isNotEmpty)
        ? remoteProfile.phone
        : (_storage.getPhone()?.isNotEmpty == true
            ? _storage.getPhone()!
            : ((user?.phoneNumber != null && user!.phoneNumber!.isNotEmpty)
                ? user.phoneNumber!
                : MockData.phone));

    final photoUrl =
        remoteProfile?.photoUrl ?? user?.photoURL ?? _storage.getPhotoUrl();

    final language =
        AppLanguage.normalize(remoteProfile?.language ?? _storage.getLanguage());
    AppLocalizations.setCurrentLanguage(language);
    final themeIndex = remoteProfile?.themeIndex ?? _storage.getThemeIndex();
    final pushEnabled = remoteProfile?.pushEnabled ?? _storage.getPushEnabled();
    final emailReminders =
        remoteProfile?.emailReminders ?? _storage.getEmailReminders();
    final monthlyReport =
        remoteProfile?.monthlyReport ?? _storage.getMonthlyReport();
    final regDate = remoteProfile?.registrationDate.isNotEmpty == true
        ? remoteProfile!.registrationDate
        : formattedDate;

    // Якщо користувач авторизований, але документа в `users/{uid}` ще нема — створюємо його
    if (user != null && remoteProfile == null) {
      try {
        await _profileRepository.saveProfile(
          UserProfileModel(
            uid: user.uid,
            firstName: firstName,
            lastName: lastName,
            email: email,
            phone: phone,
            photoUrl: photoUrl,
            language: language,
            themeIndex: themeIndex,
            pushEnabled: pushEnabled,
            emailReminders: emailReminders,
            monthlyReport: monthlyReport,
            registrationDate: regDate,
          ),
          isNew: true,
        );
      } catch (_) {}
    }

    emit(state.copyWith(
      firstName: firstName,
      lastName: lastName,
      email: email,
      phone: phone,
      registrationDate: regDate,
      photoUrl: photoUrl,
      language: language,
      themeIndex: themeIndex,
      pushEnabled: pushEnabled,
      emailReminders: emailReminders,
      monthlyReport: monthlyReport,
      isLoading: false,
      clearMessages: true,
    ));
  }

  Future<void> _onUpdateProfileInfo(
    UpdateProfileInfoEvent event,
    Emitter<ProfileState> emit,
  ) async {
    emit(state.copyWith(isSaving: true, clearMessages: true));
    try {
      final first = event.firstName.trim();
      final last = event.lastName.trim();
      final phone = event.phone.trim();
      final fullName = '$first $last'.trim();

      await _storage.setFirstName(first);
      await _storage.setLastName(last);
      await _storage.setPhone(phone);
      if (event.photoUrl != null) {
        await _storage.setPhotoUrl(event.photoUrl);
      }

      final user = _authRepository.currentUser;
      if (user != null) {
        await _authRepository.updateProfile(
          displayName: fullName,
          photoUrl: event.photoUrl ?? state.photoUrl,
        );

        await _profileRepository.saveProfile(
          UserProfileModel(
            uid: user.uid,
            firstName: first,
            lastName: last,
            email: user.email ?? state.email,
            phone: phone,
            photoUrl: event.photoUrl ?? state.photoUrl,
            language: state.language,
            themeIndex: state.themeIndex,
            pushEnabled: state.pushEnabled,
            emailReminders: state.emailReminders,
            monthlyReport: state.monthlyReport,
            registrationDate: state.registrationDate,
          ),
        );
      }

      emit(state.copyWith(
        firstName: first,
        lastName: last,
        phone: phone,
        photoUrl: event.photoUrl ?? state.photoUrl,
        isSaving: false,
        successMessage: 'Дані профілю синхронізовано з Cloud Firestore',
      ));
    } catch (e) {
      emit(state.copyWith(
        isSaving: false,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> _onUpdateAvatar(
    UpdateAvatarEvent event,
    Emitter<ProfileState> emit,
  ) async {
    emit(state.copyWith(isSaving: true, clearMessages: true));
    try {
      await _storage.setPhotoUrl(event.photoUrl);
      final user = _authRepository.currentUser;
      if (user != null) {
        await _authRepository.updateProfile(photoUrl: event.photoUrl);
        await _profileRepository.updatePhotoUrl(user.uid, event.photoUrl);
      }
      emit(state.copyWith(
        photoUrl: event.photoUrl,
        isSaving: false,
        successMessage: 'Фото профілю оновлено та збережено у хмарі',
      ));
    } catch (e) {
      emit(state.copyWith(
        isSaving: false,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> _onUpdateAppSettings(
    UpdateAppSettingsEvent event,
    Emitter<ProfileState> emit,
  ) async {
    final newLanguage =
        AppLanguage.normalize(event.language ?? state.language);
    AppLocalizations.setCurrentLanguage(newLanguage);
    final newTheme = event.themeIndex ?? state.themeIndex;
    final newPush = event.pushEnabled ?? state.pushEnabled;
    final newEmailReminders = event.emailReminders ?? state.emailReminders;
    final newMonthlyReport = event.monthlyReport ?? state.monthlyReport;

    await _storage.setLanguage(newLanguage);
    await _storage.setThemeIndex(newTheme);
    await _storage.setPushEnabled(newPush);
    await _storage.setEmailReminders(newEmailReminders);
    await _storage.setMonthlyReport(newMonthlyReport);

    final user = _authRepository.currentUser;
    if (user != null) {
      try {
        await _profileRepository.updateSettings(
          user.uid,
          language: newLanguage,
          themeIndex: newTheme,
          pushEnabled: newPush,
          emailReminders: newEmailReminders,
          monthlyReport: newMonthlyReport,
        );
      } catch (_) {}
    }

    emit(state.copyWith(
      language: newLanguage,
      themeIndex: newTheme,
      pushEnabled: newPush,
      emailReminders: newEmailReminders,
      monthlyReport: newMonthlyReport,
      clearMessages: true,
    ));
  }

  Future<void> _onChangePassword(
    ChangePasswordEvent event,
    Emitter<ProfileState> emit,
  ) async {
    emit(state.copyWith(isUpdatingPassword: true, clearMessages: true));
    try {
      await _authRepository.updatePassword(
        newPassword: event.newPassword,
        currentPassword: event.currentPassword,
      );
      emit(state.copyWith(
        isUpdatingPassword: false,
        successMessage: AppLocalizations.tr('bloc.profile.password_updated'),
      ));
    } catch (e) {
      emit(state.copyWith(
        isUpdatingPassword: false,
        errorMessage: e.toString(),
      ));
    }
  }
}
