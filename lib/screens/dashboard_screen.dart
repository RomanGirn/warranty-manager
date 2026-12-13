import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../core/bloc/warranty/warranty_bloc.dart';
import '../core/models/warranty_item.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/widgets.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    final initialQuery = context.read<WarrantyBloc>().state.filter.query;
    _searchController = TextEditingController(text: initialQuery);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<WarrantyBloc, WarrantyState>(
      listenWhen: (prev, curr) =>
          (curr.toastMessage != null && curr.toastMessage != prev.toastMessage) ||
          (curr.errorMessage != null && curr.errorMessage != prev.errorMessage),
      listener: (context, state) {
        if (state.toastMessage != null) {
          showAppToast(context, state.toastMessage!);
        } else if (state.errorMessage != null) {
          showAppToast(context, state.errorMessage!, type: ToastType.error);
        }
      },
      builder: (context, state) {
        final items = state.filteredItems;
        final currentStatus = state.filter.status;
        final activeFiltersCount = state.filter.activeFilterCount;
        final accent = AppColors.accentOf(context);
        final textSecondary = AppColors.textSecondaryOf(context);

        return AppShell(
          currentIndex: 0,
          floatingActionButton: FloatingActionButton(
            backgroundColor: AppColors.accent,
            foregroundColor: Colors.white,
            shape: const CircleBorder(),
            onPressed: () => Navigator.pushNamed(context, '/warranty/form'),
            tooltip: 'Додати новий товар у Cloud Firestore',
            child: const Icon(Icons.add),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SummaryCard(
                title: 'Мої покупки',
                total: state.totalCount,
                active: state.activeCount,
                expired: state.expiredCount,
              ),
              const SizedBox(height: 20),

              // Пошук за назвою/брендом + кнопка відкриття Вікна фільтрації (Рис. 8)
              AppTextField(
                hint: 'Пошук товарів за назвою чи брендом...',
                prefixIcon: Icons.search,
                controller: _searchController,
                bottomSpacing: 14,
                onChanged: (v) =>
                    context.read<WarrantyBloc>().add(SearchWarrantiesEvent(v)),
                suffix: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (activeFiltersCount > 0)
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: InfoChip(
                          label: '$activeFiltersCount',
                          color: Colors.white,
                          background: AppColors.accent,
                        ),
                      ),
                    IconButton(
                      tooltip: 'Оновити з Cloud Firestore',
                      icon: Icon(Icons.cloud_sync_outlined,
                          size: 20, color: accent),
                      onPressed: () => context
                          .read<WarrantyBloc>()
                          .add(const LoadWarrantiesEvent()),
                    ),
                    IconButton(
                      tooltip: 'Розширена фільтрація та сортування',
                      icon: Icon(Icons.tune, size: 20, color: accent),
                      onPressed: () async {
                        await Navigator.pushNamed(context, '/filter');
                        if (!context.mounted) return;
                        _searchController.text =
                            context.read<WarrantyBloc>().state.filter.query;
                      },
                    ),
                  ],
                ),
              ),

              // Чіпси швидкої фільтрації за статусом гарантії
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  SelectableChip(
                    label: 'Всі (${state.totalCount})',
                    selected: currentStatus == null,
                    onTap: () => context
                        .read<WarrantyBloc>()
                        .add(const SelectStatusFilterEvent(null)),
                  ),
                  SelectableChip(
                    label: 'Активні (${state.activeCount})',
                    dotColor: AppColors.success,
                    selected: currentStatus == WarrantyStatus.active,
                    onTap: () => context.read<WarrantyBloc>().add(
                        const SelectStatusFilterEvent(WarrantyStatus.active)),
                  ),
                  SelectableChip(
                    label:
                        'Закінчуються (${state.allItems.where((i) => i.status == WarrantyStatus.expiring).length})',
                    dotColor: AppColors.warning,
                    selected: currentStatus == WarrantyStatus.expiring,
                    onTap: () => context.read<WarrantyBloc>().add(
                        const SelectStatusFilterEvent(WarrantyStatus.expiring)),
                  ),
                  SelectableChip(
                    label:
                        'Критичні (${state.allItems.where((i) => i.status == WarrantyStatus.critical).length})',
                    dotColor: AppColors.danger,
                    selected: currentStatus == WarrantyStatus.critical,
                    onTap: () => context.read<WarrantyBloc>().add(
                        const SelectStatusFilterEvent(WarrantyStatus.critical)),
                  ),
                  SelectableChip(
                    label: 'Закінчені (${state.expiredCount})',
                    dotColor: AppColors.textSecondary,
                    selected: currentStatus == WarrantyStatus.expired,
                    onTap: () => context.read<WarrantyBloc>().add(
                        const SelectStatusFilterEvent(WarrantyStatus.expired)),
                  ),
                  if (activeFiltersCount > 0)
                    TextButton.icon(
                      onPressed: () {
                        _searchController.clear();
                        context
                            .read<WarrantyBloc>()
                            .add(const ResetFilterEvent());
                      },
                      icon: const Icon(Icons.close, size: 15),
                      label: const Text('Скинути',
                          style: TextStyle(fontSize: 12)),
                    ),
                ],
              ),
              const SizedBox(height: 16),

              // Панель сортування + перемикач ListView / GridView + лічильник
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 6,
                children: [
                  PopupMenuButton<WarrantySortOption>(
                    tooltip: 'Змінити сортування',
                    onSelected: (opt) => context
                        .read<WarrantyBloc>()
                        .add(ChangeSortOptionEvent(opt)),
                    itemBuilder: (context) => WarrantySortOption.values
                        .map(
                          (opt) => PopupMenuItem<WarrantySortOption>(
                            value: opt,
                            child: Row(
                              children: [
                                Icon(
                                  state.filter.sortOption == opt
                                      ? Icons.radio_button_checked
                                      : Icons.radio_button_off,
                                  size: 16,
                                  color: state.filter.sortOption == opt
                                      ? accent
                                      : textSecondary,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(opt.label,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 13)),
                                ),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.swap_vert, size: 16, color: accent),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              state.filter.sortOption.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: accent,
                              ),
                            ),
                          ),
                          Icon(Icons.arrow_drop_down, size: 18, color: accent),
                        ],
                      ),
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: state.isGridView
                            ? 'Показати списком (ListView)'
                            : 'Показати сіткою (GridView)',
                        onPressed: () => context
                            .read<WarrantyBloc>()
                            .add(const ToggleViewModeEvent()),
                        icon: Icon(
                          state.isGridView
                              ? Icons.view_list_rounded
                              : Icons.grid_view_rounded,
                          size: 20,
                          color: accent,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Відображено: ${items.length} з ${state.totalCount}',
                        style: TextStyle(fontSize: 12, color: textSecondary),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),

              if (state.isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (state.allItems.isEmpty)
                AppCard(
                  child: Column(
                    children: [
                      Icon(Icons.cloud_queue_rounded,
                          size: 48, color: accent),
                      const SizedBox(height: 12),
                      Text(
                        'У Cloud Firestore ще немає ваших покупок',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimaryOf(context),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Додайте перший товар вручну або завантажте демонстраційний набір у колекцію warranties.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: textSecondary),
                      ),
                      const SizedBox(height: 18),
                      Wrap(
                        spacing: 12,
                        runSpacing: 10,
                        alignment: WrapAlignment.center,
                        children: [
                          SizedBox(
                            width: 220,
                            child: PrimaryButton(
                              text: 'Додати перший товар',
                              icon: Icons.add,
                              height: 44,
                              onPressed: () => Navigator.pushNamed(
                                  context, '/warranty/form'),
                            ),
                          ),
                          SizedBox(
                            width: 260,
                            child: SecondaryButton(
                              text: 'Заповнити демо-даними у Firestore',
                              icon: Icons.cloud_upload_outlined,
                              height: 44,
                              onPressed: () => context
                                  .read<WarrantyBloc>()
                                  .add(const SeedDemoWarrantiesEvent()),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                )
              else if (items.isEmpty)
                AppCard(
                  child: Column(
                    children: [
                      Icon(Icons.search_off_rounded,
                          size: 44, color: textSecondary),
                      const SizedBox(height: 10),
                      Text(
                        'Нічого не знайдено. Змініть пошуковий запит або фільтр.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: textSecondary),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () {
                          _searchController.clear();
                          context
                              .read<WarrantyBloc>()
                              .add(const ResetFilterEvent());
                        },
                        icon: const Icon(Icons.refresh, size: 16),
                        label: const Text('Скинути всі фільтри'),
                      ),
                    ],
                  ),
                )
              else if (state.isGridView)
                LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth < 860) {
                      return ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 16),
                        itemBuilder: (context, index) {
                          final item = items[index];
                          return WarrantyCard(
                            item: item,
                            onView: () => Navigator.pushNamed(
                              context,
                              '/warranty/detail',
                              arguments: item.id,
                            ),
                            onEdit: () => Navigator.pushNamed(
                              context,
                              '/warranty/form',
                              arguments: item,
                            ),
                            onDelete: () =>
                                showDeleteWarrantyDialog(context, item),
                          );
                        },
                      );
                    }
                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        mainAxisExtent: 316,
                      ),
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return WarrantyCard(
                          item: item,
                          onView: () => Navigator.pushNamed(
                            context,
                            '/warranty/detail',
                            arguments: item.id,
                          ),
                          onEdit: () => Navigator.pushNamed(
                            context,
                            '/warranty/form',
                            arguments: item,
                          ),
                          onDelete: () =>
                              showDeleteWarrantyDialog(context, item),
                        );
                      },
                    );
                  },
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return WarrantyCard(
                      item: item,
                      onView: () => Navigator.pushNamed(
                        context,
                        '/warranty/detail',
                        arguments: item.id,
                      ),
                      onEdit: () => Navigator.pushNamed(
                        context,
                        '/warranty/form',
                        arguments: item,
                      ),
                      onDelete: () => showDeleteWarrantyDialog(context, item),
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }
}
