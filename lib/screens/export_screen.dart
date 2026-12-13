import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../core/bloc/profile/profile_bloc.dart';
import '../core/bloc/warranty/warranty_bloc.dart';
import '../core/l10n/app_localizations.dart';
import '../core/models/warranty_item.dart';
import '../core/services/export_service.dart';
import '../core/services/local_storage_service.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/widgets.dart';

/// Екран експорту даних у PDF або CSV (Рис. 11 з Лаб 2).
class ExportScreen extends StatefulWidget {
  const ExportScreen({super.key});

  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends State<ExportScreen> {
  bool _isPdf = true;
  bool _isExporting = false;
  late final TextEditingController _fileNameController;
  int _rangeSelection = 0; // 0 = Всі товари, 1 = Лише активні гарантії
  bool _includeReceiptScans = true;
  bool _includeTechDetails = true;

  bool _fieldTitleCategory = true;
  bool _fieldDatePrice = true;
  bool _fieldWarrantyStatus = true;
  bool _fieldSerialBrand = true;

  @override
  void initState() {
    super.initState();
    _fileNameController =
        TextEditingController(text: 'Moi_pokupky_2026-11-23.pdf');
  }

  @override
  void dispose() {
    _fileNameController.dispose();
    super.dispose();
  }

  int get _selectedFieldCount =>
      (_fieldTitleCategory ? 1 : 0) +
      (_fieldDatePrice ? 1 : 0) +
      (_fieldWarrantyStatus ? 1 : 0) +
      (_fieldSerialBrand ? 1 : 0);

  void _setFormat(bool pdf) {
    setState(() {
      _isPdf = pdf;
      final current = _fileNameController.text.trim();
      if (pdf && current.endsWith('.csv')) {
        _fileNameController.text =
            '${current.substring(0, current.length - 4)}.pdf';
      } else if (!pdf && current.endsWith('.pdf')) {
        _fileNameController.text =
            '${current.substring(0, current.length - 4)}.csv';
      }
    });
  }

  Future<void> _handleExport({
    required List<WarrantyItem> items,
    required String ownerName,
  }) async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    final l10n = context.l10n;
    try {
      final savedTarget = await ExportService.exportReport(
        items: items,
        options: ExportOptions(
          isPdf: _isPdf,
          fileName: _fileNameController.text,
          ownerName: ownerName,
          includeReceiptScans: _includeReceiptScans,
          includeTechDetails: _includeTechDetails,
          fieldTitleCategory: _fieldTitleCategory,
          fieldDatePrice: _fieldDatePrice,
          fieldWarrantyStatus: _fieldWarrantyStatus,
          fieldSerialBrand: _fieldSerialBrand,
        ),
        l10n: l10n,
      );
      final now = DateTime.now();
      final dateStr =
          '${now.day.toString().padLeft(2, '0')}.${now.month.toString().padLeft(2, '0')}.${now.year}';
      await LocalStorageService.instance.setLastExportDate(dateStr);
      if (!mounted) return;
      showAppToast(
        context,
        l10n.get('export.toast.title', params: {
          'format': _isPdf ? 'PDF' : 'CSV',
          'count': '${items.length}',
        }),
        subtitle: l10n.get('export.toast.subtitle',
            params: {'file': savedTarget}),
      );
    } catch (e) {
      if (!mounted) return;
      showAppToast(
        context,
        l10n.get('export.toast.error'),
        subtitle: e.toString(),
        type: ToastType.error,
      );
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final ownerName = context.select<ProfileBloc, String>(
      (bloc) => bloc.state.fullName,
    );
    final surface = AppColors.surfaceOf(context);
    final field = AppColors.fieldOf(context);
    final border = AppColors.borderOf(context);
    final textPrimary = AppColors.textPrimaryOf(context);
    final textSecondary = AppColors.textSecondaryOf(context);
    final accent = AppColors.accentOf(context);
    final infoBg = AppColors.infoBgOf(context);

    return BlocBuilder<WarrantyBloc, WarrantyState>(
      builder: (context, state) {
        final totalCount = state.totalCount;
        final exportItems = _rangeSelection == 0
            ? state.allItems
            : state.allItems
                .where((i) => i.status == WarrantyStatus.active)
                .toList();
        final exportCount = exportItems.length;

        return AppShell(
          currentIndex: 0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: infoBg,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.picture_as_pdf_outlined,
                          color: accent, size: 26),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.get('export.title'),
                            style: TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                                color: textPrimary),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.get('export.subtitle'),
                            style:
                                TextStyle(fontSize: 13, color: textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              Text(
                l10n.get('export.format_title'),
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: textPrimary),
              ),
              const SizedBox(height: 10),

              _formatCard(
                selected: _isPdf,
                icon: Icons.picture_as_pdf,
                iconColor: AppColors.danger,
                title: l10n.get('export.pdf.title'),
                subtitle: l10n.get('export.pdf.subtitle'),
                badgeText: l10n.get('export.pdf.badge'),
                badgeColor: AppColors.danger,
                sizeText: l10n.get('export.pdf.size'),
                onTap: () => _setFormat(true),
              ),
              const SizedBox(height: 12),

              _formatCard(
                selected: !_isPdf,
                icon: Icons.table_chart_outlined,
                iconColor: accent,
                title: l10n.get('export.csv.title'),
                subtitle: l10n.get('export.csv.subtitle'),
                badgeText: l10n.get('export.csv.badge'),
                badgeColor: accent,
                sizeText: l10n.get('export.csv.size'),
                onTap: () => _setFormat(false),
              ),
              const SizedBox(height: 20),

              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: field,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          l10n.get('export.preview.title'),
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: textPrimary),
                        ),
                        const Spacer(),
                        Icon(Icons.circle, size: 7, color: accent),
                        const SizedBox(width: 5),
                        Text(
                          l10n.get('export.preview.ready'),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: accent,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 52,
                            decoration: BoxDecoration(
                              color: infoBg,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(Icons.description_outlined,
                                color: accent),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.get('export.preview.archive'),
                                  style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: textPrimary),
                                ),
                                Text(
                                  l10n.get('export.preview.owner', params: {
                                    'owner': ownerName,
                                    'count': '$exportCount',
                                  }),
                                  style: TextStyle(
                                      fontSize: 12, color: textSecondary),
                                ),
                                const SizedBox(height: 6),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: 1.0,
                                    minHeight: 4,
                                    color: accent,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  l10n.get('export.preview.encryption'),
                                  style: TextStyle(
                                      fontSize: 11, color: textSecondary),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              SectionCard(
                title: l10n.get('export.settings.title'),
                icon: Icons.tune,
                children: [
                  AppTextField(
                    label: l10n.get('export.settings.filename'),
                    controller: _fileNameController,
                    prefixIcon: Icons.edit_outlined,
                  ),
                  SegmentedSelector(
                    label: l10n.get('export.settings.range'),
                    options: [
                      l10n.get('export.settings.range_all',
                          params: {'count': '$totalCount'}),
                      l10n.get('export.settings.range_active'),
                    ],
                    icons: const [
                      Icons.inventory_2_outlined,
                      Icons.verified_outlined,
                    ],
                    selected: _rangeSelection,
                    onChanged: (idx) => setState(() => _rangeSelection = idx),
                  ),
                  SettingSwitchTile(
                    title: l10n.get('export.settings.scans'),
                    subtitle: l10n.get('export.settings.scans_sub'),
                    value: _includeReceiptScans,
                    onChanged: (v) =>
                        setState(() => _includeReceiptScans = v),
                  ),
                  SettingSwitchTile(
                    title: l10n.get('export.settings.tech'),
                    subtitle: l10n.get('export.settings.tech_sub'),
                    value: _includeTechDetails,
                    onChanged: (v) => setState(() => _includeTechDetails = v),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              AppCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Text(
                          l10n.get('export.fields.title'),
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: textPrimary),
                        ),
                        const Spacer(),
                        Text(
                          l10n.get('export.fields.selected',
                              params: {'count': '$_selectedFieldCount'}),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _fieldCheckboxTile(
                      label: l10n.get('export.fields.title_cat'),
                      icon: Icons.category_outlined,
                      value: _fieldTitleCategory,
                      onChanged: (v) =>
                          setState(() => _fieldTitleCategory = v),
                    ),
                    _fieldCheckboxTile(
                      label: l10n.get('export.fields.date_price'),
                      icon: Icons.payments_outlined,
                      value: _fieldDatePrice,
                      onChanged: (v) => setState(() => _fieldDatePrice = v),
                    ),
                    _fieldCheckboxTile(
                      label: l10n.get('export.fields.status'),
                      icon: Icons.verified_user_outlined,
                      value: _fieldWarrantyStatus,
                      onChanged: (v) =>
                          setState(() => _fieldWarrantyStatus = v),
                    ),
                    _fieldCheckboxTile(
                      label: l10n.get('export.fields.serial'),
                      icon: Icons.qr_code_2_outlined,
                      value: _fieldSerialBrand,
                      onChanged: (v) => setState(() => _fieldSerialBrand = v),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              PrimaryButton(
                text: _isExporting
                    ? l10n.get('export.btn.exporting')
                    : l10n.get('export.btn.download',
                        params: {'format': _isPdf ? 'PDF' : 'CSV'}),
                icon: Icons.download_outlined,
                onPressed: _isExporting
                    ? null
                    : () => _handleExport(
                          items: exportItems,
                          ownerName: ownerName,
                        ),
              ),
              const SizedBox(height: 10),
              SecondaryButton(
                text: l10n.get('common.cancel'),
                onPressed: () => Navigator.pop(context),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: field,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.lock_outline, size: 16, color: textSecondary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.get('export.footer_note'),
                        style: TextStyle(fontSize: 11, color: textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _formatCard({
    required bool selected,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required String badgeText,
    required Color badgeColor,
    required String sizeText,
    required VoidCallback onTap,
  }) {
    final surface = AppColors.surfaceOf(context);
    final border = AppColors.borderOf(context);
    final textPrimary = AppColors.textPrimaryOf(context);
    final textSecondary = AppColors.textSecondaryOf(context);
    final accent = AppColors.accentOf(context);

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? accent : border,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: textPrimary)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: TextStyle(fontSize: 12, color: textSecondary)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: badgeColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          badgeText,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: badgeColor,
                          ),
                        ),
                      ),
                      Text(
                        sizeText,
                        style: TextStyle(fontSize: 11, color: textSecondary),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Icon(
              selected ? Icons.check_circle : Icons.radio_button_off,
              color: selected ? accent : border,
            ),
          ],
        ),
      ),
    );
  }

  Widget _fieldCheckboxTile({
    required String label,
    required IconData icon,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.fieldOf(context),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: LabeledCheckbox(
              value: value,
              onChanged: onChanged,
              label: Text(
                label,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimaryOf(context)),
              ),
            ),
          ),
          Icon(icon, size: 18, color: AppColors.textSecondaryOf(context)),
        ],
      ),
    );
  }
}
