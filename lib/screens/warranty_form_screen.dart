import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../core/bloc/warranty/create_warranty_bloc.dart';
import '../core/bloc/warranty/update_warranty_bloc.dart';
import '../core/bloc/warranty/warranty_bloc.dart';
import '../core/data/mock_data.dart';
import '../core/models/warranty_item.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/app_formatters.dart';
import '../core/widgets/widgets.dart';

/// Екран створення та редагування товару і гарантії (Рис. 5 з Лаб 2).
/// Керується окремими BLoC: CreateWarrantyBloc та UpdateWarrantyBloc (Лаб 6, Завдання 7).
class WarrantyFormScreen extends StatefulWidget {
  final WarrantyItem? initialItem;

  const WarrantyFormScreen({super.key, this.initialItem});

  @override
  State<WarrantyFormScreen> createState() => _WarrantyFormScreenState();
}

class _WarrantyFormScreenState extends State<WarrantyFormScreen> {
  final _formKey = GlobalKey<FormState>();

  WarrantyItem? _editingItem;
  bool _initialized = false;

  late final TextEditingController _titleController;
  late final TextEditingController _manufacturerController;
  late final TextEditingController _modelController;
  late final TextEditingController _serialController;
  late final TextEditingController _purchaseDateController;
  late final TextEditingController _storeController;
  late final TextEditingController _priceController;
  late final TextEditingController _durationController;
  late final TextEditingController _notesController;

  String _category = MockData.categories.first;
  String _currency = '₴ UAH';
  String _warrantyUnit = 'місяців';

  // Вибраний із пристрою файл чека для завантаження у Supabase Storage
  Uint8List? _pickedReceiptBytes;
  String? _pickedReceiptName;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final arg = ModalRoute.of(context)?.settings.arguments;
    _editingItem = widget.initialItem ?? (arg is WarrantyItem ? arg : null);
    final item = _editingItem;

    final todayStr = AppFormatters.today();

