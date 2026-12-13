import 'core/config/app_config.dart';
import 'main.dart';

/// Точка входу для production-середовища:
/// `flutter run -d chrome -t lib/main_prod.dart --dart-define-from-file=.env.prod`
Future<void> main() async {
  await bootstrap(
    AppConfig.fromEnvironment(fallbackEnv: AppEnvironment.prod),
  );
}
