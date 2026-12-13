import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../core/bloc/media/media_upload_bloc.dart';
import '../core/bloc/warranty/warranty_bloc.dart';
import '../core/models/warranty_item.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/widgets.dart';

/// Екран перегляду деталей товару та завантаження чеків у Supabase Storage
/// із збереженням посилань у підколекцію Firestore `warranties/{id}/documents` (Рис. 7, Лаб 6 Завдання 8).
class WarrantyDetailScreen extends StatelessWidget {
  final String? warrantyId;

  const WarrantyDetailScreen({super.key, this.warrantyId});

  Future<void> _pickAndUploadReceipt(
    BuildContext context,
    WarrantyItem item,
  ) async {
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf', 'webp'],
    );

    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (bytes.isEmpty) {
      if (context.mounted) {
        showAppToast(
          context,
          'Не вдалося прочитати байти файлу',
          type: ToastType.error,
        );
      }
      return;
    }

    if (!context.mounted) return;
    context.read<MediaUploadBloc>().add(
          UploadReceiptFileEvent(
            warrantyId: item.id,
            bytes: bytes,
            fileName: picked.name,
          ),
        );
  }

  void _showDocumentPreviewDialog(
    BuildContext context,
    WarrantyItem item,
    WarrantyDocument doc,
  ) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    InfoChip(label: doc.typeBadge),
                    const Spacer(),
                    Text(doc.fileSize,
                        style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondaryOf(ctx))),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  doc.title,
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimaryOf(ctx)),
                ),
                const SizedBox(height: 16),
                if (doc.fileUrl != null &&
                    doc.fileUrl!.startsWith('https://') &&
                    doc.isImage) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      constraints: const BoxConstraints(maxHeight: 340),
                      color: AppColors.fieldOf(ctx),
                      child: Image.network(
                        doc.fileUrl!,
                        fit: BoxFit.contain,
                        loadingBuilder: (c, child, progress) {
                          if (progress == null) return child;
                          return const SizedBox(
                            height: 180,
                            child: Center(child: CircularProgressIndicator()),
                          );
                        },
                        errorBuilder: (_, __, ___) => const Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            'Не вдалося завантажити зображення за URL із Supabase Storage.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.fieldOf(ctx),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.borderOf(ctx)),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.receipt_long,
                          size: 40, color: AppColors.accentOf(ctx)),
                      const SizedBox(height: 8),
                      Text(
                        item.store,
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: AppColors.textPrimaryOf(ctx)),
                      ),
                      const Divider(height: 22),
                      _receiptRow(ctx, 'Товар:', item.title),
                      _receiptRow(ctx, 'Модель:', item.model),
                      _receiptRow(ctx, 'Серійний №:', item.serialNumber),
                      _receiptRow(ctx, 'Дата купівлі:', item.purchaseDate),
                      _receiptRow(ctx, 'Гарантія:',
                          '${item.warrantyDuration} ${item.warrantyUnit} (${item.endLabel})'),
                      if (doc.fileUrl != null && doc.fileUrl!.isNotEmpty)
                        _receiptRow(ctx, 'URL сховища:', doc.fileUrl!),
                      const Divider(height: 22),
                      _receiptRow(ctx, 'СУМА ДО СПЛАТИ:', item.price,
                          bold: true),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Icon(Icons.verified,
                        size: 16, color: AppColors.success),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        doc.verificationNote,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.success,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                PrimaryButton(
                  text: 'Закрити перегляд',
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _receiptRow(BuildContext context, String label, String value,
      {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: 12, color: AppColors.textSecondaryOf(context))),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: bold ? 14 : 12,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
                color: AppColors.textPrimaryOf(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final routeArg = ModalRoute.of(context)?.settings.arguments;
    final targetId = warrantyId ??
        (routeArg is String
            ? routeArg
            : (routeArg is WarrantyItem ? routeArg.id : null));

    return BlocListener<MediaUploadBloc, MediaUploadState>(
      listener: (context, mediaState) {
        if (mediaState is ReceiptUploadSuccessState) {
          context.read<MediaUploadBloc>().add(const ResetMediaUploadEvent());
          context.read<WarrantyBloc>().add(const LoadWarrantiesEvent());
          showAppToast(
            context,
            'Чек завантажено у Supabase Storage!',
            subtitle: mediaState.document.title,
          );
        } else if (mediaState is MediaUploadErrorState) {
          showAppToast(context, mediaState.message, type: ToastType.error);
          context.read<MediaUploadBloc>().add(const ResetMediaUploadEvent());
        }
      },
      child: BlocBuilder<WarrantyBloc, WarrantyState>(
        builder: (context, state) {
          final item = state.findById(targetId) ??
              (state.allItems.isNotEmpty ? state.allItems.first : null);

          if (item == null) {
            return Scaffold(
              appBar: AppBar(title: const Text('Warranty Details')),
              body: const Center(child: Text('Товар не знайдено')),
            );
          }

          final statusColor = item.status.color;
          final percentLeft =
              ((1.0 - item.progress).clamp(0.0, 1.0) * 100).round();
          final bg = AppColors.bgOf(context);
          final surface = AppColors.surfaceOf(context);
          final field = AppColors.fieldOf(context);
          final border = AppColors.borderOf(context);
          final textPrimary = AppColors.textPrimaryOf(context);
          final textSecondary = AppColors.textSecondaryOf(context);
          final accent = AppColors.accentOf(context);

          return Scaffold(
            backgroundColor: bg,
            body: Column(
              children: [
                Container(
                  color: surface,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  child: SafeArea(
                    bottom: false,
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 960),
                        child: Row(
                          children: [
                            IconButton(
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(Icons.arrow_back),
                              tooltip: 'Назад',
                            ),
                            const SizedBox(width: 4),
                            const BrandLogo(size: 32),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Warranty Details',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: textPrimary),
                              ),
                            ),
                            IconButton(
                              onPressed: () =>
                                  Navigator.pushNamed(context, '/profile'),
                              icon: const CircleAvatar(
                                radius: 16,
                                backgroundColor: AppColors.accent,
                                child: Icon(Icons.person,
                                    size: 18, color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 48),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 960),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Text(
                                  '${item.category}  /  ',
                                  style: TextStyle(
                                      fontSize: 13, color: textSecondary),
                                ),
                                Expanded(
                                  child: Text(
                                    item.title,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: textPrimary,
                                    ),
                                  ),
                                ),
                                const InfoChip(
                                  label: 'Firestore Sync',
                                  icon: Icons.cloud_done_outlined,
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // Картка товару
                            AppCard(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        width: 68,
                                        height: 68,
                                        decoration: BoxDecoration(
                                          color: field,
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          border: Border.all(color: border),
                                        ),
                                        child: Icon(item.icon,
                                            size: 34, color: accent),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Wrap(
                                              spacing: 8,
                                              runSpacing: 4,
                                              crossAxisAlignment:
                                                  WrapCrossAlignment.center,
                                              children: [
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                      horizontal: 8,
                                                      vertical: 3),
                                                  decoration: BoxDecoration(
                                                    color: field,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            6),
                                                  ),
                                                  child: Text(
                                                    'Модель: ${item.model.isEmpty ? "—" : item.model.split(' ').first}',
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: textSecondary,
                                                    ),
                                                  ),
                                                ),
                                                Text(
                                                  'ID #${item.id.length > 8 ? item.id.substring(0, 8) : item.id}',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    color: textSecondary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              item.title,
                                              style: TextStyle(
                                                fontSize: 21,
                                                fontWeight: FontWeight.w800,
                                                color: textPrimary,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'S/N: ${item.serialNumber} • Виробник: ${item.manufacturer}',
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 20),

                                  Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: field,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Вартість придбання',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: textSecondary,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                item.price,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 22,
                                                  fontWeight: FontWeight.w900,
                                                  color: textPrimary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.end,
                                            children: [
                                              Text(
                                                'Дата та магазин',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: textSecondary,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                item.purchaseDate,
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w700,
                                                  color: textPrimary,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(Icons.storefront,
                                                      size: 13, color: accent),
                                                  const SizedBox(width: 4),
                                                  Flexible(
                                                    child: Text(
                                                      item.store,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      textAlign:
                                                          TextAlign.right,
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: accent,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 16),

                                  Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color:
                                          statusColor.withValues(alpha: 0.10),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                          color: statusColor.withValues(
                                              alpha: 0.35)),
                                    ),
                                    child: Column(
                                      children: [
                                        Row(
                                          children: [
                                            Icon(Icons.verified_user_outlined,
                                                color: statusColor, size: 22),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    item.status.displayName,
                                                    style: TextStyle(
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color: statusColor,
                                                    ),
                                                  ),
                                                  Text(
                                                    '${item.statusLabel} (${item.endLabel})',
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color: textSecondary,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                      vertical: 4),
                                              decoration: BoxDecoration(
                                                color: statusColor.withValues(
                                                    alpha: 0.16),
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                              ),
                                              child: Text(
                                                '$percentLeft% терміну',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                  color: statusColor,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          child: LinearProgressIndicator(
                                            value: (1.0 - item.progress)
                                                .clamp(0.05, 1.0),
                                            minHeight: 7,
                                            backgroundColor: surface,
                                            color: statusColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (item.notes.isNotEmpty) ...[
                                    const SizedBox(height: 14),
                                    Text(
                                      'Примітки: ${item.notes}',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: textSecondary,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),

                            // Секція Чеки та фіскальні документи (Supabase Storage)
                            AppCard(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      Icon(Icons.receipt_long_outlined,
                                          color: accent, size: 22),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          'Чеки та фіскальні документи (Supabase Storage)',
                                          style: TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.w800,
                                            color: textPrimary,
                                          ),
                                        ),
                                      ),
                                      InfoChip(
                                        label:
                                            '${item.documents.length} документи',
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),

                                  if (item.documents.isEmpty)
                                    Container(
                                      padding: const EdgeInsets.all(20),
                                      decoration: BoxDecoration(
                                        color: field,
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Center(
                                        child: Text(
                                          'До цього товару ще не прикріплено жодного чека чи гарантійного талона.',
                                          style:
                                              TextStyle(color: textSecondary),
                                        ),
                                      ),
                                    )
                                  else
                                    ListView.separated(
                                      shrinkWrap: true,
                                      physics:
                                          const NeverScrollableScrollPhysics(),
                                      itemCount: item.documents.length,
                                      separatorBuilder: (_, __) =>
                                          const SizedBox(height: 14),
                                      itemBuilder: (context, index) {
                                        final doc = item.documents[index];
                                        final isPdf =
                                            doc.typeBadge.contains('PDF');
                                        final hasNetworkImage =
                                            doc.fileUrl != null &&
                                                doc.fileUrl!
                                                    .startsWith('https://') &&
                                                doc.isImage;
                                        return Container(
                                          padding: const EdgeInsets.all(16),
                                          decoration: BoxDecoration(
                                            color: field,
                                            borderRadius:
                                                BorderRadius.circular(14),
                                            border: Border.all(color: border),
                                          ),
                                          child: Column(
                                            children: [
                                              Row(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  ClipRRect(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            10),
                                                    child: Container(
                                                      width: 56,
                                                      height: 68,
                                                      color: surface,
                                                      child: hasNetworkImage
                                                          ? Image.network(
                                                              doc.fileUrl!,
                                                              fit: BoxFit.cover,
                                                              errorBuilder: (_,
                                                                      __,
                                                                      ___) =>
                                                                  Icon(
                                                                Icons
                                                                    .image_outlined,
                                                                color: accent,
                                                                size: 28,
                                                              ),
                                                            )
                                                          : Icon(
                                                              isPdf
                                                                  ? Icons
                                                                      .picture_as_pdf_outlined
                                                                  : Icons
                                                                      .image_outlined,
                                                              color: isPdf
                                                                  ? AppColors
                                                                      .danger
                                                                  : accent,
                                                              size: 28,
                                                            ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 14),
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        Row(
                                                          children: [
                                                            Container(
                                                              padding:
                                                                  const EdgeInsets
                                                                      .symmetric(
                                                                horizontal: 8,
                                                                vertical: 2,
                                                              ),
                                                              decoration:
                                                                  BoxDecoration(
                                                                color: AppColors
                                                                    .infoBgOf(
                                                                        context),
                                                                borderRadius:
                                                                    BorderRadius
                                                                        .circular(
                                                                            6),
                                                              ),
                                                              child: Text(
                                                                doc.typeBadge,
                                                                style:
                                                                    TextStyle(
                                                                  fontSize: 10,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w800,
                                                                  color: accent,
                                                                ),
                                                              ),
                                                            ),
                                                            const Spacer(),
                                                            Text(
                                                              doc.fileSize,
                                                              style: TextStyle(
                                                                fontSize: 12,
                                                                color:
                                                                    textSecondary,
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                        const SizedBox(
                                                            height: 6),
                                                        Text(
                                                          doc.title,
                                                          style: TextStyle(
                                                            fontSize: 14,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                            color: textPrimary,
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                            height: 2),
                                                        Text(
                                                          'Додано: ${doc.addedDate}',
                                                          style: TextStyle(
                                                            fontSize: 12,
                                                            color:
                                                                textSecondary,
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                            height: 6),
                                                        Container(
                                                          padding:
                                                              const EdgeInsets
                                                                  .symmetric(
                                                            horizontal: 8,
                                                            vertical: 3,
                                                          ),
                                                          decoration:
                                                              BoxDecoration(
                                                            color: AppColors
                                                                .success
                                                                .withValues(
                                                                    alpha:
                                                                        0.14),
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        6),
                                                          ),
                                                          child: Row(
                                                            mainAxisSize:
                                                                MainAxisSize
                                                                    .min,
                                                            children: [
                                                              const Icon(
                                                                Icons
                                                                    .verified_outlined,
                                                                size: 13,
                                                                color: AppColors
                                                                    .success,
                                                              ),
                                                              const SizedBox(
                                                                  width: 4),
                                                              Text(
                                                                doc.verificationNote,
                                                                style:
                                                                    const TextStyle(
                                                                  fontSize: 11,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w600,
                                                                  color: AppColors
                                                                      .success,
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 12),
                                              Row(
                                                children: [
                                                  OutlinedButton.icon(
                                                    onPressed: () =>
                                                        _showDocumentPreviewDialog(
                                                            context, item, doc),
                                                    icon: const Icon(
                                                        Icons
                                                            .visibility_outlined,
                                                        size: 16),
                                                    label: const Text(
                                                        'Переглянути',
                                                        style: TextStyle(
                                                            fontSize: 12)),
                                                  ),
                                                  const Spacer(),
                                                  IconButton(
                                                    tooltip:
                                                        'Видалити чек із хмари',
                                                    onPressed: () {
                                                      context
                                                          .read<WarrantyBloc>()
                                                          .add(
                                                            DeleteDocumentEvent(
                                                              warrantyId:
                                                                  item.id,
                                                              documentId:
                                                                  doc.id,
                                                              storagePath: doc
                                                                  .storagePath,
                                                            ),
                                                          );
                                                    },
                                                    icon: Icon(
                                                      Icons.delete_outline,
                                                      size: 20,
                                                      color: textSecondary,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                  const SizedBox(height: 20),

                                  // Зона завантаження нового чека у Supabase Storage
                                  BlocBuilder<MediaUploadBloc,
                                      MediaUploadState>(
                                    builder: (context, mediaState) {
                                      final isUploading =
                                          mediaState is MediaUploadingState;
                                      return Container(
                                        padding: const EdgeInsets.all(24),
                                        decoration: BoxDecoration(
                                          color: field,
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          border: Border.all(
                                              color: accent.withValues(
                                                  alpha: 0.4)),
                                        ),
                                        child: Column(
                                          children: [
                                            Container(
                                              width: 48,
                                              height: 48,
                                              decoration: BoxDecoration(
                                                color: surface,
                                                shape: BoxShape.circle,
                                              ),
                                              child: Icon(
                                                Icons.cloud_upload_outlined,
                                                color: accent,
                                                size: 24,
                                              ),
                                            ),
                                            const SizedBox(height: 12),
                                            Text(
                                              isUploading
                                                  ? 'Завантаження: ${mediaState.fileName}'
                                                  : 'Додати новий чек або талон у Supabase Storage',
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w800,
                                                color: textPrimary,
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                            if (isUploading) ...[
                                              ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                                child: LinearProgressIndicator(
                                                  value: mediaState.progress,
                                                  minHeight: 7,
                                                ),
                                              ),
                                              const SizedBox(height: 8),
                                              Text(
                                                '${(mediaState.progress * 100).round()}%',
                                                style: TextStyle(
                                                    fontSize: 12,
                                                    color: textSecondary),
                                              ),
                                            ] else ...[
                                              Text(
                                                'Виберіть скан або фото чека з вашого пристрою\nФормати: JPG, PNG, WEBP, PDF до 10 МБ',
                                                textAlign: TextAlign.center,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: textSecondary,
                                                ),
                                              ),
                                              const SizedBox(height: 16),
                                              PrimaryButton(
                                                text:
                                                    'Вибрати файл і завантажити у хмару',
                                                icon: Icons
                                                    .cloud_upload_outlined,
                                                height: 44,
                                                onPressed: () =>
                                                    _pickAndUploadReceipt(
                                                        context, item),
                                              ),
                                            ],
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                  const SizedBox(height: 20),

                                  Row(
                                    children: [
                                      Expanded(
                                        flex: 3,
                                        child: SecondaryButton(
                                          text: 'Редагувати дані товару',
                                          icon: Icons.edit_outlined,
                                          height: 44,
                                          onPressed: () => Navigator.pushNamed(
                                            context,
                                            '/warranty/form',
                                            arguments: item,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        flex: 2,
                                        child: DangerButton(
                                          text: 'Видалити',
                                          icon: Icons.delete_outline,
                                          onPressed: () async {
                                            final deleted =
                                                await showDeleteWarrantyDialog(
                                                    context, item);
                                            if (deleted == true &&
                                                context.mounted) {
                                              Navigator.pop(context);
                                            }
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Center(
                                    child: TextButton.icon(
                                      onPressed: () => Navigator.pop(context),
                                      icon: const Icon(Icons.arrow_back,
                                          size: 16),
                                      label: const Text('Повернутися назад'),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
