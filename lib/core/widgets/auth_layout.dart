import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Centered, scrollable page used by login / registration / password recovery.
class AuthLayout extends StatelessWidget {
  final Widget? header;
  final Widget child;
  final Widget? footer;
  final double maxWidth;
  final EdgeInsetsGeometry padding;
  final double headerSpacing;
  final double footerSpacing;

  const AuthLayout({
    super.key,
    required this.child,
    this.header,
    this.footer,
    this.maxWidth = 480,
    this.padding = const EdgeInsets.all(24),
    this.headerSpacing = 24,
    this.footerSpacing = 24,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? const [Color(0xFF172038), AppColors.backgroundDark]
                : const [Color(0xFFEEF0FF), AppColors.background],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: padding,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (header != null) ...[header!, SizedBox(height: headerSpacing)],
                    child,
                    if (footer != null) ...[SizedBox(height: footerSpacing), footer!],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Питання? Дія" line under the card.
class AuthFooterLink extends StatelessWidget {
  final String question;
  final String action;
  final VoidCallback onPressed;
  final bool compact;

  const AuthFooterLink({
    super.key,
    required this.question,
    required this.action,
    required this.onPressed,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      runSpacing: 4,
      children: [
        Text(question,
            style: TextStyle(
                fontSize: 14, color: AppColors.textSecondaryOf(context))),
        TextButton(
          style: compact
              ? TextButton.styleFrom(
                  minimumSize: Size.zero,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                )
              : null,
          onPressed: onPressed,
          child: Text(action,
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.accentOf(context))),
        ),
      ],
    );
  }
}
