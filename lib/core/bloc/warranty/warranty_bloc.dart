import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../config/supabase_config.dart';
import '../../l10n/app_localizations.dart';
import '../../models/warranty_item.dart';
import '../../repositories/storage_repository.dart';
import '../../repositories/warranty_repository.dart';

enum WarrantySortOption {
  dateNewest('За датою придбання (спочатку нові)', 'sort.date_newest'),
  expiryCritical('За терміном гарантії (спочатку критичні)', 'sort.expiry_critical'),
  priceHighToLow('За вартістю (від більшої до меншої)', 'sort.price_high'),
  nameAZ('За назвою (А-Я)', 'sort.name_az');

  final String label;
  final String l10nKey;
  const WarrantySortOption(this.label, this.l10nKey);

  String labelOf(AppLocalizations l10n) => l10n.get(l10nKey);
}

enum WarrantyDateRange {
  lastMonth('Останній місяць', 'range.last_month'),
  thisYear('Цей рік', 'range.this_year'),
  allTime('За весь час', 'range.all_time');

  final String label;
  final String l10nKey;
  const WarrantyDateRange(this.label, this.l10nKey);

  String labelOf(AppLocalizations l10n) => l10n.get(l10nKey);
}

class WarrantyFilter {
  final String query;
  final Set<String> categories;
  final WarrantyStatus? status;
  final WarrantyDateRange dateRange;
  final String dateFrom;
  final String dateTo;
  final WarrantySortOption sortOption;
  final bool onlyWithReceipts;

  const WarrantyFilter({
    this.query = '',
    this.categories = const {},
    this.status,
    this.dateRange = WarrantyDateRange.allTime,
    this.dateFrom = '01.01.2021',
    this.dateTo = '31.12.2026',
    this.sortOption = WarrantySortOption.dateNewest,
    this.onlyWithReceipts = false,
  });

  int get activeFilterCount {
    int count = 0;
    if (query.trim().isNotEmpty) count++;
    if (categories.isNotEmpty) count++;
    if (status != null) count++;
    if (dateRange != WarrantyDateRange.allTime) count++;
    if (onlyWithReceipts) count++;
    return count;
  }

  WarrantyFilter copyWith({
    String? query,
    Set<String>? categories,
    WarrantyStatus? status,
    bool clearStatus = false,
    WarrantyDateRange? dateRange,
    String? dateFrom,
    String? dateTo,
    WarrantySortOption? sortOption,
    bool? onlyWithReceipts,
  }) {
    return WarrantyFilter(
      query: query ?? this.query,
      categories: categories ?? this.categories,
      status: clearStatus ? null : (status ?? this.status),
      dateRange: dateRange ?? this.dateRange,
      dateFrom: dateFrom ?? this.dateFrom,
      dateTo: dateTo ?? this.dateTo,
      sortOption: sortOption ?? this.sortOption,
      onlyWithReceipts: onlyWithReceipts ?? this.onlyWithReceipts,
    );
  }
}

// --- Події гарантійних товарів (Warranty Events) ---
abstract class WarrantyEvent {
  const WarrantyEvent();
}

class LoadWarrantiesEvent extends WarrantyEvent {
  const LoadWarrantiesEvent();
}

class StopWatchingWarrantiesEvent extends WarrantyEvent {
  const StopWatchingWarrantiesEvent();
}

class _WarrantiesStreamUpdatedEvent extends WarrantyEvent {
  final List<WarrantyItem> items;
  const _WarrantiesStreamUpdatedEvent(this.items);
}

class _WarrantiesStreamErrorEvent extends WarrantyEvent {
  final String message;
  const _WarrantiesStreamErrorEvent(this.message);
}

class SeedDemoWarrantiesEvent extends WarrantyEvent {
  const SeedDemoWarrantiesEvent();
}

class SearchWarrantiesEvent extends WarrantyEvent {
  final String query;
  const SearchWarrantiesEvent(this.query);
}

class SelectStatusFilterEvent extends WarrantyEvent {
  final WarrantyStatus? status;
  const SelectStatusFilterEvent(this.status);
}

class ChangeSortOptionEvent extends WarrantyEvent {
  final WarrantySortOption sortOption;
  const ChangeSortOptionEvent(this.sortOption);
}

class ToggleViewModeEvent extends WarrantyEvent {
  const ToggleViewModeEvent();
}

class ApplyFilterEvent extends WarrantyEvent {
  final WarrantyFilter filter;
  const ApplyFilterEvent(this.filter);
}

class ResetFilterEvent extends WarrantyEvent {
  const ResetFilterEvent();
}

class CreateWarrantyEvent extends WarrantyEvent {
  final WarrantyItem item;
  const CreateWarrantyEvent(this.item);
}

