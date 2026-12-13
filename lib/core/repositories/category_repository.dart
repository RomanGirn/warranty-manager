import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/category_item.dart';

/// Контракт репозиторію для колекції `categories` у Cloud Firestore.
abstract interface class CategoryRepository {
  Future<List<CategoryModel>> getCategories();
  Future<void> seedDefaultCategories();
}

class FirestoreCategoryRepository implements CategoryRepository {
  final FirebaseFirestore _firestore;

  FirestoreCategoryRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _categoriesCol =>
      _firestore.collection('categories');

  @override
  Future<List<CategoryModel>> getCategories() async {
    try {
      final snap = await _categoriesCol.orderBy('order').get();
      if (snap.docs.isEmpty) {
        return CategoryModel.defaults;
      }
      return snap.docs.map(CategoryModel.fromFirestore).toList();
    } catch (_) {
      return CategoryModel.defaults;
    }
  }

  @override
  Future<void> seedDefaultCategories() async {
    final batch = _firestore.batch();
    for (final cat in CategoryModel.defaults) {
      batch.set(_categoriesCol.doc(cat.id), cat.toFirestore());
    }
    await batch.commit();
  }
}
