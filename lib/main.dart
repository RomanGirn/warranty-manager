import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import 'firebase_options.dart';
import 'core/bloc/app_bloc_observer.dart';
import 'core/bloc/auth/auth_bloc.dart';
import 'core/bloc/media/media_upload_bloc.dart';
import 'core/bloc/notification/notification_bloc.dart';
import 'core/bloc/profile/profile_bloc.dart';
import 'core/bloc/warranty/create_warranty_bloc.dart';
import 'core/bloc/warranty/update_warranty_bloc.dart';
import 'core/bloc/warranty/warranty_bloc.dart';
import 'core/config/app_config.dart';
import 'core/l10n/app_localizations.dart';
import 'core/repositories/auth_repository.dart';
import 'core/repositories/category_repository.dart';
import 'core/repositories/notification_repository.dart';
import 'core/repositories/storage_repository.dart';
import 'core/repositories/user_profile_repository.dart';
import 'core/repositories/warranty_repository.dart';
import 'core/services/local_storage_service.dart';
import 'core/theme/app_theme.dart';
import 'screens/dashboard_screen.dart';
import 'screens/export_screen.dart';
import 'screens/filter_screen.dart';
import 'screens/forgot_password_screen.dart';
import 'screens/login_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/registration_screen.dart';
import 'screens/warranty_detail_screen.dart';
import 'screens/warranty_form_screen.dart';

/// За замовчуванням запускає конфігурацію із `--dart-define` (fallback: `dev`).
Future<void> main() async {
  await bootstrap(AppConfig.fromEnvironment());
}

/// Спільна ініціалізація застосунку для всіх середовищ (`main_dev.dart`, `main_prod.dart`).
Future<void> bootstrap(AppConfig config) async {
  WidgetsFlutterBinding.ensureInitialized();
  AppConfig.init(config);

  if (config.enableLogging) {
    Bloc.observer = AppBlocObserver();
    debugPrint('[${config.envLabel}] Starting ${config.toString()}');
  }

  await LocalStorageService.instance.init();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await SentryFlutter.init(
    (options) {
      options.dsn =
          'https://2946a1bedb2484ab7c916134d01d421c@o4512356552278016.ingest.de.sentry.io/4512356556275792';
      options.environment = config.envLabel.toLowerCase();
      options.tracesSampleRate = config.sentryTracesSampleRate;
    },
    appRunner: () => runApp(MyApp(config: config)),
  );
}

class MyApp extends StatelessWidget {
  final AppConfig? config;

  const MyApp({super.key, this.config});

  static final FirebaseAnalytics analytics = FirebaseAnalytics.instance;
  static final FirebaseAnalyticsObserver observer =
      FirebaseAnalyticsObserver(analytics: analytics);

  @override
  Widget build(BuildContext context) {
    final activeConfig = config ?? AppConfig.instance;
    final bool isLoggedIn = AuthRepository.instance.currentUser != null;

    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AuthRepository>.value(
          value: AuthRepository.instance,
        ),
        RepositoryProvider<UserProfileRepository>(
          create: (_) => FirestoreUserProfileRepository(),
        ),
        RepositoryProvider<WarrantyRepository>(
          create: (_) => FirestoreWarrantyRepository(),
        ),
        RepositoryProvider<CategoryRepository>(
          create: (_) => FirestoreCategoryRepository(),
        ),
        RepositoryProvider<NotificationRepository>(
          create: (_) => FirestoreNotificationRepository(),
        ),
        RepositoryProvider<StorageRepository>(
          create: (_) => SupabaseStorageRepository(),
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>(
            create: (context) => AuthBloc(
              authRepository: context.read<AuthRepository>(),
              profileRepository: context.read<UserProfileRepository>(),
            )..add(const AuthCheckRequested()),
          ),
          BlocProvider<ProfileBloc>(
            create: (context) => ProfileBloc(
              authRepository: context.read<AuthRepository>(),
              profileRepository: context.read<UserProfileRepository>(),
            )..add(const LoadProfileEvent()),
          ),
          BlocProvider<WarrantyBloc>(
            create: (context) => WarrantyBloc(
              repository: context.read<WarrantyRepository>(),
              storageRepository: context.read<StorageRepository>(),
            )..add(const LoadWarrantiesEvent()),
          ),
          BlocProvider<CreateWarrantyBloc>(
            create: (context) => CreateWarrantyBloc(
              warrantyRepository: context.read<WarrantyRepository>(),
              storageRepository: context.read<StorageRepository>(),
            ),
          ),
          BlocProvider<UpdateWarrantyBloc>(
            create: (context) => UpdateWarrantyBloc(
              warrantyRepository: context.read<WarrantyRepository>(),
              storageRepository: context.read<StorageRepository>(),
            ),
          ),
          BlocProvider<MediaUploadBloc>(
            create: (context) => MediaUploadBloc(
              storageRepository: context.read<StorageRepository>(),
              warrantyRepository: context.read<WarrantyRepository>(),
            ),
          ),
          BlocProvider<NotificationBloc>(
            create: (context) => NotificationBloc(
              repository: context.read<NotificationRepository>(),
            )..add(const LoadNotificationsEvent()),
          ),
        ],
        child: BlocBuilder<ProfileBloc, ProfileState>(
          buildWhen: (prev, curr) =>
              prev.themeIndex != curr.themeIndex ||
              prev.language != curr.language,
          builder: (context, profileState) {
            AppLocalizations.setCurrentLanguage(profileState.language);
            final themeMode = switch (profileState.themeIndex) {
              1 => ThemeMode.dark,
              2 => ThemeMode.system,
              _ => ThemeMode.light,
            };

            return AppLocalizationScope(
              localizations: AppLocalizations(profileState.language),
              child: MaterialApp(
                title: activeConfig.appName,
                debugShowCheckedModeBanner: false,
                theme: AppTheme.light,
                darkTheme: AppTheme.dark,
                themeMode: themeMode,
                navigatorObservers: <NavigatorObserver>[observer],
                initialRoute: isLoggedIn ? '/home' : '/login',
                builder: (context, child) {
                  if (child == null) return const SizedBox.shrink();
                  if (!activeConfig.showEnvBanner) return child;
                  return Banner(
                    message: activeConfig.envLabel,
                    location: BannerLocation.topEnd,
                    color: AppColors.warning,
                    textStyle: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                      letterSpacing: 1.0,
                      color: Colors.white,
                    ),
                    child: child,
                  );
                },
                routes: {
                  '/login': (_) => const LoginScreen(),
                  '/register': (_) => const RegistrationScreen(),
                  '/forgot-password': (_) => const ForgotPasswordScreen(),
                  '/home': (_) => const DashboardScreen(),
                  '/notifications': (_) => const NotificationsScreen(),
                  '/profile': (_) => const ProfileScreen(),
                  '/filter': (_) => const FilterScreen(),
                  '/export': (_) => const ExportScreen(),
                  '/warranty/detail': (_) => const WarrantyDetailScreen(),
                  '/warranty/form': (_) => const WarrantyFormScreen(),
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
