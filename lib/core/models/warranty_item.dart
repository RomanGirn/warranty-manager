import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

enum WarrantyStatus { active, expiring, critical, expired }

extension WarrantyStatusX on WarrantyStatus {
  Color get color {
    switch (this) {
      case WarrantyStatus.active:
        return AppColors.success;
      case WarrantyStatus.expiring:
        return AppColors.warning;
      case WarrantyStatus.critical:
        return AppColors.danger;
      case WarrantyStatus.expired:
        return AppColors.textSecondary;
    }
  }

  String get displayName {
    switch (this) {
      case WarrantyStatus.active:
        return 'Активна гарантія';
      case WarrantyStatus.expiring:
        return 'Закінчується < 30 днів';
      case WarrantyStatus.critical:
        return 'Критична < 7 днів';
      case WarrantyStatus.expired:
        return 'Термін вичерпано / Архів';
    }
  }
}

class WarrantyDocument {
  final String id;
  final String title;
  final String typeBadge; // e.g. 'PNG ЧЕК', 'PDF ТАЛОН'
  final String addedDate;
  final String fileSize;
  final String verificationNote;
  final bool isVerified;
  final String? fileUrl;
  final String? storagePath;
  final String? mimeType;

  const WarrantyDocument({
    required this.id,
    required this.title,
    required this.typeBadge,
    required this.addedDate,
    required this.fileSize,
    required this.verificationNote,
    this.isVerified = true,
    this.fileUrl,
    this.storagePath,
    this.mimeType,
  });

  bool get isImage {
    final lower = title.toLowerCase();
    final mime = (mimeType ?? '').toLowerCase();
    return mime.startsWith('image/') ||
        lower.endsWith('.png') ||
        lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.webp');
  }

  WarrantyDocument copyWith({
    String? id,
    String? title,
    String? typeBadge,
    String? addedDate,
    String? fileSize,
    String? verificationNote,
    bool? isVerified,
    String? fileUrl,
    String? storagePath,
    String? mimeType,
  }) {
    return WarrantyDocument(
      id: id ?? this.id,
      title: title ?? this.title,
      typeBadge: typeBadge ?? this.typeBadge,
      addedDate: addedDate ?? this.addedDate,
      fileSize: fileSize ?? this.fileSize,
      verificationNote: verificationNote ?? this.verificationNote,
      isVerified: isVerified ?? this.isVerified,
      fileUrl: fileUrl ?? this.fileUrl,
      storagePath: storagePath ?? this.storagePath,
      mimeType: mimeType ?? this.mimeType,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'typeBadge': typeBadge,
        'addedDate': addedDate,
        'fileSize': fileSize,
        'verificationNote': verificationNote,
        'isVerified': isVerified,
        'fileUrl': fileUrl,
        'storagePath': storagePath,
        'mimeType': mimeType,
      };

  Map<String, dynamic> toFirestore() => {
        ...toJson(),
        'createdAt': FieldValue.serverTimestamp(),
      };

  factory WarrantyDocument.fromJson(Map<String, dynamic> json) {
    return WarrantyDocument(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      typeBadge: json['typeBadge'] as String? ?? 'PNG ЧЕК',
      addedDate: json['addedDate'] as String? ?? '',
      fileSize: json['fileSize'] as String? ?? '1.2 MB',
      verificationNote:
          json['verificationNote'] as String? ?? 'OCR розпізнано успішно',
      isVerified: json['isVerified'] as bool? ?? true,
      fileUrl: json['fileUrl'] as String?,
      storagePath: json['storagePath'] as String?,
      mimeType: json['mimeType'] as String?,
    );
  }

  factory WarrantyDocument.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return WarrantyDocument.fromJson({...data, 'id': doc.id});
  }
}

class WarrantyItem {
  final String id;
  final String userId;
  final String category;
  final String title;
  final String manufacturer;
  final String model;
  final String serialNumber;
  final String purchaseDate;
  final String store;
  final double priceValue;
  final String currency;
  final String price;
  final int warrantyDuration;
  final String warrantyUnit;
  final String notes;
  final IconData icon;
  final String? documentTitle;
  final String? documentNote;
  final IconData? documentNoteIcon;
  final Color? documentNoteColor;
  final List<WarrantyDocument> documents;
  final String statusLabel;
  final String endLabel;
  final int daysRemaining;
  final double progress;
  final WarrantyStatus status;

