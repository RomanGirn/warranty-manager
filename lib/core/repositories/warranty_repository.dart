import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../data/mock_data.dart';
import '../models/warranty_item.dart';
import '../services/local_storage_service.dart';

/// Контракт репозиторію для роботи із записами про товари та документами (Лаб 6, Завдання 5).
abstract interface class WarrantyRepository {
  Future<List<WarrantyItem>> getWarranties();
  Stream<List<WarrantyItem>> watchWarranties();
  Future<WarrantyItem> addWarranty(WarrantyItem item);
  Future<WarrantyItem> updateWarranty(WarrantyItem item);
  Future<void> deleteWarranty(String id);
  Future<List<WarrantyDocument>> getDocuments(String warrantyId);
  Future<WarrantyDocument> addDocument(
    String warrantyId,
    WarrantyDocument document,
  );
  Future<void> deleteDocument(String warrantyId, String documentId);
  Future<List<WarrantyItem>> seedDemoWarranties();
}

/// Реалізація репозиторію на базі Cloud Firestore із локальним кешем SharedPreferences.
class FirestoreWarrantyRepository implements WarrantyRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final LocalStorageService _localCache;

  FirestoreWarrantyRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    LocalStorageService? localCache,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance,
        _localCache = localCache ?? LocalStorageService.instance;

  CollectionReference<Map<String, dynamic>> get _warrantiesCol =>
      _firestore.collection('warranties');

  CollectionReference<Map<String, dynamic>> _documentsCol(String warrantyId) =>
      _warrantiesCol.doc(warrantyId).collection('documents');

  String? get _currentUid => _auth.currentUser?.uid;

  @override
  Future<List<WarrantyItem>> getWarranties() async {
    final uid = _currentUid;
    if (uid == null) {
      return _localCache.loadWarranties();
    }

    try {
      final snapshot = await _warrantiesCol
          .where('userId', isEqualTo: uid)
          .get();

      final items = await Future.wait(
        snapshot.docs.map((doc) async {
          final docsSnap = await _documentsCol(doc.id).get();
          final attachedDocs =
              docsSnap.docs.map(WarrantyDocument.fromFirestore).toList();
          return WarrantyItem.fromFirestore(doc, documents: attachedDocs);
        }),
      );

      await _localCache.saveWarranties(items);
      return items;
    } on FirebaseException catch (e) {
      throw 'Помилка Cloud Firestore (${e.code}): ${e.message ?? "перевірте правила доступу Rules"}';
    }
  }

  @override
  Stream<List<WarrantyItem>> watchWarranties() {
    final uid = _currentUid;
    if (uid == null) {
      return Stream.fromFuture(_localCache.loadWarranties());
    }

    return _warrantiesCol
        .where('userId', isEqualTo: uid)
        .snapshots()
        .asyncMap((snapshot) async {
      final items = await Future.wait(
        snapshot.docs.map((doc) async {
          try {
            final docsSnap = await _documentsCol(doc.id).get();
            final attachedDocs =
                docsSnap.docs.map(WarrantyDocument.fromFirestore).toList();
            return WarrantyItem.fromFirestore(doc, documents: attachedDocs);
          } catch (_) {
            return WarrantyItem.fromFirestore(doc);
          }
        }),
      );
      await _localCache.saveWarranties(items);
      return items;
    });
  }

  @override
  Future<WarrantyItem> addWarranty(WarrantyItem item) async {
    final uid = _currentUid;
    if (uid == null) {
      throw 'Для збереження у хмарну базу потрібно увійти в обліковий запис.';
    }

    try {
      final docRef = _warrantiesCol.doc();
      final prepared = item.copyWith(id: docRef.id, userId: uid);

      await docRef.set(prepared.toFirestore(isNew: true));

      final savedDocs = <WarrantyDocument>[];
      for (final d in prepared.documents) {
        final subRef = _documentsCol(docRef.id).doc();
        final savedDoc = d.copyWith(id: subRef.id);
        await subRef.set(savedDoc.toFirestore());
        savedDocs.add(savedDoc);
      }

      return prepared.copyWith(documents: savedDocs);
    } on FirebaseException catch (e) {
      throw 'Не вдалося додати товар у Firestore (${e.code}): ${e.message ?? ""}';
    }
  }

  @override
  Future<WarrantyItem> updateWarranty(WarrantyItem item) async {
    final uid = _currentUid;
    if (uid == null) {
      throw 'Сеанс завершено. Увійдіть повторно для оновлення даних.';
    }

    try {
      final prepared = item.copyWith(userId: uid);
      await _warrantiesCol
          .doc(prepared.id)
          .set(prepared.toFirestore(isNew: false), SetOptions(merge: true));
      return prepared;
    } on FirebaseException catch (e) {
      throw 'Не вдалося оновити товар у Firestore (${e.code}): ${e.message ?? ""}';
    }
  }

  @override
  Future<void> deleteWarranty(String id) async {
    final uid = _currentUid;
    if (uid == null) {
      throw 'Сеанс завершено. Увійдіть повторно.';
    }

    try {
      final subDocs = await _documentsCol(id).get();
      final batch = _firestore.batch();
      for (final doc in subDocs.docs) {
        batch.delete(doc.reference);
      }
      batch.delete(_warrantiesCol.doc(id));
      await batch.commit();
    } on FirebaseException catch (e) {
      throw 'Не вдалося видалити товар із Firestore (${e.code}): ${e.message ?? ""}';
    }
  }

  @override
  Future<List<WarrantyDocument>> getDocuments(String warrantyId) async {
    final snap = await _documentsCol(warrantyId).get();
    return snap.docs.map(WarrantyDocument.fromFirestore).toList();
  }

  @override
  Future<WarrantyDocument> addDocument(
    String warrantyId,
    WarrantyDocument document,
  ) async {
    try {
      final docRef = _documentsCol(warrantyId).doc();
      final saved = document.copyWith(id: docRef.id);
      await docRef.set(saved.toFirestore());

      final allDocs = await getDocuments(warrantyId);
      await _warrantiesCol.doc(warrantyId).update({
        'documentTitle': saved.title,
        'documentNote': allDocs.length == 1
            ? saved.verificationNote
            : '${allDocs.length} файли додано',
        'updatedAt': FieldValue.serverTimestamp(),
      });

      return saved;
    } on FirebaseException catch (e) {
      throw 'Не вдалося зберегти метадані документа у Firestore (${e.code})';
    }
  }

  @override
  Future<void> deleteDocument(String warrantyId, String documentId) async {
    try {
      await _documentsCol(warrantyId).doc(documentId).delete();
      final remaining = await getDocuments(warrantyId);
      await _warrantiesCol.doc(warrantyId).update({
        'documentTitle': remaining.isNotEmpty ? remaining.first.title : null,
        'documentNote': remaining.isNotEmpty
            ? (remaining.length == 1
                ? remaining.first.verificationNote
                : '${remaining.length} файли додано')
            : null,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      throw 'Не вдалося видалити документ із Firestore (${e.code})';
    }
  }

  /// Допоміжний метод для одноразового наповнення колекції `warranties` демонстраційними даними.
  @override
  Future<List<WarrantyItem>> seedDemoWarranties() async {
    final created = <WarrantyItem>[];
    for (final sample in MockData.items) {
      final saved = await addWarranty(sample);
      created.add(saved);
    }
    return created;
  }
}