class UpdateWarrantyEvent extends WarrantyEvent {
  final WarrantyItem item;
  const UpdateWarrantyEvent(this.item);
}

class DeleteWarrantyEvent extends WarrantyEvent {
  final String id;
  const DeleteWarrantyEvent(this.id);
}

class AttachDocumentEvent extends WarrantyEvent {
  final String warrantyId;
  final WarrantyDocument document;
  const AttachDocumentEvent({required this.warrantyId, required this.document});
}

class DeleteDocumentEvent extends WarrantyEvent {
  final String warrantyId;
  final String documentId;
  final String? storagePath;
  const DeleteDocumentEvent({
    required this.warrantyId,
    required this.documentId,
    this.storagePath,
  });
}

// --- Стан списку гарантійних товарів (Warranty State) ---
class WarrantyState {
  final List<WarrantyItem> allItems;
  final List<WarrantyItem> filteredItems;
  final WarrantyFilter filter;
  final bool isGridView;
  final bool isLoading;
  final String? toastMessage;
  final String? errorMessage;

  const WarrantyState({
    this.allItems = const [],
    this.filteredItems = const [],
    this.filter = const WarrantyFilter(),
    this.isGridView = false,
    this.isLoading = false,
    this.toastMessage,
    this.errorMessage,
  });

  int get totalCount => allItems.length;
  int get activeCount =>
      allItems.where((i) => i.status == WarrantyStatus.active).length;
  int get expiringCount => allItems
      .where((i) =>
          i.status == WarrantyStatus.expiring ||
          i.status == WarrantyStatus.critical)
      .length;
  int get expiredCount =>
      allItems.where((i) => i.status == WarrantyStatus.expired).length;

  WarrantyItem? findById(String? id) {
    if (id == null) return null;
    for (final item in allItems) {
      if (item.id == id) return item;
    }
    return null;
  }

