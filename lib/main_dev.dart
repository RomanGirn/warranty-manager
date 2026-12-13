import 'core/config/app_config.dart';
import 'main.dart';

/// Точка входу для development-середовища:
/// `flutter run -d chrome -t lib/main_dev.dart --dart-define-from-file=.env.dev`
Future<void> main() async {
  await bootstrap(
    AppConfig.fromEnvironment(fallbackEnv: AppEnvironment.dev),
  );
}
