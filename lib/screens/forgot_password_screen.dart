import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../core/bloc/auth/auth_bloc.dart';
import '../core/l10n/app_localizations.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/app_formatters.dart';
import '../core/widgets/widgets.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _handleResetPassword() {
    if (!_formKey.currentState!.validate()) return;
    context
        .read<AuthBloc>()
        .add(AuthPasswordResetSubmitted(email: _email.text));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return BlocConsumer<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthPasswordResetSuccess) {
          showAppToast(
            context,
            l10n.get('auth.forgot.toast_title'),
            subtitle: l10n.get('auth.forgot.toast_sub'),
          );
        } else if (state is AuthFailure) {
          showAppToast(context, state.message, type: ToastType.error);
        }
      },
      builder: (context, state) {
        final isLoading = state is AuthLoading;
        final sent = state is AuthPasswordResetSuccess;

        return AuthLayout(
          maxWidth: 1500,
          header: const Center(child: BrandLogo(size: 56)),
          footer: AuthFooterLink(
            question: l10n.get('auth.forgot.remembered'),
            action: l10n.get('auth.login.submit'),
            onPressed: () =>
                Navigator.pushReplacementNamed(context, '/login'),
          ),
          child: AppCard(
            padding: const EdgeInsets.all(28),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(l10n.get('auth.forgot.title'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimaryOf(context))),
                  const SizedBox(height: 6),
                  Text(l10n.get('auth.forgot.subtitle'),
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
                    controller: _email,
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
                  if (sent)
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD1FAE5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.mark_email_read_outlined,
                              color: Color(0xFF047857)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(l10n.get('auth.forgot.sent_banner'),
                                style: const TextStyle(
                                    fontSize: 13, color: Color(0xFF065F46))),
                          ),
                        ],
                      ),
                    ),
                  PrimaryButton(
                    text: isLoading
                        ? l10n.get('auth.forgot.sending')
                        : (sent
                            ? l10n.get('auth.forgot.resend')
                            : l10n.get('auth.forgot.send')),
                    icon: isLoading ? null : Icons.send_outlined,
                    iconAfter: true,
                    onPressed: isLoading ? () {} : _handleResetPassword,
                  ),
                  const SizedBox(height: 12),
                  SecondaryButton(
                    text: l10n.get('auth.forgot.back'),
                    icon: Icons.arrow_back,
                    onPressed: () =>
                        Navigator.pushReplacementNamed(context, '/login'),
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