    _titleController = TextEditingController(text: item?.title ?? '');
    _category = (item != null && MockData.categories.contains(item.category))
        ? item.category
        : MockData.categories.first;
    _manufacturerController =
        TextEditingController(text: item?.manufacturer ?? 'Apple Inc.');
    _modelController = TextEditingController(text: item?.model ?? '');
    _serialController = TextEditingController(text: item?.serialNumber ?? '');
    _purchaseDateController =
        TextEditingController(text: item?.purchaseDate ?? todayStr);
    _storeController =
        TextEditingController(text: item?.store ?? 'Rozetka / Comfy');
    _priceController = TextEditingController(
      text: item != null ? item.priceValue.toStringAsFixed(2) : '',
    );
    _currency = item?.currency ?? '₴ UAH';
    _durationController =
        TextEditingController(text: (item?.warrantyDuration ?? 12).toString());
    _warrantyUnit = item?.warrantyUnit ?? 'місяців';
    _notesController = TextEditingController(text: item?.notes ?? '');
  }

  @override
  void dispose() {
    for (final c in [
      _titleController,
      _manufacturerController,
      _modelController,
      _serialController,
      _purchaseDateController,
      _storeController,
      _priceController,
      _durationController,
      _notesController,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickReceiptFile() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf', 'webp'],
    );
    if (file != null) {
      final bytes = await file.readAsBytes();
      if (bytes.isNotEmpty) {
        setState(() {
          _pickedReceiptBytes = bytes;
          _pickedReceiptName = file.name;
        });
        if (!mounted) return;
        showAppToast(
          context,
          'Файл чека вибрано для завантаження',
          subtitle: file.name,
        );
      }
    }
  }

  void _handleSave() {
    if (!_formKey.currentState!.validate()) return;

    final rawPrice = double.tryParse(
            _priceController.text.replaceAll(' ', '').replaceAll(',', '.')) ??
        0.0;
    final symbol = _currency.split(' ').first;
    final formattedPrice = '${rawPrice.round()} $symbol';
    final duration = int.tryParse(_durationController.text.trim()) ?? 12;

    final metrics = WarrantyItem.calculateWarrantyMetrics(
      purchaseDateStr: _purchaseDateController.text.trim(),
      duration: duration,
      unit: _warrantyUnit,
    );

    final isEdit = _editingItem != null;

    final preparedItem = WarrantyItem(
      id: _editingItem?.id ?? '',
      userId: _editingItem?.userId ?? '',
      category: _category,
      title: _titleController.text.trim(),
      manufacturer: _manufacturerController.text.trim(),
      model: _modelController.text.trim(),
      serialNumber: _serialController.text.trim(),
      purchaseDate: _purchaseDateController.text.trim(),
      store: _storeController.text.trim(),
      priceValue: rawPrice,
      currency: _currency,
      price: formattedPrice,
      warrantyDuration: duration,
      warrantyUnit: _warrantyUnit,
      notes: _notesController.text.trim(),
      icon: WarrantyItem.iconForCategory(_category),
      documentTitle: _editingItem?.documentTitle,
      documentNote: _editingItem?.documentNote,
      documentNoteIcon: _editingItem?.documentNoteIcon,
      documentNoteColor: _editingItem?.documentNoteColor,
      documents: _editingItem?.documents ?? const [],
      statusLabel: metrics.statusLabel,
      endLabel: metrics.endLabel,
      daysRemaining: metrics.daysRemaining,
      progress: metrics.progress,
      status: metrics.status,
    );

    if (isEdit) {
      context.read<UpdateWarrantyBloc>().add(
            UpdateWarrantySubmitted(
              item: preparedItem,
              newReceiptBytes: _pickedReceiptBytes,
              newReceiptFileName: _pickedReceiptName,
            ),
          );
    } else {
      context.read<CreateWarrantyBloc>().add(
            CreateWarrantySubmitted(
              item: preparedItem,
              receiptBytes: _pickedReceiptBytes,
              receiptFileName: _pickedReceiptName,
            ),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = _editingItem != null;
    final pageTitle = isEdit ? 'Редагувати товар' : 'Додати новий товар';
    final metrics = WarrantyItem.calculateWarrantyMetrics(
      purchaseDateStr: _purchaseDateController.text.trim(),
      duration: int.tryParse(_durationController.text.trim()) ?? 12,
      unit: _warrantyUnit,
    );

    return MultiBlocListener(
      listeners: [
        BlocListener<CreateWarrantyBloc, CreateWarrantyState>(
          listener: (context, state) {
            if (state is WarrantyCreateSuccessState) {
              context.read<CreateWarrantyBloc>().add(const CreateWarrantyReset());
              context.read<WarrantyBloc>().add(const LoadWarrantiesEvent());
              showAppToast(
                context,
                'Товар збережено у Cloud Firestore!',
                subtitle: state.createdItem.title,
              );
              Navigator.pop(context);
            } else if (state is WarrantyCreateErrorState) {
              showAppToast(context, state.message, type: ToastType.error);
            }
          },
        ),
        BlocListener<UpdateWarrantyBloc, UpdateWarrantyState>(
          listener: (context, state) {
            if (state is WarrantyUpdateSuccessState) {
              context.read<UpdateWarrantyBloc>().add(const UpdateWarrantyReset());
              context.read<WarrantyBloc>().add(const LoadWarrantiesEvent());
              showAppToast(
                context,
                'Зміни оновлено у Cloud Firestore!',
                subtitle: state.updatedItem.title,
              );
              Navigator.pop(context);
            } else if (state is WarrantyUpdateErrorState) {
              showAppToast(context, state.message, type: ToastType.error);
            }
          },
        ),
      ],
      child: BlocBuilder<CreateWarrantyBloc, CreateWarrantyState>(
        builder: (context, createState) {
          return BlocBuilder<UpdateWarrantyBloc, UpdateWarrantyState>(
            builder: (context, updateState) {
              final isBusy = createState is WarrantyCreatingState ||
                  updateState is WarrantyUpdatingState;
              final busyLabel = createState is WarrantyCreatingState
                  ? createState.statusText
                  : (updateState is WarrantyUpdatingState
                      ? updateState.statusText
                      : '');

              return AppShell(
                currentIndex: 0,
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (isBusy) ...[
                        AppCard(
                          padding: const EdgeInsets.all(14),
                          color: AppColors.infoBgOf(context),
                          child: Row(
                            children: [
                              const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  busyLabel,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimaryOf(context),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Верхній рядок заголовка і кнопок дій (Рис. 5)
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 10,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    pageTitle,
                                    style: TextStyle(
                                      fontSize: 26,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textPrimaryOf(context),
                                    ),
                                  ),
                                  InfoChip(
                                    label: metrics.statusLabel,
                                    icon: Icons.verified_user_outlined,
                                    color: metrics.status.color,
                                    background: metrics.status.color
                                        .withValues(alpha: 0.14),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Оновіть відомості про пристрій, умови гарантійного договору або прикріплені фіскальні чеки.',
                                style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondaryOf(context)),
                              ),
                            ],
                          ),
                          Wrap(
                            spacing: 10,
                            runSpacing: 8,
                            children: [
                              OutlinedButton(
                                onPressed:
                                    isBusy ? null : () => Navigator.pop(context),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(110, 44),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12)),
                                ),
                                child: const Text('Скасувати'),
                              ),
                              if (isEdit)
                                OutlinedButton.icon(
                                  onPressed: isBusy
                                      ? null
                                      : () async {
                                          final deleted =
                                              await showDeleteWarrantyDialog(
                                                  context, _editingItem!);
                                          if (deleted == true &&
                                              context.mounted) {
                                            Navigator.pop(context);
                                          }
                                        },
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor:
                                        AppColors.dangerTextOf(context),
                                    side: BorderSide(
                                        color: AppColors.danger
                                            .withValues(alpha: 0.4)),
                                    backgroundColor:
                                        AppColors.dangerBgOf(context),
                                    minimumSize: const Size(140, 44),
                                    shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12)),
                                  ),
                                  icon:
                                      const Icon(Icons.delete_outline, size: 18),
                                  label: const Text('Видалити товар'),
                                ),
                              ElevatedButton.icon(
                                onPressed: isBusy ? null : _handleSave,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.accent,
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size(170, 44),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12)),
                                ),
                                icon: Icon(
                                  isBusy
                                      ? Icons.hourglass_top
                                      : Icons.cloud_done_outlined,
                                  size: 18,
                                ),
                                label: Text(isBusy
                                    ? 'Збереження...'
                                    : (isEdit
                                        ? 'Зберегти зміни'
                                        : 'Створити запис')),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      LayoutBuilder(
                        builder: (context, constraints) {
                          final isWide = constraints.maxWidth >= 900;
                          final leftCol = _buildLeftColumn();
                          final rightCol = _buildRightColumn(isEdit, metrics);

                          if (isWide) {
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(flex: 7, child: leftCol),
                                const SizedBox(width: 20),
                                Expanded(flex: 4, child: rightCol),
                              ],
                            );
                          }
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              leftCol,
                              const SizedBox(height: 20),
                              rightCol,
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildLeftColumn() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionCard(
          title: 'Основна інформація',
          icon: Icons.devices_outlined,
          children: [
            AppTextField(
              label: 'НАЗВА ТОВАРУ',
              hint: 'Наприклад, Apple iPhone 15 Pro Max',
              controller: _titleController,
              onChanged: (_) => setState(() {}),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Введіть назву товару'
                  : null,
            ),
            FormRow(
              children: [
                AppDropdown(
                  label: 'КАТЕГОРІЯ',
                  value: _category,
                  options: MockData.categories,
                  onChanged: (v) => setState(() => _category = v),
                ),
                AppTextField(
                  label: 'ВИРОБНИК',
                  hint: 'Apple Inc.',
                  controller: _manufacturerController,
                ),
              ],
            ),
            FormRow(
              children: [
                AppTextField(
                  label: 'МОДЕЛЬ',
                  hint: 'A2849',
                  controller: _modelController,
                  bottomSpacing: 0,
                ),
                AppTextField(
                  label: 'СЕРІЙНИЙ НОМЕР (S/N)',
                  hint: 'F2LX90P10M',
                  controller: _serialController,
                  onChanged: (_) => setState(() {}),
                  bottomSpacing: 0,
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 20),
        SectionCard(
          title: 'Покупка та гарантія',
          icon: Icons.verified_outlined,
          children: [
            FormRow(
              children: [
                AppTextField(
                  label: 'ДАТА ПРИДБАННЯ (дд.мм.рррр)',
                  hint: '15.09.2024',
                  controller: _purchaseDateController,
                  onChanged: (_) => setState(() {}),
                  suffix: Icon(Icons.calendar_today_outlined,
                      size: 18, color: AppColors.textSecondaryOf(context)),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Вкажіть дату придбання'
                      : null,
                ),
                AppTextField(
                  label: 'МАГАЗИН / МІСЦЕ КУПІВЛІ',
                  hint: 'iStore Київ, ТРЦ Ocean Plaza',
                  controller: _storeController,
                  suffix: Icon(Icons.storefront_outlined,
                      size: 18, color: AppColors.textSecondaryOf(context)),
                ),
              ],
            ),
            FormRow(
              children: [
                AppTextField(
                  label: 'ВАРТІСТЬ ТОВАРУ',
                  hint: '48999.00',
                  controller: _priceController,
                  keyboardType: TextInputType.number,
                ),
                AppDropdown(
                  label: 'ВАЛЮТА',
                  value: _currency,
                  options: const ['₴ UAH', '\$ USD', '€ EUR'],
                  onChanged: (v) => setState(() => _currency = v),
                ),
              ],
            ),
            FormRow(
              children: [
                AppTextField(
                  label: 'ГАРАНТІЙНИЙ ТЕРМІН',
                  hint: '12',
                  controller: _durationController,
                  onChanged: (_) => setState(() {}),
                  keyboardType: TextInputType.number,
                ),
                AppDropdown(
                  label: 'ОДИНИЦЯ ТЕРМІНУ',
                  value: _warrantyUnit,
                  options: const ['місяців', 'років', 'днів'],
                  onChanged: (v) => setState(() => _warrantyUnit = v),
                ),
              ],
            ),
            AppTextField(
              label: 'ОПИС / КОМЕНТАРІ ТА ПРИМІТКИ',
              hint: 'Додаткові умови гарантії або комплектація...',
              controller: _notesController,
              bottomSpacing: 0,
            ),
          ],
        ),
        const SizedBox(height: 16),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          color: AppColors.fieldOf(context),
          child: Row(
            children: [
              Icon(Icons.cloud_done_outlined,
                  color: AppColors.accentOf(context), size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Хмарна синхронізація Cloud Firestore & Supabase Storage',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimaryOf(context)),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Запис про товар зберігається в колекції warranties у Cloud Firestore, а файл чека завантажується у Supabase Storage.',
                      style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondaryOf(context)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRightColumn(
    bool isEdit,
    ({
      WarrantyStatus status,
      String statusLabel,
      String endLabel,
      int daysRemaining,
      double progress,
    }) metrics,
  ) {
    final previewTitle = _titleController.text.trim().isEmpty
        ? 'Новий пристрій'
        : _titleController.text.trim();
    final previewSerial = _serialController.text.trim().isEmpty
        ? 'Не вказано'
        : _serialController.text.trim();
    final field = AppColors.fieldOf(context);
    final surface = AppColors.surfaceOf(context);
    final border = AppColors.borderOf(context);
    final textPrimary = AppColors.textPrimaryOf(context);
    final textSecondary = AppColors.textSecondaryOf(context);
    final accent = AppColors.accentOf(context);
    final dangerBg = AppColors.dangerBgOf(context);
    final dangerText = AppColors.dangerTextOf(context);
    final percentLeft = ((1.0 - metrics.progress).clamp(0.0, 1.0) * 100).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'КАРТКА ПРИСТРОЮ',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: textSecondary,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const Spacer(),
                  InfoChip(
                    label: isEdit ? 'Firestore' : 'Новий запис',
                    color: AppColors.success,
                    background: AppColors.success.withValues(alpha: 0.14),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: field,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child:
                        Icon(WarrantyItem.iconForCategory(_category), color: accent),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          previewTitle,
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: textPrimary),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'S/N: $previewSerial',
                          style: TextStyle(fontSize: 12, color: textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Text('Залишилось гарантії:',
                      style: TextStyle(fontSize: 12, color: textSecondary)),
                  const Spacer(),
                  Text('${metrics.daysRemaining} дн. ($percentLeft%)',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: textPrimary)),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: (1.0 - metrics.progress).clamp(0.05, 1.0),
                  minHeight: 6,
                  backgroundColor: border,
                  color: metrics.status.color,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Flexible(
                    child: Text('Куплено: ${_purchaseDateController.text}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, color: textSecondary)),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(metrics.endLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                        style: TextStyle(fontSize: 11, color: textSecondary)),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Прикріплення реального файлу чека (Supabase Storage)
        AppCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.receipt_long_outlined, size: 18, color: accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Чек / талон (Supabase Storage)',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: textPrimary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: field,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 42,
                          height: 48,
                          decoration: BoxDecoration(
                            color: surface,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            _pickedReceiptName != null
                                ? Icons.check_circle_outline
                                : Icons.cloud_upload_outlined,
                            color: _pickedReceiptName != null
                                ? AppColors.success
                                : accent,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _pickedReceiptName ??
                                    _editingItem?.documentTitle ??
                                    'Файл чека не вибрано',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: textPrimary),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _pickedReceiptBytes != null
                                    ? '${(_pickedReceiptBytes!.length / 1024).toStringAsFixed(1)} KB • Готово до завантаження'
                                    : 'Підтримуються JPG, PNG, PDF',
                                style: TextStyle(
                                    fontSize: 11, color: textSecondary),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _pickReceiptFile,
                      icon: const Icon(Icons.upload_file_outlined, size: 16),
                      label: Text(_pickedReceiptName == null
                          ? 'Вибрати файл чека з пристрою'
                          : 'Замінити вибраний файл'),
                    ),
                  ],
                ),
              ),
              if (isEdit && _editingItem!.documents.isNotEmpty) ...[
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed: () => Navigator.pushNamed(
                    context,
                    '/warranty/detail',
                    arguments: _editingItem!.id,
                  ),
                  icon: const Icon(Icons.visibility_outlined, size: 16),
                  label: Text(
                      'Переглянути всі документи (${_editingItem!.documents.length})'),
                ),
              ],
            ],
          ),
        ),

        if (isEdit) ...[
          const SizedBox(height: 20),
          AppCard(
            padding: const EdgeInsets.all(20),
            color: dangerBg,
            borderColor: AppColors.danger.withValues(alpha: 0.35),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded,
                        color: AppColors.danger, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Небезпечна зона',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: dangerText,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Видалення товару видалить запис із Cloud Firestore та прикріплені файли чеків із Supabase Storage.',
                  style: TextStyle(fontSize: 12, color: dangerText),
                ),
                const SizedBox(height: 14),
                DangerButton(
                  text: 'Видалити товар з бази даних',
                  icon: Icons.delete_forever_outlined,
                  onPressed: () async {
                    final deleted = await showDeleteWarrantyDialog(
                        context, _editingItem!);
                    if (deleted == true && context.mounted) {
                      Navigator.pop(context);
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
