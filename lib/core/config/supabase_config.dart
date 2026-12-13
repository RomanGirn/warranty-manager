/// Конфігурація хмарного файлового сховища Supabase Storage (Лабораторна робота №6, Завдання 8).
///
/// Замініть [supabaseUrl] та [supabaseAnonKey] на значення з вашого проєкту
/// у панелі https://supabase.com -> Project Settings -> API.
class SupabaseConfig {
  /// Приклад: 'https://abcdefghijklmno.supabase.co'
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://myxdijhfhguvtgknruly.supabase.co',
  );

  /// Приклад: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...'
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_IhqGfks_3SCTib5v0dZFXw_nm3xWoLb',
  );

  /// Назви публічних контейнерів (buckets) у Supabase Storage
  static const String receiptsBucket = 'receipts';
  static const String avatarsBucket = 'avatars';

  static bool get isConfigured =>
      !supabaseUrl.contains('YOUR_PROJECT_ID') &&
      !supabaseAnonKey.contains('YOUR_SUPABASE_ANON_KEY') &&
      supabaseUrl.startsWith('https://');
}
