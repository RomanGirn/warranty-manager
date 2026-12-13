import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/notification/notification_bloc.dart';
import '../config/app_config.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
import 'brand.dart';
import 'chips.dart';

class _NavDef {
  final String labelKey;
  final IconData icon;
  final IconData activeIcon;
  final String? route;
  final bool badge;
  const _NavDef(this.labelKey, this.icon, this.activeIcon, this.route,
      {this.badge = false});
}

/// Page frame for logged-in screens. Navigation lives in a top bar.
class AppShell extends StatelessWidget {
  final int currentIndex;
  final Widget child;
  final Widget? floatingActionButton;
  final bool useScrollView;

  /// Same content width on every logged-in screen.
  static const double maxContentWidth = 1400;

  const AppShell({
    super.key,
    required this.currentIndex,
    required this.child,
    this.floatingActionButton,
    this.useScrollView = true,
  });

  static const _items = [
    _NavDef('nav.home', Icons.home_outlined, Icons.home_rounded, '/home'),
    _NavDef('nav.notifications', Icons.notifications_none, Icons.notifications,
        '/notifications',
        badge: true),
    _NavDef('nav.profile', Icons.person_outline, Icons.person, '/profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: floatingActionButton,
      body: Column(
        children: [
          _TopBar(currentIndex: currentIndex, maxWidth: AppShell.maxContentWidth),
          Expanded(
            child: useScrollView
                ? SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 96),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                            maxWidth: AppShell.maxContentWidth),
                        child: child,
                      ),
                    ),
                  )
                : Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                          maxWidth: AppShell.maxContentWidth),
                      child: child,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final int currentIndex;
  final double maxWidth;
  const _TopBar({required this.currentIndex, required this.maxWidth});

  @override
  Widget build(BuildContext context) {
    final unreadCount = context.select<NotificationBloc, int>(
      (bloc) => bloc.state.unreadCount,
    );

    return Material(
      color: AppColors.surfaceOf(context),
      elevation: 0,
      child: Container(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.borderOf(context))),
        ),
        child: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: LayoutBuilder(builder: (context, c) {
                final compact = c.maxWidth < 720;
                return SizedBox(
                  height: 64,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: currentIndex == 0
                                  ? null
                                  : () => Navigator.pushReplacementNamed(
                                      context, '/home'),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const BrandLogo(size: 36),
                                  if (c.maxWidth >= 520) ...[
                                    const SizedBox(width: 12),
                                    Flexible(
                                      child: Text(
                                        context.tr('app.title'),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                          color:
                                              AppColors.textPrimaryOf(context),
                                        ),
                                      ),
                                    ),
                                  ],
                                  if (AppConfig.instance.showEnvBanner) ...[
                                    const SizedBox(width: 8),
                                    InfoChip(
                                      label: AppConfig.instance.envLabel,
                                      icon: Icons.bug_report_outlined,
                                      color: AppColors.warning,
                                      background: AppColors.warning
                                          .withValues(alpha: 0.16),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                        for (var i = 0; i < AppShell._items.length; i++)
                          _NavButton(
                            def: AppShell._items[i],
                            selected: i == currentIndex,
                            compact: compact,
                            showBadge:
                                AppShell._items[i].badge && unreadCount > 0,
                          ),
                        if (c.maxWidth >= 900) ...[
                          const SizedBox(width: 12),
                          InfoChip(
                            label: context.tr('common.sync_status'),
                            icon: Icons.cloud_done_outlined,
                            color: AppColors.info,
                            background: AppColors.infoBgOf(context),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final _NavDef def;
  final bool selected;
  final bool compact;
  final bool showBadge;
  const _NavButton({
    required this.def,
    required this.selected,
    required this.compact,
    required this.showBadge,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? AppColors.accentOf(context)
        : AppColors.textSecondaryOf(context);
    final icon = Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(selected ? def.activeIcon : def.icon, size: 22, color: color),
        if (showBadge)
          Positioned(
            right: -1,
            top: -1,
            child: Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                  color: AppColors.danger, shape: BoxShape.circle),
            ),
          ),
      ],
    );

    final label = context.tr(def.labelKey);

    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Tooltip(
        message: label,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: (selected || def.route == null)
              ? null
              : () => Navigator.pushReplacementNamed(context, def.route!),
          child: Container(
            padding: EdgeInsets.symmetric(
                horizontal: compact ? 10 : 14, vertical: 9),
            decoration: BoxDecoration(
              color: selected ? AppColors.fieldOf(context) : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                icon,
                if (!compact) ...[
                  const SizedBox(width: 8),
                  Text(label,
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: color)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
