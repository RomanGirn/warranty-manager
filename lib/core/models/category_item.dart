import 'package:cloud_firestore/cloud_firestore.dart';

/// Модель категорії товарів для колекції `categories` у Cloud Firestore.
class CategoryModel {
  final String id;
  final String name;
  final String description;
  final String iconName;
  final int order;

  const CategoryModel({
    required this.id,
    required this.name,
    required this.description,
    required this.iconName,
    this.order = 0,
  });

  Map<String, dynamic> toFirestore() => {
        'name': name,
        'description': description,
        'iconName': iconName,
        'order': order,
      };

  factory CategoryModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return CategoryModel(
      id: doc.id,
      name: data['name'] as String? ?? '',
      description: data['description'] as String? ?? '',
      iconName: data['iconName'] as String? ?? 'inventory',
      order: data['order'] as int? ?? 0,
    );
  }

  static const List<CategoryModel> defaults = [
    CategoryModel(
      id: 'electronics',
      name: 'Електроніка',
      description: 'Смартфони, ноутбуки, планшети та аксесуари',
      iconName: 'devices',
      order: 1,
    ),
    CategoryModel(
      id: 'appliances',
      name: 'Побутова техніка',
      description: 'Пральні машини, кавомашини, холодильники',
      iconName: 'kitchen',
      order: 2,
    ),
    CategoryModel(
      id: 'furniture',
      name: 'Меблі',
      description: 'Крісла, столи та меблі для дому й офісу',
      iconName: 'chair',
      order: 3,
    ),
    CategoryModel(
      id: 'clothing',
      name: 'Одяг та взуття',
      description: 'Одяг, взуття та сезонні товари',
      iconName: 'checkroom',
      order: 4,
    ),
    CategoryModel(
      id: 'sports',
      name: 'Спорттовари',
      description: 'Тренажери, велосипеди та спортивне спорядження',
      iconName: 'fitness',
      order: 5,
    ),
    CategoryModel(
      id: 'other',
      name: 'Інше',
      description: 'Інші придбані товари з гарантійним терміном',
      iconName: 'inventory',
      order: 6,
    ),
  ];
}
