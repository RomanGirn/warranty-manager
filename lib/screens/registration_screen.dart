import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../core/bloc/auth/auth_bloc.dart';
import '../core/bloc/notification/notification_bloc.dart';
import '../core/bloc/profile/profile_bloc.dart';
import '../core/bloc/warranty/warranty_bloc.dart';
import '../core/l10n/app_localizations.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/app_formatters.dart';
import '../core/widgets/widgets.dart';

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _password = TextEditingController();

  bool _accepted = true;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _password.dispose();
    super.dispose();
  }

  void _handleSignUp() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (!_accepted) {
      showAppToast(
        context,
        context.tr('auth.register.terms_err'),
        type: ToastType.error,
      );
      return;
    }

    context.read<AuthBloc>().add(
          AuthRegisterSubmitted(
            firstName: _firstNameController.text,
            lastName: _lastNameController.text,
            email: _emailController.text,
            phone: _phoneController.text,
            password: _password.text,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final score = PasswordRules.score(_password.text);

    return BlocConsumer<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthAuthenticated) {
          context.read<ProfileBloc>().add(const LoadProfileEvent());
          context.read<WarrantyBloc>().add(const LoadWarrantiesEvent());
          context.read<NotificationBloc>().add(const LoadNotificationsEvent());
          showAppToast(context, l10n.get('auth.register.success'));
          Navigator.pushReplacementNamed(context, '/home');
        } else if (state is AuthFailure) {
          showAppToast(context, state.message, type: ToastType.error);
        }
      },
      builder: (context, state) {
        final isLoading = state is AuthLoading;

        return AuthLayout(
          maxWidth: 1500,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          headerSpacing: 14,
          footerSpacing: 8,
          header: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 36,
                      height: 18,
                      decoration: BoxDecoration(
                        color: AppColors.infoBgOf(context),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.verified_user_outlined,
                          size: 11, color: AppColors.accentOf(context)),
                    ),
                    const SizedBox(height: 10),
                    Text(l10n.get('auth.register.title'),
                        style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimaryOf(context))),
                    const SizedBox(height: 2),
                    Text(l10n.get('auth.register.subtitle'),
                        style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondaryOf(context))),
                  ],
                ),
              ),
              Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 18,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.accent,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.more_horiz,
                          size: 12, color: AppColors.border),
                    ],
                  ),
                  const SizedBox(height: 9),
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: AppColors.infoBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.lock_outline,
                        size: 14, color: AppColors.accent),
                  ),
                ],
              ),
            ],
          ),
          footer: AuthFooterLink(
            question: l10n.get('auth.register.have_account'),
            action: l10n.get('auth.login.submit'),
            onPressed: () =>
                Navigator.pushReplacementNamed(context, '/login'),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppCard(
                padding: const EdgeInsets.all(28),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FormRow(children: [
                        AppTextField(
                          label: l10n.get('profile.field.first_name'),
                          hint: l10n.get('auth.register.first_name_hint'),
                          prefixIcon: Icons.badge_outlined,
                          controller: _firstNameController,
                          bottomSpacing: 10,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return l10n.get('profile.field.first_name_err');
                            }
                            if (value.trim().length < 2) {
                              return l10n.get('auth.register.first_name_min');
                            }
                            return null;
                          },
                        ),
                        AppTextField(
                          label: l10n.get('profile.field.last_name'),
                          hint: l10n.get('auth.register.last_name_hint'),
                          prefixIcon: Icons.person_outline,
                          controller: _lastNameController,
                          bottomSpacing: 10,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return l10n.get('auth.register.last_name_err');
                            }
                            return null;
                          },
                        ),
                      ]),
                      AppTextField(
                        label: l10n.get('profile.field.email'),
                        hint: 'alex@example.com',
                        prefixIcon: Icons.mail_outline,
                        keyboardType: TextInputType.emailAddress,
                        controller: _emailController,
                        labelTrailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.circle,
                                size: 7, color: AppColors.accent),
                            const SizedBox(width: 4),
                            Text(l10n.get('auth.register.email_available'),
                                style: const TextStyle(
                                    fontSize: 11, color: AppColors.accent)),
                          ],
                        ),
                        suffix: const Padding(
                          padding: EdgeInsets.only(right: 12),
                          child: Icon(Icons.check_circle,
                              size: 20, color: AppColors.info),
                        ),
                        bottomSpacing: 10,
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
                        label: l10n.get('profile.field.phone'),
                        hint: '67 123 45 67',
                        prefixIcon: Icons.phone_outlined,
                        prefixText: '+380',
                        keyboardType: TextInputType.phone,
                        controller: _phoneController,
                        bottomSpacing: 10,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return l10n.get('auth.register.phone_err_empty');
                          }
                          final digitsOnly =
                              value.replaceAll(RegExp(r'\D'), '');
                          if (digitsOnly.length != 9) {
                            return l10n.get('auth.register.phone_err_digits');
                          }
                          return null;
                        },
                      ),
                      AppTextField(
                        label: l10n.get('auth.field.password'),
                        hint: '••••••••••••',
                        prefixIcon: Icons.lock_outline,
                        isPassword: true,
                        controller: _password,
                        onChanged: (_) => setState(() {}),
                        bottomSpacing: 8,
                        labelTrailing: Text(
                          score == 0
                              ? ''
                              : l10n.get('password.level_suffix', params: {
                                  'level': PasswordRules.label(score, context),
                                }),
                          style: TextStyle(
                              fontSize: 11, color: PasswordRules.color(score)),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return l10n.get('auth.err.password_empty');
                          }
                          if (value.length < 8) {
                            return l10n.get('auth.err.password_short');
                          }
                          return null;
                        },
                      ),
                      PasswordRequirements(password: _password.text),
                      const SizedBox(height: 16),
                      LabeledCheckbox(
                        value: _accepted,
                        onChanged: (v) => setState(() => _accepted = v),
                        label: Text(l10n.get('auth.register.terms'),
                            style: const TextStyle(
                                fontSize: 13, color: AppColors.accent)),
                      ),
                      const SizedBox(height: 20),
                      PrimaryButton(
                        text: isLoading
                            ? l10n.get('auth.register.loading')
                            : l10n.get('auth.login.register'),
                        icon: isLoading ? null : Icons.arrow_forward,
                        iconAfter: true,
                        height: 48,
                        onPressed: isLoading ? () {} : _handleSignUp,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
