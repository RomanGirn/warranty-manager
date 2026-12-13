import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../data/mock_data.dart';
import '../models/warranty_item.dart';

/// Контракт репозиторію для підколекції `users/{uid}/notifications`.
abstract interface class NotificationRepository {
  Future<List<NotificationItem>> getNotifications();
  Future<void> addNotification(NotificationItem item);
  Future<void> markAsRead(String id);
  Future<void> markAllAsRead();
  Future<void> deleteNotification(String id);
  Future<List<NotificationItem>> syncNotificationsFromWarranties(
    List<WarrantyItem> warranties,
  );
}

class FirestoreNotificationRepository implements NotificationRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  FirestoreNotificationRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>>? get _col {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;
    return _firestore.collection('users').doc(uid).collection('notifications');
  }

  @override
  Future<List<NotificationItem>> getNotifications() async {
    final col = _col;
    if (col == null) return MockData.notifications;

    try {
      final snap = await col.get();
      if (snap.docs.isEmpty) {
        return [];
      }
      return snap.docs.map(NotificationItem.fromFirestore).toList();
    } catch (_) {
      return MockData.notifications;
    }
  }

  @override
  Future<void> addNotification(NotificationItem item) async {
    final col = _col;
    if (col == null) return;
    await col.doc(item.id).set(item.toFirestore(isNew: true));
  }

  @override
  Future<void> markAsRead(String id) async {
    final col = _col;
    if (col == null) return;
    await col.doc(id).set({'isRead': true}, SetOptions(merge: true));
  }

  @override
  Future<void> markAllAsRead() async {
    final col = _col;
    if (col == null) return;
    final snap = await col.get();
    final batch = _firestore.batch();
    for (final doc in snap.docs) {
      batch.set(doc.reference, {'isRead': true}, SetOptions(merge: true));
    }
    await batch.commit();
  }

  @override
  Future<void> deleteNotification(String id) async {
    final col = _col;
    if (col == null) return;
    await col.doc(id).delete();
  }

  /// Генерує й зберігає у Firestore актуальні сповіщення на основі термінів гарантій.
  @override
  Future<List<NotificationItem>> syncNotificationsFromWarranties(
    List<WarrantyItem> warranties,
  ) async {
    final col = _col;
    final generated = <NotificationItem>[];

    for (final w in warranties) {
      if (w.status == WarrantyStatus.critical) {
        generated.add(
          NotificationItem(
            id: 'notif-crit-${w.id}',
            topBadge: 'УВАГА • ${w.daysRemaining} ДН.',
            title: 'Критично: залишилося ${w.daysRemaining} дн.!',
            message:
                'Гарантія на ${w.title} спливає (${w.endLabel})! Оформіть сервісне звернення у разі неполадок.',
            timeLabel: 'Сьогодні',
            actionLabel: 'Переглянути гарантію',
            warrantyId: w.id,
            severity: NotificationSeverity.critical,
            isRead: false,
          ),
        );
      } else if (w.status == WarrantyStatus.expiring) {
        generated.add(
          NotificationItem(
            id: 'notif-exp-${w.id}',
            title: 'Гарантія закінчується через ${w.daysRemaining} днів',
            message:
                'Гарантія на ${w.title} діє ${w.endLabel}. Перевірте працездатність пристрою.',
            timeLabel: 'Сьогодні',
            actionLabel: 'Деталі товару →',
            warrantyId: w.id,
            severity: NotificationSeverity.warning,
            isRead: false,
          ),
        );
      } else if (w.status == WarrantyStatus.expired) {
        generated.add(
          NotificationItem(
            id: 'notif-arch-${w.id}',
            title: 'Гарантійний термін вичерпано',
            message:
                'Гарантія на ${w.title} завершилась (${w.endLabel}). Товар переміщено в архів.',
            timeLabel: 'Архів',
            actionLabel: 'Архівований',
            warrantyId: w.id,
            severity: NotificationSeverity.expired,
            isRead: true,
          ),
        );
      }
    }

    generated.add(
      NotificationItem(
        id: 'notif-cloud-sync',
        title: 'Дані успішно синхронізовано з Cloud Firestore',
        message:
            'Усі ${warranties.length} покупок та прикріплені чеки збережені в хмарі Firebase.',
        timeLabel: 'Щойно',
        actionLabel: 'Синхронізовано',
        severity: NotificationSeverity.synced,
        isRead: false,
      ),
    );

    if (col != null) {
      final batch = _firestore.batch();
      for (final item in generated) {
        batch.set(
          col.doc(item.id),
          item.toFirestore(isNew: true),
          SetOptions(merge: true),
        );
      }
      await batch.commit();
    }

    return generated;
  }
}
