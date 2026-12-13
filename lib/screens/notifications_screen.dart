import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../core/bloc/notification/notification_bloc.dart';
import '../core/bloc/warranty/warranty_bloc.dart';
import '../core/l10n/app_localizations.dart';
import '../core/models/warranty_item.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/widgets.dart';

/// Екран сповіщень про гарантію та синхронізацію даних (Рис. 9 та Рис. 10 з Лаб 2).
/// Демонструє використання CustomScrollView із SliverToBoxAdapter та SliverList.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return AppShell(
      currentIndex: 1,
      useScrollView: false,
      child: BlocBuilder<NotificationBloc, NotificationState>(
        builder: (context, state) {
          final items = state.filteredNotifications;

          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Верхній заголовок "Сповіщення 3 нових" + "Позначити всі як прочитані"
                      Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Wrap(
                            spacing: 10,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              const Icon(Icons.notifications_active_outlined,
                                  color: AppColors.accent, size: 26),
                              Text(
                                l10n.get('notifications.title'),
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              if (state.unreadCount > 0)
                                InfoChip(
                                  label: l10n.get('notifications.new_count',
                                      params: {'count': '${state.unreadCount}'}),
                                  color: AppColors.accentOf(context),
                                  background: AppColors.infoBgOf(context),
                                ),
                            ],
                          ),
                          Wrap(
                            spacing: 6,
                            children: [
                              TextButton.icon(
                                onPressed: () {
                                  final warranties = context
                                      .read<WarrantyBloc>()
                                      .state
                                      .allItems;
                                  context
                                      .read<NotificationBloc>()
                                      .add(SyncNotificationsEvent(warranties));
                                  showAppToast(context,
                                      'Сповіщення синхронізовано з Cloud Firestore');
                                },
                                icon: const Icon(Icons.cloud_sync_outlined,
                                    size: 18),
                                label: const Text('Синхронізувати'),
                              ),
                              TextButton.icon(
                                onPressed: state.unreadCount == 0
                                    ? null
                                    : () {
                                        context.read<NotificationBloc>().add(
                                            const MarkAllNotificationsReadEvent());
                                        showAppToast(
                                            context,
                                            l10n.get(
                                                'notifications.mark_all_toast'));
                                      },
                                icon: const Icon(Icons.done_all, size: 18),
                                label:
                                    Text(l10n.get('notifications.mark_all_read')),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Вкладки фільтрації сповіщень
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          SelectableChip(
                            label: l10n.get('notifications.tab.all',
                                params: {'count': '${state.totalCount}'}),
                            selected:
                                state.selectedTab == NotificationFilterTab.all,
                            onTap: () => context.read<NotificationBloc>().add(
                                const SelectNotificationTabEvent(
                                    NotificationFilterTab.all)),
                          ),
                          SelectableChip(
                            label: l10n.get('notifications.tab.important',
                                params: {'count': '${state.importantCount}'}),
                            selected: state.selectedTab ==
                                NotificationFilterTab.important,
                            onTap: () => context.read<NotificationBloc>().add(
                                const SelectNotificationTabEvent(
                                    NotificationFilterTab.important)),
                          ),
                          SelectableChip(
                            label: l10n.get('notifications.tab.unread',
                                params: {'count': '${state.unreadCount}'}),
                            selected: state.selectedTab ==
                                NotificationFilterTab.unread,
                            onTap: () => context.read<NotificationBloc>().add(
                                const SelectNotificationTabEvent(
                                    NotificationFilterTab.unread)),
                          ),
                          SelectableChip(
                            label: l10n.get('notifications.tab.read',
                                params: {'count': '${state.readCount}'}),
                            selected:
                                state.selectedTab == NotificationFilterTab.read,
                            onTap: () => context.read<NotificationBloc>().add(
                                const SelectNotificationTabEvent(
                                    NotificationFilterTab.read)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              if (items.isEmpty)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverToBoxAdapter(
                    child: AppCard(
                      child: Center(
                        child: Text(
                          l10n.get('notifications.empty'),
                          style: const TextStyle(color: AppColors.textSecondary),
                        ),
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 80),
                  sliver: SliverList.separated(
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      final notification = items[index];
                      return _NotificationCard(item: notification);
                    },
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  final NotificationItem item;

  const _NotificationCard({required this.item});

  (Color, IconData) get _style {
    switch (item.severity) {
      case NotificationSeverity.warning:
        return (AppColors.warning, Icons.shield_outlined);
      case NotificationSeverity.critical:
        return (AppColors.danger, Icons.warning_amber_rounded);
      case NotificationSeverity.expired:
        return (AppColors.textSecondary, Icons.inventory_2_outlined);
      case NotificationSeverity.synced:
        return (AppColors.success, Icons.cloud_done_outlined);
      case NotificationSeverity.backup:
        return (AppColors.info, Icons.save_outlined);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (accentColor, iconData) = _style;
    final surface = AppColors.surfaceOf(context);
    final border = AppColors.borderOf(context);
    final textPrimary = AppColors.textPrimaryOf(context);
    final textSecondary = AppColors.textSecondaryOf(context);
    final accent = AppColors.accentOf(context);
    final topBadge = l10n.notificationTopBadge(item);

    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
        boxShadow: const [
          BoxShadow(
              color: Color(0x14000000), blurRadius: 10, offset: Offset(0, 4)),
        ],
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Ліва кольорова смужка індикації
            Container(
              width: 5,
              decoration: BoxDecoration(
                color: accentColor,
                borderRadius:
                    const BorderRadius.horizontal(left: Radius.circular(16)),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: accentColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(iconData, color: accentColor, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (topBadge != null) ...[
                                Text(
                                  topBadge,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: accentColor,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                                const SizedBox(height: 2),
                              ],
                              Text(
                                l10n.notificationTitle(item),
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!item.isRead)
                          Padding(
                            padding: const EdgeInsets.only(top: 6, right: 8),
                            child: Icon(Icons.circle, size: 9, color: accent),
                          ),
                        IconButton(
                          tooltip: l10n.get('notifications.delete_tooltip'),
                          constraints: const BoxConstraints(),
                          padding: EdgeInsets.zero,
                          onPressed: () {
                            context
                                .read<NotificationBloc>()
                                .add(DeleteNotificationEvent(item.id));
                          },
                          icon: Icon(
                            Icons.delete_outline,
                            size: 19,
                            color: textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      l10n.notificationMessage(item),
                      style: TextStyle(
                        fontSize: 13,
                        color: textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Icon(Icons.access_time, size: 14, color: textSecondary),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            l10n.notificationTime(item),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () {
                            context
                                .read<NotificationBloc>()
                                .add(MarkNotificationReadEvent(item.id));
                            if (item.warrantyId != null) {
                              Navigator.pushNamed(
                                context,
                                '/warranty/detail',
                                arguments: item.warrantyId,
                              );
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: accentColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              l10n.notificationAction(item),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: accentColor,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
