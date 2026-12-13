import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../config/app_config.dart';

/// Спостерігач BLoC для розширеного логування подій і помилок у середовищі `dev`.
class AppBlocObserver extends BlocObserver {
  @override
  void onEvent(Bloc<dynamic, dynamic> bloc, Object? event) {
    super.onEvent(bloc, event);
    if (AppConfig.instance.enableLogging) {
      debugPrint('[${AppConfig.instance.envLabel}][BLoC] ${bloc.runtimeType} -> $event');
    }
  }

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    if (AppConfig.instance.enableLogging) {
      debugPrint('[${AppConfig.instance.envLabel}][BLoC ERROR] ${bloc.runtimeType}: $error');
    }
    super.onError(bloc, error, stackTrace);
  }
}
