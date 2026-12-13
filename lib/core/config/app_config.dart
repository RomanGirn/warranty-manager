/// Підтримувані середовища виконання застосунку (Лабораторна робота №7, Завдання 1.2).
enum AppEnvironment { dev, prod }

/// Типізована конфігурація середовища, яка зчитує параметри з `--dart-define`
/// або `--dart-define-from-file=.env.dev` / `.env.prod` без редагування коду.
class AppConfig {
  final AppEnvironment environment;
  final String appName;
  final bool enableLogging;
  final bool showEnvBanner;
  final double sentryTracesSampleRate;

  const AppConfig({
    required this.environment,
    required this.appName,
    required this.enableLogging,
    required this.showEnvBanner,
    required this.sentryTracesSampleRate,
  });

  bool get isDev => environment == AppEnvironment.dev;
  bool get isProd => environment == AppEnvironment.prod;
  String get envLabel => isDev ? 'DEV' : 'PROD';

  static AppConfig _instance = AppConfig.fromEnvironment();
  static AppConfig get instance => _instance;

  static void init(AppConfig config) {
    _instance = config;
  }

  /// Ініціалізує конфігурацію з compile-time параметрів `--dart-define` /
  /// `--dart-define-from-file`, використовуючи [fallbackEnv] з точки входу
  /// (`main_dev.dart` або `main_prod.dart`), якщо `APP_ENV` не передано явно.
  factory AppConfig.fromEnvironment({AppEnvironment? fallbackEnv}) {
    const rawEnv = String.fromEnvironment('APP_ENV', defaultValue: '');
    final env = rawEnv.isNotEmpty
        ? (rawEnv.toLowerCase() == 'prod'
            ? AppEnvironment.prod
            : AppEnvironment.dev)
        : (fallbackEnv ?? AppEnvironment.dev);

    final isDev = env == AppEnvironment.dev;

    const rawName = String.fromEnvironment('APP_NAME', defaultValue: '');
    final appName = rawName.isNotEmpty
        ? rawName
        : (isDev ? 'Менеджер гарантій [DEV]' : 'Менеджер гарантій');

    const rawLogging =
        String.fromEnvironment('ENABLE_LOGGING', defaultValue: '');
    final enableLogging = rawLogging.isNotEmpty
        ? rawLogging.toLowerCase() == 'true'
        : isDev;

    const rawBanner =
        String.fromEnvironment('SHOW_ENV_BANNER', defaultValue: '');
    final showEnvBanner = rawBanner.isNotEmpty
        ? rawBanner.toLowerCase() == 'true'
        : isDev;

    const rawRate =
        String.fromEnvironment('SENTRY_TRACES_RATE', defaultValue: '');
    final rate = double.tryParse(rawRate) ?? (isDev ? 1.0 : 0.2);

    return AppConfig(
      environment: env,
      appName: appName,
      enableLogging: enableLogging,
      showEnvBanner: showEnvBanner,
      sentryTracesSampleRate: rate,
    );
  }

  @override
  String toString() =>
      'AppConfig(env=$envLabel, appName="$appName", logging=$enableLogging, banner=$showEnvBanner, sentryRate=$sentryTracesSampleRate)';
}