  const WarrantyItem({
    required this.id,
    this.userId = '',
    required this.category,
    required this.title,
    required this.purchaseDate,
    required this.price,
    required this.icon,
    required this.statusLabel,
    required this.endLabel,
    required this.progress,
    required this.status,
    this.manufacturer = 'Apple Inc.',
    this.model = 'A2849',
    this.serialNumber = 'F2LX90P10M',
    this.store = 'iStore Київ, ТРЦ Ocean Plaza',
    this.priceValue = 0,
    this.currency = '₴ UAH',
    this.warrantyDuration = 12,
    this.warrantyUnit = 'місяців',
    this.notes = '',
    this.daysRemaining = 280,
    this.documentTitle,
    this.documentNote,
    this.documentNoteIcon,
    this.documentNoteColor,
    this.documents = const [],
  });

  WarrantyItem copyWith({
    String? id,
    String? userId,
    String? category,
    String? title,
    String? manufacturer,
    String? model,
    String? serialNumber,
    String? purchaseDate,
    String? store,
    double? priceValue,
    String? currency,
    String? price,
    int? warrantyDuration,
    String? warrantyUnit,
    String? notes,
    IconData? icon,
    String? documentTitle,
    String? documentNote,
    IconData? documentNoteIcon,
    Color? documentNoteColor,
    List<WarrantyDocument>? documents,
    String? statusLabel,
    String? endLabel,
    int? daysRemaining,
    double? progress,
    WarrantyStatus? status,
  }) {
    return WarrantyItem(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      category: category ?? this.category,
      title: title ?? this.title,
      manufacturer: manufacturer ?? this.manufacturer,
      model: model ?? this.model,
      serialNumber: serialNumber ?? this.serialNumber,
      purchaseDate: purchaseDate ?? this.purchaseDate,
      store: store ?? this.store,
      priceValue: priceValue ?? this.priceValue,
      currency: currency ?? this.currency,
      price: price ?? this.price,
      warrantyDuration: warrantyDuration ?? this.warrantyDuration,
      warrantyUnit: warrantyUnit ?? this.warrantyUnit,
      notes: notes ?? this.notes,
      icon: icon ?? this.icon,
      documentTitle: documentTitle ?? this.documentTitle,
      documentNote: documentNote ?? this.documentNote,
      documentNoteIcon: documentNoteIcon ?? this.documentNoteIcon,
      documentNoteColor: documentNoteColor ?? this.documentNoteColor,
      documents: documents ?? this.documents,
      statusLabel: statusLabel ?? this.statusLabel,
      endLabel: endLabel ?? this.endLabel,
      daysRemaining: daysRemaining ?? this.daysRemaining,
      progress: progress ?? this.progress,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'category': category,
        'title': title,
        'manufacturer': manufacturer,
        'model': model,
        'serialNumber': serialNumber,
        'purchaseDate': purchaseDate,
        'store': store,
        'priceValue': priceValue,
        'currency': currency,
        'price': price,
        'warrantyDuration': warrantyDuration,
        'warrantyUnit': warrantyUnit,
        'notes': notes,
        'documentTitle': documentTitle,
        'documentNote': documentNote,
        'documents': documents.map((d) => d.toJson()).toList(),
        'statusLabel': statusLabel,
        'endLabel': endLabel,
        'daysRemaining': daysRemaining,
        'progress': progress,
        'status': status.name,
      };

  /// Серіалізація документа для колекції `warranties` у Cloud Firestore.
  /// Прикріплені документи додатково зберігаються у підколекції `documents`.
  Map<String, dynamic> toFirestore({bool isNew = false}) => {
        'userId': userId,
        'category': category,
        'title': title,
        'manufacturer': manufacturer,
        'model': model,
        'serialNumber': serialNumber,
        'purchaseDate': purchaseDate,
        'store': store,
        'priceValue': priceValue,
        'currency': currency,
        'price': price,
        'warrantyDuration': warrantyDuration,
        'warrantyUnit': warrantyUnit,
        'notes': notes,
        'documentTitle': documentTitle,
        'documentNote': documentNote,
        'statusLabel': statusLabel,
        'endLabel': endLabel,
        'daysRemaining': daysRemaining,
        'progress': progress,
        'status': status.name,
        if (isNew) 'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

  factory WarrantyItem.fromJson(Map<String, dynamic> json) {
    final statusName = json['status'] as String? ?? 'active';
    final status = WarrantyStatus.values.firstWhere(
      (e) => e.name == statusName,
      orElse: () => WarrantyStatus.active,
    );
    final docsJson = json['documents'] as List<dynamic>? ?? [];
    final docs = docsJson
        .map((e) => WarrantyDocument.fromJson(e as Map<String, dynamic>))
        .toList();

    return WarrantyItem(
      id: json['id'] as String? ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      userId: json['userId'] as String? ?? '',
      category: json['category'] as String? ?? 'Електроніка',
      title: json['title'] as String? ?? '',
      manufacturer: json['manufacturer'] as String? ?? '',
      model: json['model'] as String? ?? '',
      serialNumber: json['serialNumber'] as String? ?? '',
      purchaseDate: json['purchaseDate'] as String? ?? '',
      store: json['store'] as String? ?? '',
      priceValue: (json['priceValue'] as num?)?.toDouble() ?? 0.0,
      currency: json['currency'] as String? ?? '₴ UAH',
      price: json['price'] as String? ?? '0 ₴',
      warrantyDuration: json['warrantyDuration'] as int? ?? 12,
      warrantyUnit: json['warrantyUnit'] as String? ?? 'місяців',
      notes: json['notes'] as String? ?? '',
      icon: iconForCategory(json['category'] as String? ?? 'Електроніка'),
      documentTitle: json['documentTitle'] as String?,
      documentNote: json['documentNote'] as String?,
      documentNoteIcon: docs.isNotEmpty ? Icons.verified_outlined : null,
      documentNoteColor: status.color,
      documents: docs,
      statusLabel: json['statusLabel'] as String? ?? 'Активна',
      endLabel: json['endLabel'] as String? ?? '',
      daysRemaining: json['daysRemaining'] as int? ?? 365,
      progress: (json['progress'] as num?)?.toDouble() ?? 0.2,
      status: status,
    );
  }

  factory WarrantyItem.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc, {
    List<WarrantyDocument> documents = const [],
  }) {
    final data = doc.data() ?? <String, dynamic>{};
    final base = WarrantyItem.fromJson({...data, 'id': doc.id});
    if (documents.isEmpty) return base;
    return base.copyWith(
      documents: documents,
      documentTitle: base.documentTitle ?? documents.first.title,
      documentNote: base.documentNote ??
          (documents.length == 1
              ? documents.first.verificationNote
              : '${documents.length} файли додано'),
      documentNoteIcon: Icons.verified_outlined,
      documentNoteColor: AppColors.success,
    );
  }

  /// Допоміжний розрахунок статусу, залишку днів та дати закінчення гарантії.
  static ({
    WarrantyStatus status,
    String statusLabel,
    String endLabel,
    int daysRemaining,
    double progress,
  }) calculateWarrantyMetrics({
    required String purchaseDateStr,
    required int duration,
    required String unit,
  }) {
    DateTime startDate = DateTime.now();
    final parts = purchaseDateStr.trim().split('.');
    if (parts.length == 3) {
      final d = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      final y = int.tryParse(parts[2]);
      if (d != null && m != null && y != null) {
        startDate = DateTime(y, m, d);
      }
    }

    final safeDuration = duration <= 0 ? 12 : duration;
    late DateTime endDate;
    if (unit == 'років') {
      endDate =
          DateTime(startDate.year + safeDuration, startDate.month, startDate.day);
    } else if (unit == 'днів') {
      endDate = startDate.add(Duration(days: safeDuration));
    } else {
      endDate =
          DateTime(startDate.year, startDate.month + safeDuration, startDate.day);
    }

    final now = DateTime.now();
    final totalDays = endDate.difference(startDate).inDays.clamp(1, 36500);
    final remaining = endDate.difference(now).inDays;
    final elapsed = now.difference(startDate).inDays;
    final progress = (elapsed / totalDays).clamp(0.0, 1.0);
    final formattedEnd =
        '${endDate.day.toString().padLeft(2, '0')}.${endDate.month.toString().padLeft(2, '0')}.${endDate.year}';

    if (remaining <= 0) {
      return (
        status: WarrantyStatus.expired,
        statusLabel: 'Закінчилась',
        endLabel: 'Термін сплив $formattedEnd',
        daysRemaining: 0,
        progress: 1.0,
      );
    } else if (remaining <= 7) {
      return (
        status: WarrantyStatus.critical,
        statusLabel: 'Критична ($remaining дн.!)',
        endLabel: 'до $formattedEnd',
        daysRemaining: remaining,
        progress: progress,
      );
    } else if (remaining <= 30) {
      return (
        status: WarrantyStatus.expiring,
        statusLabel: 'Закінчується ($remaining дн.)',
        endLabel: 'до $formattedEnd',
        daysRemaining: remaining,
        progress: progress,
      );
    } else {
      return (
        status: WarrantyStatus.active,
        statusLabel: 'Активна (ще $remaining днів)',
        endLabel: 'до $formattedEnd',
        daysRemaining: remaining,
        progress: progress,
      );
    }
  }

  static IconData iconForCategory(String category) {
    switch (category) {
      case 'Електроніка':
        return Icons.devices_other_outlined;
      case 'Побутова техніка':
        return Icons.kitchen_outlined;
      case 'Меблі':
        return Icons.chair_outlined;
      case 'Одяг та взуття':
        return Icons.checkroom_outlined;
      case 'Спорттовари':
        return Icons.fitness_center_outlined;
      default:
        return Icons.inventory_2_outlined;
    }
  }
}

enum NotificationSeverity { warning, critical, expired, synced, backup }

class NotificationItem {
  final String id;
  final String title;
  final String message;
  final String timeLabel;
  final String actionLabel;
  final String? warrantyId;
  final NotificationSeverity severity;
  final bool isRead;
  final String? topBadge;

