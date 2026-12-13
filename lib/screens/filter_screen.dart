import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../core/bloc/warranty/warranty_bloc.dart';
import '../core/data/mock_data.dart';
import '../core/l10n/app_localizations.dart';
import '../core/models/warranty_item.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/widgets.dart';

/// Екран розширеної фільтрації та сортування товарів (Рис. 8 з Лаб 2).
class FilterScreen extends StatefulWidget {
  const FilterScreen({super.key});

  @override
  State<FilterScreen> createState() => _FilterScreenState();
}

class _FilterScreenState extends State<FilterScreen> {
  late TextEditingController _searchController;
  late TextEditingController _dateFromController;
  late TextEditingController _dateToController;

  late Set<String> _selectedCategories;
  WarrantyStatus? _selectedStatus;
  WarrantyDateRange _dateRange = WarrantyDateRange.allTime;
  WarrantySortOption _sortOption = WarrantySortOption.dateNewest;
  bool _onlyWithReceipts = false;

  @override
  void initState() {
    super.initState();
    final currentFilter = context.read<WarrantyBloc>().state.filter;
    _searchController = TextEditingController(text: currentFilter.query);
    _dateFromController = TextEditingController(text: currentFilter.dateFrom);
    _dateToController = TextEditingController(text: currentFilter.dateTo);
    _selectedCategories = Set<String>.from(currentFilter.categories);
    _selectedStatus = currentFilter.status;
    _dateRange = currentFilter.dateRange;
    _sortOption = currentFilter.sortOption;
    _onlyWithReceipts = currentFilter.onlyWithReceipts;
  }

  @override
  void dispose() {
    _searchController.dispose();
    _dateFromController.dispose();
    _dateToController.dispose();
    super.dispose();
  }

  WarrantyFilter get _draftFilter => WarrantyFilter(
        query: _searchController.text,
        categories: _selectedCategories,
        status: _selectedStatus,
        dateRange: _dateRange,
        dateFrom: _dateFromController.text,
        dateTo: _dateToController.text,
        sortOption: _sortOption,
        onlyWithReceipts: _onlyWithReceipts,
      );

