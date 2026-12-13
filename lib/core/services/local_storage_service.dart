import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/mock_data.dart';
import '../l10n/app_localizations.dart';
import '../models/warranty_item.dart';

/// Сервіс локального збереження користувацьких даних та налаштувань
/// за допомогою SharedPreferences (Лабораторна робота №5, Завдання 4).
class LocalStorageService {
  LocalStorageService._();
  static final LocalStorageService instance = LocalStorageService._();

  SharedPreferences? _prefs;

  static const _keyLanguage = 'app_language';
  static const _keyThemeIndex = 'app_theme_index';
  static const _keyPushEnabled = 'app_push_enabled';
  static const _keyEmailReminders = 'app_email_reminders';
  static const _keyMonthlyReport = 'app_monthly_report';

  static const _keyFirstName = 'profile_first_name';
  static const _keyLastName = 'profile_last_name';
  static const _keyPhone = 'profile_phone';
  static const _keyPhotoUrl = 'profile_photo_url';

  static const _keyRememberMe = 'auth_remember_me';
  static const _keySavedEmail = 'auth_saved_email';

  static const _keyWarrantiesList = 'cached_warranties_v1';
  static const _keyLastExportDate = 'last_export_date';

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  Future<SharedPreferences> get _storage async {
    if (_prefs != null) return _prefs!;
    _prefs = await SharedPreferences.getInstance();
    return _prefs!;
  }

  // --- Налаштування застосунку в профілі ---
  String getLanguage() => AppLanguage.normalize(_prefs?.getString(_keyLanguage));
  Future<void> setLanguage(String value) async =>
      (await _storage).setString(_keyLanguage, AppLanguage.normalize(value));

  int getThemeIndex() => _prefs?.getInt(_keyThemeIndex) ?? 0;
  Future<void> setThemeIndex(int index) async =>
      (await _storage).setInt(_keyThemeIndex, index);

  bool getPushEnabled() => _prefs?.getBool(_keyPushEnabled) ?? true;
  Future<void> setPushEnabled(bool value) async =>
      (await _storage).setBool(_keyPushEnabled, value);

  bool getEmailReminders() => _prefs?.getBool(_keyEmailReminders) ?? true;
  Future<void> setEmailReminders(bool value) async =>
      (await _storage).setBool(_keyEmailReminders, value);

  bool getMonthlyReport() => _prefs?.getBool(_keyMonthlyReport) ?? false;
  Future<void> setMonthlyReport(bool value) async =>
      (await _storage).setBool(_keyMonthlyReport, value);

  // --- Локальний кеш профілю користувача ---
  String? getFirstName() => _prefs?.getString(_keyFirstName);
  Future<void> setFirstName(String value) async =>
      (await _storage).setString(_keyFirstName, value);

  String? getLastName() => _prefs?.getString(_keyLastName);
  Future<void> setLastName(String value) async =>
      (await _storage).setString(_keyLastName, value);

  String? getPhone() => _prefs?.getString(_keyPhone);
  Future<void> setPhone(String value) async =>
      (await _storage).setString(_keyPhone, value);

  String? getPhotoUrl() => _prefs?.getString(_keyPhotoUrl);
  Future<void> setPhotoUrl(String? value) async {
    final prefs = await _storage;
    if (value == null || value.isEmpty) {
      await prefs.remove(_keyPhotoUrl);
    } else {
      await prefs.setString(_keyPhotoUrl, value);
    }
  }

  // --- Налаштування авторизації ("Запам'ятати мене") ---
  bool getRememberMe() => _prefs?.getBool(_keyRememberMe) ?? true;
  Future<void> setRememberMe(bool value) async =>
      (await _storage).setBool(_keyRememberMe, value);

  String getSavedEmail() => _prefs?.getString(_keySavedEmail) ?? '';
  Future<void> setSavedEmail(String email) async {
    final prefs = await _storage;
    if (email.isEmpty) {
      await prefs.remove(_keySavedEmail);
    } else {
      await prefs.setString(_keySavedEmail, email);
    }
  }

  // --- Локальне кешування списку гарантійних товарів ---
  Future<List<WarrantyItem>> loadWarranties() async {
    final prefs = await _storage;
    final rawList = prefs.getStringList(_keyWarrantiesList);
    if (rawList == null || rawList.isEmpty) {
      return List<WarrantyItem>.from(MockData.items);
    }
    try {
      return rawList
          .map((str) =>
              WarrantyItem.fromJson(jsonDecode(str) as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return List<WarrantyItem>.from(MockData.items);
    }
  }

  Future<void> saveWarranties(List<WarrantyItem> items) async {
    final prefs = await _storage;
    final encoded = items.map((i) => jsonEncode(i.toJson())).toList();
    await prefs.setStringList(_keyWarrantiesList, encoded);
  }

  Future<void> clearCachedWarranties() async {
    final prefs = await _storage;
    await prefs.remove(_keyWarrantiesList);
  }

  // --- Експорт даних ---
  String? getLastExportDate() => _prefs?.getString(_keyLastExportDate);
  Future<void> setLastExportDate(String value) async =>
      (await _storage).setString(_keyLastExportDate, value);
}
