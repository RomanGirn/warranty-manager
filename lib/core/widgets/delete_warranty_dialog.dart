import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/warranty/warranty_bloc.dart';
import '../l10n/app_localizations.dart';
import '../models/warranty_item.dart';
import '../theme/app_theme.dart';
import 'app_toast.dart';
import 'form_widgets.dart';

/// Модальне вікно підтвердження видалення товару (Рис. 6 з Лаб 2).
Future<bool?> showDeleteWarrantyDialog(
  BuildContext context,
  WarrantyItem item,
) {
  return showDialog<bool>(
    context: context,
    builder: (ctx) => _DeleteWarrantyDialog(item: item),
  );
}

class _DeleteWarrantyDialog extends StatefulWidget {
  final WarrantyItem item;
  const _DeleteWarrantyDialog({required this.item});

  @override
  State<_DeleteWarrantyDialog> createState() => _DeleteWarrantyDialogState();
}

class _DeleteWarrantyDialogState extends State<_DeleteWarrantyDialog> {
  bool _confirmed = true;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final item = widget.item;
    final surface = AppColors.surfaceOf(context);
    final field = AppColors.fieldOf(context);
    final border = AppColors.borderOf(context);
    final textPrimary = AppColors.textPrimaryOf(context);
    final textSecondary = AppColors.textSecondaryOf(context);
    final dangerBg = AppColors.dangerBgOf(context);
    final dangerText = AppColors.dangerTextOf(context);
    final isDark = AppColors.isDark(context);

    final receiptCount = item.documents.isNotEmpty
        ? item.documents.length
        : (item.documentTitle != null ? 1 : 0);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: surface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              decoration: BoxDecoration(
                color: dangerBg,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.circle, size: 8, color: AppColors.danger),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.get('delete_dialog.banner'),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: dangerText,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: () => Navigator.pop(context, false),
                    child: Icon(Icons.close, size: 18, color: dangerText),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
              child: Column(
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: dangerBg,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.delete_forever_outlined,
                          color: AppColors.danger,
                          size: 32,
                        ),
                      ),
                      Positioned(
                        right: -2,
                        bottom: -2,
                        child: Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: surface,
                            shape: BoxShape.circle,
                            border: Border.all(color: dangerBg, width: 2),
                          ),
                          child: const Center(
                            child: Text(
                              '!',
                              style: TextStyle(
                                color: AppColors.danger,
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.get('delete_dialog.title'),
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: field,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Text(
                          item.title,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.get('delete_dialog.serial',
                              params: {'serial': item.serialNumber}),
                          style: TextStyle(
                            fontSize: 12,
                            color: textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    l10n.get('delete_dialog.body',
                        params: {'title': item.title}),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.45,
                      color: textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: dangerBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark
                            ? AppColors.danger.withValues(alpha: 0.4)
                            : const Color(0xFFFECDD3),
                      ),
                    ),
                    child: LabeledCheckbox(
                      value: _confirmed,
                      onChanged: (v) => setState(() => _confirmed = v),
                      compact: true,
                      label: Text(
                        l10n.get('delete_dialog.confirm_checkbox'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: dangerText,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    alignment: WrapAlignment.center,
                    children: [
                      _miniBadge(
                          context,
                          Icons.receipt_long_outlined,
                          l10n.get('delete_dialog.badge.receipts',
                              params: {'count': '$receiptCount'})),
                      _miniBadge(context, Icons.notifications_active_outlined,
                          l10n.get('delete_dialog.badge.notifications')),
                      _miniBadge(context, Icons.cloud_off_outlined,
                          l10n.get('delete_dialog.badge.no_backup')),
                    ],
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _confirmed
                            ? const Color(0xFFDC2626)
                            : Colors.grey.shade600,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: !_confirmed
                          ? null
                          : () {
                              context
                                  .read<WarrantyBloc>()
                                  .add(DeleteWarrantyEvent(item.id));
                              Navigator.pop(context, true);
                              showAppToast(
                                context,
                                l10n.get('delete_dialog.toast'),
                                subtitle: item.title,
                              );
                            },
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: Text(
                        l10n.get('delete_dialog.btn.delete'),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    height: 42,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: textPrimary,
                        side: BorderSide(color: border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => Navigator.pop(context, false),
                      child: Text(
                        l10n.get('common.cancel'),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
              decoration: BoxDecoration(
                color: field,
                borderRadius:
                    const BorderRadius.vertical(bottom: Radius.circular(20)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.lock_outline, size: 13, color: textSecondary),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      l10n.get('delete_dialog.footer'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: textSecondary),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }

  Widget _miniBadge(BuildContext context, IconData icon, String label) {
    final textSecondary = AppColors.textSecondaryOf(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.fieldOf(context),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: textSecondary),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
