import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../models/warranty_item.dart';
import '../theme/app_theme.dart';
import 'app_buttons.dart';
import 'app_card.dart';
import 'chips.dart';

/// Card for one purchase in the list or grid on the home screen.
class WarrantyCard extends StatelessWidget {
  final WarrantyItem item;
  final VoidCallback? onView;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const WarrantyCard({
    super.key,
    required this.item,
    this.onView,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final color = item.status.color;
    final expired = item.status == WarrantyStatus.expired;
    final textPrimary = AppColors.textPrimaryOf(context);
    final textSecondary = AppColors.textSecondaryOf(context);
    final accent = AppColors.accentOf(context);
    final fieldColor = AppColors.fieldOf(context);

    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                    color: fieldColor,
                    borderRadius: BorderRadius.circular(12)),
                child: Icon(item.icon, color: accent),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.category(item.category),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: accent)),
                    const SizedBox(height: 2),
                    Text(item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: textPrimary)),
                    const SizedBox(height: 2),
                    Text('${item.purchaseDate} • ${item.price}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13, color: textSecondary)),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: Icon(Icons.more_vert, color: textSecondary),
                tooltip: l10n.get('card.actions_tooltip'),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                onSelected: (action) {
                  if (action == 'view') onView?.call();
                  if (action == 'edit') onEdit?.call();
                  if (action == 'delete') onDelete?.call();
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'view',
                    child: Row(
                      children: [
                        Icon(Icons.visibility_outlined,
                            size: 18, color: textPrimary),
                        const SizedBox(width: 10),
                        Text(l10n.get('card.action.view')),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined, size: 18, color: accent),
                        const SizedBox(width: 10),
                        Text(l10n.get('card.action.edit')),
                      ],
                    ),
                  ),
                  const PopupMenuDivider(),
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        const Icon(Icons.delete_outline,
                            size: 18, color: AppColors.danger),
                        const SizedBox(width: 10),
                        Text(l10n.get('card.action.delete'),
                            style: const TextStyle(color: AppColors.danger)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (item.documentTitle != null) ...[
            const SizedBox(height: 14),
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onView,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: fieldColor,
                    borderRadius: BorderRadius.circular(12)),
                child: Row(
                  children: [
                    Icon(Icons.receipt_long_outlined,
                        size: 22, color: textSecondary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.documentTitle!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: textPrimary)),
                          if (item.documentNote != null) ...[
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                if (item.documentNoteIcon != null)
                                  Icon(item.documentNoteIcon,
                                      size: 13, color: item.documentNoteColor),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                      l10n.documentNote(item.documentNote!),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: item.documentNoteColor)),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    InfoChip(
                      label: l10n.get('card.receipt_chip'),
                      color: textSecondary,
                      background: AppColors.surfaceOf(context),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Icon(Icons.circle, size: 10, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.warrantyStatusLabel(item),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: color),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  l10n.warrantyEndLabel(item),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: TextStyle(fontSize: 12, color: textSecondary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: item.progress,
              minHeight: 6,
              backgroundColor: AppColors.borderOf(context),
              color: color,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: expired
                    ? SecondaryButton(
                        text: l10n.get('card.btn.archive_details'),
                        icon: Icons.history,
                        height: 42,
                        onPressed: onView)
                    : PrimaryButton(
                        text: l10n.get('common.view'),
                        icon: Icons.visibility_outlined,
                        height: 42,
                        onPressed: onView),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: SecondaryButton(
                  text: expired
                      ? l10n.get('card.btn.extend')
                      : l10n.get('common.edit'),
                  icon: expired ? Icons.refresh : Icons.edit_outlined,
                  height: 42,
                  onPressed: onEdit,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
