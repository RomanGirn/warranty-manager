import 'package:flutter_bloc/flutter_bloc.dart';
import '../../models/warranty_item.dart';
import '../../repositories/notification_repository.dart';

enum NotificationFilterTab {
  all('Всі'),
  important('Важливі'),
  unread('Непрочитані'),
  read('Прочитані');

  final String label;
  const NotificationFilterTab(this.label);
}

abstract class NotificationEvent {
  const NotificationEvent();
}

class LoadNotificationsEvent extends NotificationEvent {
  const LoadNotificationsEvent();
}

class SyncNotificationsEvent extends NotificationEvent {
  final List<WarrantyItem> warranties;
  const SyncNotificationsEvent(this.warranties);
}

class SelectNotificationTabEvent extends NotificationEvent {
  final NotificationFilterTab tab;
  const SelectNotificationTabEvent(this.tab);
}

class MarkNotificationReadEvent extends NotificationEvent {
  final String id;
  const MarkNotificationReadEvent(this.id);
}

class MarkAllNotificationsReadEvent extends NotificationEvent {
  const MarkAllNotificationsReadEvent();
}

class DeleteNotificationEvent extends NotificationEvent {
  final String id;
  const DeleteNotificationEvent(this.id);
}

class NotificationState {
  final List<NotificationItem> allNotifications;
  final NotificationFilterTab selectedTab;
  final bool isLoading;

  const NotificationState({
    this.allNotifications = const [],
    this.selectedTab = NotificationFilterTab.all,
    this.isLoading = false,
  });

  int get totalCount => allNotifications.length;
  int get importantCount =>
      allNotifications.where((n) => n.isImportant).length;
  int get unreadCount => allNotifications.where((n) => !n.isRead).length;
  int get readCount => allNotifications.where((n) => n.isRead).length;

  List<NotificationItem> get filteredNotifications {
    switch (selectedTab) {
      case NotificationFilterTab.all:
        return allNotifications;
      case NotificationFilterTab.important:
        return allNotifications.where((n) => n.isImportant).toList();
      case NotificationFilterTab.unread:
        return allNotifications.where((n) => !n.isRead).toList();
      case NotificationFilterTab.read:
        return allNotifications.where((n) => n.isRead).toList();
    }
  }

  NotificationState copyWith({
    List<NotificationItem>? allNotifications,
    NotificationFilterTab? selectedTab,
    bool? isLoading,
  }) {
    return NotificationState(
      allNotifications: allNotifications ?? this.allNotifications,
      selectedTab: selectedTab ?? this.selectedTab,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class NotificationBloc extends Bloc<NotificationEvent, NotificationState> {
  final NotificationRepository _repository;

  NotificationBloc({NotificationRepository? repository})
      : _repository = repository ?? FirestoreNotificationRepository(),
        super(const NotificationState(isLoading: true)) {
    on<LoadNotificationsEvent>(_onLoad);
    on<SyncNotificationsEvent>(_onSync);
    on<SelectNotificationTabEvent>((event, emit) {
      emit(state.copyWith(selectedTab: event.tab));
    });
    on<MarkNotificationReadEvent>(_onMarkRead);
    on<MarkAllNotificationsReadEvent>(_onMarkAllRead);
    on<DeleteNotificationEvent>(_onDelete);
  }

  Future<void> _onLoad(
    LoadNotificationsEvent event,
    Emitter<NotificationState> emit,
  ) async {
    emit(state.copyWith(isLoading: true));
    final items = await _repository.getNotifications();
    emit(state.copyWith(allNotifications: items, isLoading: false));
  }

  Future<void> _onSync(
    SyncNotificationsEvent event,
    Emitter<NotificationState> emit,
  ) async {
    emit(state.copyWith(isLoading: true));
    try {
      final synced =
          await _repository.syncNotificationsFromWarranties(event.warranties);
      emit(state.copyWith(allNotifications: synced, isLoading: false));
    } catch (_) {
      emit(state.copyWith(isLoading: false));
    }
  }

  Future<void> _onMarkRead(
    MarkNotificationReadEvent event,
    Emitter<NotificationState> emit,
  ) async {
    final updated = state.allNotifications
        .map((n) => n.id == event.id ? n.copyWith(isRead: true) : n)
        .toList();
    emit(state.copyWith(allNotifications: updated));
    try {
      await _repository.markAsRead(event.id);
    } catch (_) {}
  }

  Future<void> _onMarkAllRead(
    MarkAllNotificationsReadEvent event,
    Emitter<NotificationState> emit,
  ) async {
    final updated =
        state.allNotifications.map((n) => n.copyWith(isRead: true)).toList();
    emit(state.copyWith(allNotifications: updated));
    try {
      await _repository.markAllAsRead();
    } catch (_) {}
  }

  Future<void> _onDelete(
    DeleteNotificationEvent event,
    Emitter<NotificationState> emit,
  ) async {
    final updated =
        state.allNotifications.where((n) => n.id != event.id).toList();
    emit(state.copyWith(allNotifications: updated));
    try {
      await _repository.deleteNotification(event.id);
    } catch (_) {}
  }
}