  WarrantyState copyWith({
    List<WarrantyItem>? allItems,
    List<WarrantyItem>? filteredItems,
    WarrantyFilter? filter,
    bool? isGridView,
    bool? isLoading,
    String? toastMessage,
    String? errorMessage,
    bool clearMessages = false,
  }) {
    return WarrantyState(
      allItems: allItems ?? this.allItems,
      filteredItems: filteredItems ?? this.filteredItems,
      filter: filter ?? this.filter,
      isGridView: isGridView ?? this.isGridView,
      isLoading: isLoading ?? this.isLoading,
      toastMessage:
          clearMessages ? null : (toastMessage ?? this.toastMessage),
      errorMessage:
          clearMessages ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// BLoC для завантаження списку товарів із Cloud Firestore, фільтрації, сортування
/// та керування документами (Лаб 6, Завдання 6–8).
class WarrantyBloc extends Bloc<WarrantyEvent, WarrantyState> {
  final WarrantyRepository _repository;
  final StorageRepository? _storageRepository;
  StreamSubscription<List<WarrantyItem>>? _warrantiesSubscription;

  WarrantyBloc({
    WarrantyRepository? repository,
    StorageRepository? storageRepository,
  })  : _repository = repository ?? FirestoreWarrantyRepository(),
        _storageRepository = storageRepository,
        super(const WarrantyState(isLoading: true)) {
    on<LoadWarrantiesEvent>(_onLoadWarranties);
    on<StopWatchingWarrantiesEvent>(_onStopWatchingWarranties);
    on<_WarrantiesStreamUpdatedEvent>(_onWarrantiesStreamUpdated);
    on<_WarrantiesStreamErrorEvent>(_onWarrantiesStreamError);
    on<SeedDemoWarrantiesEvent>(_onSeedDemoWarranties);
    on<SearchWarrantiesEvent>(_onSearchWarranties);
    on<SelectStatusFilterEvent>(_onSelectStatusFilter);
    on<ChangeSortOptionEvent>(_onChangeSortOption);
    on<ToggleViewModeEvent>(_onToggleViewMode);
    on<ApplyFilterEvent>(_onApplyFilter);
    on<ResetFilterEvent>(_onResetFilter);
    on<CreateWarrantyEvent>(_onCreateWarranty);
    on<UpdateWarrantyEvent>(_onUpdateWarranty);
    on<DeleteWarrantyEvent>(_onDeleteWarranty);
    on<AttachDocumentEvent>(_onAttachDocument);
    on<DeleteDocumentEvent>(_onDeleteDocument);
  }

  static List<WarrantyItem> applyFilterAndSort(
    List<WarrantyItem> items,
    WarrantyFilter filter,
  ) {
    final q = filter.query.trim().toLowerCase();

    var result = items.where((item) {
      if (q.isNotEmpty) {
        final matchTitle = item.title.toLowerCase().contains(q);
        final matchBrand = item.manufacturer.toLowerCase().contains(q);
        final matchCategory = item.category.toLowerCase().contains(q);
        final matchSerial = item.serialNumber.toLowerCase().contains(q);
        if (!matchTitle && !matchBrand && !matchCategory && !matchSerial) {
          return false;
        }
      }

      if (filter.categories.isNotEmpty &&
          !filter.categories.contains(item.category)) {
        return false;
      }

      if (filter.status != null && item.status != filter.status) {
        return false;
      }

      if (filter.onlyWithReceipts &&
          item.documents.isEmpty &&
          item.documentTitle == null) {
        return false;
      }

      if (filter.dateRange == WarrantyDateRange.thisYear) {
        if (!item.purchaseDate.endsWith('2024') &&
            !item.purchaseDate.endsWith('2025') &&
            !item.purchaseDate.endsWith('2026')) {
          return false;
        }
      } else if (filter.dateRange == WarrantyDateRange.lastMonth) {
        if (!item.purchaseDate.contains('.11.2026') &&
            !item.purchaseDate.contains('.12.2026')) {
          return false;
        }
      }

      return true;
    }).toList();

    result.sort((a, b) {
      switch (filter.sortOption) {
        case WarrantySortOption.dateNewest:
          return _parseDate(b.purchaseDate).compareTo(_parseDate(a.purchaseDate));
        case WarrantySortOption.expiryCritical:
          return a.daysRemaining.compareTo(b.daysRemaining);
        case WarrantySortOption.priceHighToLow:
          return b.priceValue.compareTo(a.priceValue);
        case WarrantySortOption.nameAZ:
          return a.title.toLowerCase().compareTo(b.title.toLowerCase());
      }
    });

    return result;
  }

  static DateTime _parseDate(String ddMmYyyy) {
    final parts = ddMmYyyy.split('.');
    if (parts.length == 3) {
      final day = int.tryParse(parts[0]) ?? 1;
      final month = int.tryParse(parts[1]) ?? 1;
      final year = int.tryParse(parts[2]) ?? 2024;
      return DateTime(year, month, day);
    }
    return DateTime(2024);
  }

  Future<void> _onLoadWarranties(
    LoadWarrantiesEvent event,
    Emitter<WarrantyState> emit,
  ) async {
    await _warrantiesSubscription?.cancel();
    _warrantiesSubscription = null;
    emit(state.copyWith(isLoading: true, clearMessages: true));

    try {
      _warrantiesSubscription = _repository.watchWarranties().listen(
        (items) {
          if (!isClosed) {
            add(_WarrantiesStreamUpdatedEvent(items));
          }
        },
        onError: (Object error) {
          if (!isClosed) {
            add(_WarrantiesStreamErrorEvent(error.toString()));
          }
        },
      );
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> _onStopWatchingWarranties(
    StopWatchingWarrantiesEvent event,
    Emitter<WarrantyState> emit,
  ) async {
    await _warrantiesSubscription?.cancel();
    _warrantiesSubscription = null;
    emit(const WarrantyState(isLoading: false));
  }

  void _onWarrantiesStreamUpdated(
    _WarrantiesStreamUpdatedEvent event,
    Emitter<WarrantyState> emit,
  ) {
    emit(state.copyWith(
      allItems: event.items,
      filteredItems: applyFilterAndSort(event.items, state.filter),
      isLoading: false,
      clearMessages: true,
    ));
  }

  void _onWarrantiesStreamError(
    _WarrantiesStreamErrorEvent event,
    Emitter<WarrantyState> emit,
  ) {
    emit(state.copyWith(
      isLoading: false,
      errorMessage: event.message,
    ));
  }

  @override
  Future<void> close() async {
    await _warrantiesSubscription?.cancel();
    return super.close();
  }

  Future<void> _onSeedDemoWarranties(
    SeedDemoWarrantiesEvent event,
    Emitter<WarrantyState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, clearMessages: true));
    try {
      await _repository.seedDemoWarranties();
      final items = await _repository.getWarranties();
      emit(state.copyWith(
        allItems: items,
        filteredItems: applyFilterAndSort(items, state.filter),
        isLoading: false,
        toastMessage: 'Тестові товари синхронізовано з Cloud Firestore',
      ));
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      ));
    }
  }

  void _onSearchWarranties(
    SearchWarrantiesEvent event,
    Emitter<WarrantyState> emit,
  ) {
    final newFilter = state.filter.copyWith(query: event.query);
    emit(state.copyWith(
      filter: newFilter,
      filteredItems: applyFilterAndSort(state.allItems, newFilter),
      clearMessages: true,
    ));
  }

  void _onSelectStatusFilter(
    SelectStatusFilterEvent event,
    Emitter<WarrantyState> emit,
  ) {
    final newFilter = event.status == null
        ? state.filter.copyWith(clearStatus: true)
        : state.filter.copyWith(status: event.status);
    emit(state.copyWith(
      filter: newFilter,
      filteredItems: applyFilterAndSort(state.allItems, newFilter),
      clearMessages: true,
    ));
  }

  void _onChangeSortOption(
    ChangeSortOptionEvent event,
    Emitter<WarrantyState> emit,
  ) {
    final newFilter = state.filter.copyWith(sortOption: event.sortOption);
    emit(state.copyWith(
      filter: newFilter,
      filteredItems: applyFilterAndSort(state.allItems, newFilter),
      clearMessages: true,
    ));
  }

  void _onToggleViewMode(
    ToggleViewModeEvent event,
    Emitter<WarrantyState> emit,
  ) {
    emit(state.copyWith(isGridView: !state.isGridView, clearMessages: true));
  }

  void _onApplyFilter(
    ApplyFilterEvent event,
    Emitter<WarrantyState> emit,
  ) {
    emit(state.copyWith(
      filter: event.filter,
      filteredItems: applyFilterAndSort(state.allItems, event.filter),
      toastMessage: 'Фільтри застосовано',
    ));
  }

  void _onResetFilter(
    ResetFilterEvent event,
    Emitter<WarrantyState> emit,
  ) {
    const cleanFilter = WarrantyFilter();
    emit(state.copyWith(
      filter: cleanFilter,
      filteredItems: applyFilterAndSort(state.allItems, cleanFilter),
      toastMessage: 'Усі фільтри скинуто',
    ));
  }

  Future<void> _onCreateWarranty(
    CreateWarrantyEvent event,
    Emitter<WarrantyState> emit,
  ) async {
    try {
      await _repository.addWarranty(event.item);
      final items = await _repository.getWarranties();
      emit(state.copyWith(
        allItems: items,
        filteredItems: applyFilterAndSort(items, state.filter),
        toastMessage: 'Товар «${event.item.title}» збережено у Cloud Firestore',
      ));
    } catch (e) {
      emit(state.copyWith(errorMessage: e.toString()));
    }
  }

  Future<void> _onUpdateWarranty(
    UpdateWarrantyEvent event,
    Emitter<WarrantyState> emit,
  ) async {
    try {
      await _repository.updateWarranty(event.item);
      final items = await _repository.getWarranties();
      emit(state.copyWith(
        allItems: items,
        filteredItems: applyFilterAndSort(items, state.filter),
        toastMessage: 'Зміни для «${event.item.title}» збережено у Firestore',
      ));
    } catch (e) {
      emit(state.copyWith(errorMessage: e.toString()));
    }
  }

  Future<void> _onDeleteWarranty(
    DeleteWarrantyEvent event,
    Emitter<WarrantyState> emit,
  ) async {
    try {
      final target = state.findById(event.id);
      if (target != null && _storageRepository != null) {
        for (final doc in target.documents) {
          if (doc.storagePath != null && doc.storagePath!.isNotEmpty) {
            await _storageRepository?.deleteFile(
              bucket: SupabaseConfig.receiptsBucket,
              storagePath: doc.storagePath!,
            );
          }
        }
      }
      await _repository.deleteWarranty(event.id);
      final items = await _repository.getWarranties();
      emit(state.copyWith(
        allItems: items,
        filteredItems: applyFilterAndSort(items, state.filter),
        toastMessage: 'Запис про товар остаточно видалено із Cloud Firestore',
      ));
    } catch (e) {
      emit(state.copyWith(errorMessage: e.toString()));
    }
  }

  Future<void> _onAttachDocument(
    AttachDocumentEvent event,
    Emitter<WarrantyState> emit,
  ) async {
    try {
      await _repository.addDocument(event.warrantyId, event.document);
      final items = await _repository.getWarranties();
      emit(state.copyWith(
        allItems: items,
        filteredItems: applyFilterAndSort(items, state.filter),
        toastMessage: 'Чек «${event.document.title}» збережено у Firestore',
      ));
    } catch (e) {
      emit(state.copyWith(errorMessage: e.toString()));
    }
  }

  Future<void> _onDeleteDocument(
    DeleteDocumentEvent event,
    Emitter<WarrantyState> emit,
  ) async {
    try {
      if (event.storagePath != null &&
          event.storagePath!.isNotEmpty &&
          _storageRepository != null) {
        await _storageRepository?.deleteFile(
          bucket: SupabaseConfig.receiptsBucket,
          storagePath: event.storagePath!,
        );
      }
      await _repository.deleteDocument(event.warrantyId, event.documentId);
      final items = await _repository.getWarranties();
      emit(state.copyWith(
        allItems: items,
        filteredItems: applyFilterAndSort(items, state.filter),
        toastMessage: 'Документ видалено із хмарного сховища',
      ));
    } catch (e) {
      emit(state.copyWith(errorMessage: e.toString()));
    }
  }
}