  void _resetAll() {
    setState(() {
      _searchController.clear();
      _selectedCategories.clear();
      _selectedStatus = null;
      _dateRange = WarrantyDateRange.allTime;
      _dateFromController.text = '01.01.2021';
      _dateToController.text = '31.12.2026';
      _sortOption = WarrantySortOption.dateNewest;
      _onlyWithReceipts = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return BlocBuilder<WarrantyBloc, WarrantyState>(
      builder: (context, state) {
        final draft = _draftFilter;
        final previewItems =
            WarrantyBloc.applyFilterAndSort(state.allItems, draft);

        return AppShell(
          currentIndex: 0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Заголовок та кнопка скидання
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.infoBgOf(context),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.tune,
                        color: AppColors.accentOf(context), size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.get('filter.title'),
                          style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimaryOf(context)),
                        ),
                        Text(
                          l10n.get('filter.subtitle'),
                          style: TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondaryOf(context)),
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _resetAll,
                    icon: const Icon(Icons.refresh, size: 18),
                    label: Text(l10n.get('common.reset')),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Поле пошуку
              AppTextField(
                hint: l10n.get('filter.search_hint'),
                prefixIcon: Icons.search,
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                suffix: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                      ),
              ),

              // Інформаційний рядок кількості результатів
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.surfaceOf(context),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.borderOf(context)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.filter_list,
                        size: 18, color: AppColors.accentOf(context)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.get('filter.found',
                            params: {'count': '${previewItems.length}'}),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimaryOf(context)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    InfoChip(
                      label: l10n.get('filter.active_count',
                          params: {'count': '${draft.activeFilterCount}'}),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 1. Категорія (Множинний вибір)
              SectionCard(
                title: l10n.get('filter.sec.category'),
                icon: Icons.category_outlined,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: MockData.categories.map((cat) {
                      final count = state.allItems
                          .where((i) => i.category == cat)
                          .length;
                      final selected = _selectedCategories.contains(cat);
                      return SelectableChip(
                        label: '${l10n.category(cat)}  $count',
                        selected: selected,
                        onTap: () {
                          setState(() {
                            if (selected) {
                              _selectedCategories.remove(cat);
                            } else {
                              _selectedCategories.add(cat);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 2. Статус гарантії
              SectionCard(
                title: l10n.get('filter.sec.status'),
                icon: Icons.verified_user_outlined,
                children: [
                  _statusOptionTile(
                    label: l10n.get('filter.status.all'),
                    dotColor: AppColors.textSecondary,
                    count: state.allItems.length,
                    selected: _selectedStatus == null,
                    onTap: () => setState(() => _selectedStatus = null),
                  ),
                  _statusOptionTile(
                    label: l10n.get('status.active'),
                    dotColor: AppColors.success,
                    count: state.allItems
                        .where((i) => i.status == WarrantyStatus.active)
                        .length,
                    selected: _selectedStatus == WarrantyStatus.active,
                    onTap: () =>
                        setState(() => _selectedStatus = WarrantyStatus.active),
                  ),
                  _statusOptionTile(
                    label: l10n.get('status.expiring'),
                    dotColor: AppColors.warning,
                    count: state.allItems
                        .where((i) => i.status == WarrantyStatus.expiring)
                        .length,
                    selected: _selectedStatus == WarrantyStatus.expiring,
                    onTap: () => setState(
                        () => _selectedStatus = WarrantyStatus.expiring),
                  ),
                  _statusOptionTile(
                    label: l10n.get('status.critical'),
                    dotColor: AppColors.danger,
                    count: state.allItems
                        .where((i) => i.status == WarrantyStatus.critical)
                        .length,
                    selected: _selectedStatus == WarrantyStatus.critical,
                    onTap: () => setState(
                        () => _selectedStatus = WarrantyStatus.critical),
                  ),
                  _statusOptionTile(
                    label: l10n.get('status.expired'),
                    dotColor: AppColors.textSecondary,
                    count: state.allItems
                        .where((i) => i.status == WarrantyStatus.expired)
                        .length,
                    selected: _selectedStatus == WarrantyStatus.expired,
                    onTap: () => setState(
                        () => _selectedStatus = WarrantyStatus.expired),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 3. Діапазон дат придбання
              SectionCard(
                title: l10n.get('filter.sec.dates'),
                icon: Icons.date_range_outlined,
                children: [
                  SegmentedSelector(
                    label: l10n.get('filter.period_label'),
                    options: WarrantyDateRange.values
                        .map((e) => e.labelOf(l10n))
                        .toList(),
                    icons: const [
                      Icons.today_outlined,
                      Icons.calendar_month_outlined,
                      Icons.all_inclusive,
                    ],
                    selected: WarrantyDateRange.values.indexOf(_dateRange),
                    onChanged: (idx) {
                      setState(() {
                        _dateRange = WarrantyDateRange.values[idx];
                        if (_dateRange == WarrantyDateRange.thisYear) {
                          _dateFromController.text = '01.01.2024';
                          _dateToController.text = '31.12.2026';
                        } else if (_dateRange == WarrantyDateRange.lastMonth) {
                          _dateFromController.text = '01.09.2024';
                          _dateToController.text = '30.11.2026';
                        } else {
                          _dateFromController.text = '01.01.2021';
                          _dateToController.text = '31.12.2026';
                        }
                      });
                    },
                  ),
                  FormRow(
                    children: [
                      AppTextField(
                        label: l10n.get('filter.date_from'),
                        controller: _dateFromController,
                        prefixIcon: Icons.calendar_today_outlined,
                        bottomSpacing: 0,
                      ),
                      AppTextField(
                        label: l10n.get('filter.date_to'),
                        controller: _dateToController,
                        prefixIcon: Icons.calendar_today_outlined,
                        bottomSpacing: 0,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 4. Сортування
              SectionCard(
                title: l10n.get('filter.sec.sort'),
                icon: Icons.sort,
                children: WarrantySortOption.values.map((option) {
                  final selected = _sortOption == option;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => setState(() => _sortOption = option),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.infoBgOf(context)
                              : AppColors.fieldOf(context),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected
                                ? AppColors.accentOf(context)
                                : Colors.transparent,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              selected
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_off,
                              size: 18,
                              color: selected
                                  ? AppColors.accentOf(context)
                                  : AppColors.textSecondaryOf(context),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                option.labelOf(l10n),
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textPrimaryOf(context),
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // 5. Документи та чеки
              AppCard(
                padding: const EdgeInsets.all(18),
                child: SettingSwitchTile(
                  title: l10n.get('filter.sec.receipts'),
                  subtitle: l10n.get('filter.only_receipts'),
                  value: _onlyWithReceipts,
                  onChanged: (v) => setState(() => _onlyWithReceipts = v),
                ),
              ),
              const SizedBox(height: 16),

              // Попередній перегляд знайдених товарів за критеріями (Рис. 8)
              AppCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.get('filter.preview_title'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimaryOf(context)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          l10n.get('filter.results_count',
                              params: {'count': '${previewItems.length}'}),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.accentOf(context),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (previewItems.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Center(
                          child: Text(
                            l10n.get('filter.empty'),
                            style: TextStyle(
                                color: AppColors.textSecondaryOf(context)),
                          ),
                        ),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: previewItems.length,
                        separatorBuilder: (_, __) => const Divider(height: 16),
                        itemBuilder: (context, index) {
                          final item = previewItems[index];
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: AppColors.fieldOf(context),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(item.icon,
                                  color: AppColors.accentOf(context)),
                            ),
                            title: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    item.title,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color:
                                            AppColors.textPrimaryOf(context)),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Icon(Icons.circle,
                                    size: 8, color: item.status.color),
                              ],
                            ),
                            subtitle: Text(
                              '${l10n.get('filter.purchased_prefix', params: {'date': item.purchaseDate, 'store': item.store})}\n${l10n.warrantyStatusLabel(item)}',
                              style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondaryOf(context)),
                            ),
                            trailing: Text(
                              item.price,
                              style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimaryOf(context)),
                            ),
                            onTap: () => Navigator.pushNamed(
                              context,
                              '/warranty/detail',
                              arguments: item.id,
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              PrimaryButton(
                text: l10n.get('filter.apply_btn',
                    params: {'count': '${previewItems.length}'}),
                icon: Icons.check_circle_outline,
                onPressed: () {
                  context.read<WarrantyBloc>().add(ApplyFilterEvent(draft));
                  Navigator.pop(context);
                },
              ),
              const SizedBox(height: 8),
              Center(
                child: TextButton.icon(
                  onPressed: () {
                    _resetAll();
                    context.read<WarrantyBloc>().add(const ResetFilterEvent());
                  },
                  icon: const Icon(Icons.filter_alt_off_outlined, size: 16),
                  label: Text(l10n.get('dashboard.reset_all')),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _statusOptionTile({
    required String label,
    required Color dotColor,
    required int count,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.infoBgOf(context)
                : AppColors.fieldOf(context),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color:
                  selected ? AppColors.accentOf(context) : Colors.transparent,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
                size: 18,
                color: selected
                    ? AppColors.accentOf(context)
                    : AppColors.textSecondaryOf(context),
              ),
              const SizedBox(width: 10),
              Icon(Icons.circle, size: 9, color: dotColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textPrimaryOf(context),
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.surfaceOf(context),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimaryOf(context)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