  const NotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.timeLabel,
    required this.actionLabel,
    required this.severity,
    this.warrantyId,
    this.isRead = false,
    this.topBadge,
  });

  bool get isImportant =>
      severity == NotificationSeverity.critical ||
      severity == NotificationSeverity.warning;

  NotificationItem copyWith({bool? isRead}) {
    return NotificationItem(
      id: id,
      title: title,
      message: message,
      timeLabel: timeLabel,
      actionLabel: actionLabel,
      severity: severity,
      warrantyId: warrantyId,
      isRead: isRead ?? this.isRead,
      topBadge: topBadge,
    );
  }

  Map<String, dynamic> toFirestore({bool isNew = false}) => {
        'title': title,
        'message': message,
        'timeLabel': timeLabel,
        'actionLabel': actionLabel,
        'warrantyId': warrantyId,
        'severity': severity.name,
        'isRead': isRead,
        'topBadge': topBadge,
        if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      };

  factory NotificationItem.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    final sevName = data['severity'] as String? ?? 'synced';
    final severity = NotificationSeverity.values.firstWhere(
      (e) => e.name == sevName,
      orElse: () => NotificationSeverity.synced,
    );
    return NotificationItem(
      id: doc.id,
      title: data['title'] as String? ?? '',
      message: data['message'] as String? ?? '',
      timeLabel: data['timeLabel'] as String? ?? 'Щойно',
      actionLabel: data['actionLabel'] as String? ?? 'Переглянути',
      warrantyId: data['warrantyId'] as String?,
      severity: severity,
      isRead: data['isRead'] as bool? ?? false,
      topBadge: data['topBadge'] as String?,
    );
  }
}
