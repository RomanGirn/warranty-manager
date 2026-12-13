import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../core/bloc/auth/auth_bloc.dart';
import '../core/bloc/notification/notification_bloc.dart';
import '../core/bloc/profile/profile_bloc.dart';
import '../core/bloc/warranty/warranty_bloc.dart';
import '../core/config/app_config.dart';
import '../core/l10n/app_localizations.dart';
import '../core/services/local_storage_service.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/app_formatters.dart';
import '../core/widgets/widgets.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  final _passwordController = TextEditingController();

  bool _remember = true;

  @override
  void initState() {
    super.initState();
    final storage = LocalStorageService.instance;
    _remember = storage.getRememberMe();
    _emailController = TextEditingController(text: storage.getSavedEmail());
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleSignIn() {
    if (!_formKey.currentState!.validate()) return;
    context.read<AuthBloc>().add(
          AuthLoginSubmitted(
            email: _emailController.text,
            password: _passwordController.text,
            rememberMe: _remember,
          ),
        );
  }

  void _handleGoogleSignIn() {
    context.read<AuthBloc>().add(const AuthGoogleSignInSubmitted());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return BlocConsumer<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthAuthenticated) {
          context.read<ProfileBloc>().add(const LoadProfileEvent());
          context.read<WarrantyBloc>().add(const LoadWarrantiesEvent());
          context.read<NotificationBloc>().add(const LoadNotificationsEvent());
          showAppToast(context, l10n.get('auth.login.success'));
          Navigator.pushReplacementNamed(context, '/home');
        } else if (state is AuthFailure) {
          showAppToast(context, state.message, type: ToastType.error);
        }
      },
      builder: (context, state) {
        final isLoading = state is AuthLoading;

        return AuthLayout(
          maxWidth: 1500,
          header: Column(
            children: [
              const BrandLogo(size: 56),
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  Text(l10n.get('app.title'),
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w700)),
                  const InfoChip(label: 'SafeBox'),
                  if (AppConfig.instance.showEnvBanner)
                    InfoChip(
                      label: AppConfig.instance.envLabel,
                      icon: Icons.bug_report_outlined,
                      color: AppColors.warning,
                      background: AppColors.warning.withValues(alpha: 0.16),
                    ),
                ],
              ),
            ],
          ),
          footer: AuthFooterLink(
            question: l10n.get('auth.login.new_user'),
            action: l10n.get('auth.login.register'),
            onPressed: () => Navigator.pushNamed(context, '/register'),
          ),
          child: AppCard(
            padding: const EdgeInsets.all(28),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(l10n.get('auth.login.welcome'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimaryOf(context))),
                  const SizedBox(height: 6),
                  Text(l10n.get('auth.login.subtitle'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondaryOf(context))),
                  const SizedBox(height: 28),
                  AppTextField(
                    label: l10n.get('profile.field.email'),
                    hint: 'alex@example.com',
                    prefixIcon: Icons.mail_outline,
                    keyboardType: TextInputType.emailAddress,
                    controller: _emailController,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return l10n.get('auth.err.email_empty');
                      }
                      if (!AppFormatters.isValidEmail(value)) {
                        return l10n.get('auth.err.email_invalid');
                      }
                      return null;
                    },
                  ),
                  AppTextField(
                    label: l10n.get('auth.field.password'),
                    hint: '••••••••••••',
                    prefixIcon: Icons.lock_outline,
                    isPassword: true,
                    controller: _passwordController,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return l10n.get('auth.err.password_empty');
                      }
                      return null;
                    },
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: LabeledCheckbox(
                          value: _remember,
                          onChanged: (v) => setState(() => _remember = v),
                          label: Text(l10n.get('auth.login.remember'),
                              style: const TextStyle(fontSize: 13)),
                        ),
                      ),
                      TextButton(
                        onPressed: () =>
                            Navigator.pushNamed(context, '/forgot-password'),
                        child: Text(l10n.get('auth.login.forgot'),
                            style: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  PrimaryButton(
                    text: isLoading
                        ? l10n.get('auth.login.loading')
                        : l10n.get('auth.login.submit'),
                    icon: isLoading ? null : Icons.login,
                    iconAfter: true,
                    onPressed: isLoading ? () {} : _handleSignIn,
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const Expanded(child: Divider()),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(l10n.get('auth.login.or_with'),
                            style: const TextStyle(
                                fontSize: 11, color: AppColors.textSecondary)),
                      ),
                      const Expanded(child: Divider()),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SocialButton(
                    text: l10n.get('auth.login.google'),
                    leading: const Text('G',
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF4285F4))),
                    onPressed: isLoading ? () {} : _handleGoogleSignIn,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
