import 'package:flutter/material.dart';
import '../models/warranty_item.dart';

/// Supported interface languages (only Ukrainian and English).
class AppLanguage {
  static const String uk = 'Українська UA';
  static const String en = 'English EN';

  static const List<String> supported = [uk, en];

  static String normalize(String? value) {
    if (value == en || value == 'en') return en;
    return uk;
  }

  static String codeOf(String language) => normalize(language) == en ? 'en' : 'uk';
}

/// Key-value localization engine with UK and EN dictionaries.
class AppLocalizations {
  final String language;

  const AppLocalizations(this.language);

  String get code => AppLanguage.codeOf(language);
  bool get isEnglish => code == 'en';

  /// Active language synced by [ProfileBloc] and [MyApp] for non-context callers (BLoCs, repositories).
  static String _currentLanguage = AppLanguage.uk;

  static String get currentLanguage => _currentLanguage;
  static String get currentCode => AppLanguage.codeOf(_currentLanguage);

  static void setCurrentLanguage(String language) {
    _currentLanguage = AppLanguage.normalize(language);
  }

  /// Obtains [AppLocalizations] from the nearest [AppLocalizationScope] and subscribes to changes.
  static AppLocalizations of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<AppLocalizationScope>();
    return scope?.localizations ?? AppLocalizations(_currentLanguage);
  }

  /// Translates a key using the active language (safe to call from BLoCs/repositories without BuildContext).
  static String tr(String key, {Map<String, String> params = const {}}) {
    return AppLocalizations(_currentLanguage).get(key, params: params);
  }

  /// Key-value lookup with optional `{placeholder}` interpolation.
  String get(String key, {Map<String, String> params = const {}}) {
    final map = _localizedValues[code] ?? _localizedValues['uk']!;
    var value = map[key] ?? _localizedValues['uk']![key] ?? key;
    if (params.isNotEmpty) {
      params.forEach((k, v) {
        value = value.replaceAll('{$k}', v);
      });
    }
    return value;
  }

  /// Translates canonical category names while preserving canonical storage values.
  String category(String raw) {
    switch (raw) {
      case 'Електроніка':
        return get('cat.electronics');
      case 'Побутова техніка':
        return get('cat.appliances');
      case 'Меблі':
        return get('cat.furniture');
      case 'Одяг та взуття':
        return get('cat.clothing');
      case 'Інше':
        return get('cat.other');
      default:
        return raw;
    }
  }

  /// Translates canonical warranty units while preserving canonical storage values.
  String warrantyUnit(String raw) {
    switch (raw) {
      case 'місяців':
        return get('unit.months');
      case 'років':
        return get('unit.years');
      case 'днів':
        return get('unit.days');
      default:
        return raw;
    }
  }

  /// Translates canonical document type badges.
  String docTypeBadge(String raw) {
    switch (raw) {
      case 'PNG ЧЕК':
        return get('doc.type.png_receipt');
      case 'PDF ТАЛОН':
        return get('doc.type.pdf_card');
      case 'PDF ЧЕК':
        return get('doc.type.pdf_receipt');
      case 'PNG ТАЛОН':
        return get('doc.type.png_card');
      case 'JPG АКТ':
        return get('doc.type.jpg_act');
      default:
        return raw;
    }
  }

  /// Translates known verification notes.
  String docVerificationNote(String raw) {
    switch (raw) {
      case 'OCR розпізнано успішно':
        return get('doc.verify.ocr_ok');
      case 'Розпізнано OCR':
        return get('doc.verify.ocr_short');
      case 'AppleCare офіційний':
        return get('doc.verify.applecare');
      case 'Фіскальний чек ДПС':
        return get('doc.verify.tax_receipt');
      case 'Серійний номер підтверджено':
        return get('doc.verify.serial_verified');
      case 'Електронний чек Rozetka':
        return get('doc.verify.rozetka_receipt');
      default:
        return raw;
    }
  }

  /// Translates known document notes on cards.
  String documentNote(String raw) {
    switch (raw) {
      case 'Чек підтверджено OCR':
        return get('card.doc_note.ocr');
      case '2 файли додано':
        return get('card.doc_note.two_files');
      case 'Потребує уваги':
        return get('card.doc_note.attention');
      default:
        return raw;
    }
  }

  /// Translates warranty status label dynamically.
  String warrantyStatusLabel(WarrantyItem item) {
    if (!isEnglish) return item.statusLabel;
    switch (item.status) {
      case WarrantyStatus.active:
        return get('status_label.active',
            params: {'days': '${item.daysRemaining}'});
      case WarrantyStatus.expiring:
        return get('status_label.expiring',
            params: {'days': '${item.daysRemaining}'});
      case WarrantyStatus.critical:
        return get('status_label.critical',
            params: {'days': '${item.daysRemaining}'});
      case WarrantyStatus.expired:
        return get('status_label.expired');
    }
  }

  /// Translates warranty end label (e.g. "до 15.09.2025" -> "until 15.09.2025").
  String warrantyEndLabel(WarrantyItem item) {
    if (!isEnglish) return item.endLabel;
    final raw = item.endLabel;
    if (raw.startsWith('до ')) {
      return get('end_label.until', params: {'date': raw.substring(3)});
    }
    if (raw.startsWith('Термін сплив ')) {
      return get('end_label.expired_on', params: {'date': raw.substring(13)});
    }
    return raw;
  }

  /// Translates known notification fields for mock notifications.
  String notificationTitle(NotificationItem item) {
    final key = 'notif.${item.id}.title';
    return _localizedValues[code]?.containsKey(key) == true
        ? get(key)
        : item.title;
  }

  String notificationMessage(NotificationItem item) {
    final key = 'notif.${item.id}.message';
    return _localizedValues[code]?.containsKey(key) == true
        ? get(key)
        : item.message;
  }

  String notificationTime(NotificationItem item) {
    final key = 'notif.${item.id}.time';
    return _localizedValues[code]?.containsKey(key) == true
        ? get(key)
        : item.timeLabel;
  }

  String notificationAction(NotificationItem item) {
    final key = 'notif.${item.id}.action';
    return _localizedValues[code]?.containsKey(key) == true
        ? get(key)
        : item.actionLabel;
  }

  String? notificationTopBadge(NotificationItem item) {
    if (item.topBadge == null) return null;
    final key = 'notif.${item.id}.badge';
    return _localizedValues[code]?.containsKey(key) == true
        ? get(key)
        : item.topBadge;
  }

  static const Map<String, Map<String, String>> _localizedValues = {
    'uk': {
      // App / Common
      'app.title': 'Менеджер гарантій',
      'common.cancel': 'Скасувати',
      'common.delete': 'Видалити',
      'common.save_changes': 'Зберегти зміни',
      'common.apply': 'Застосувати',
      'common.reset': 'Скинути',
      'common.back': 'Назад',
      'common.go_back': 'Повернутися назад',
      'common.view': 'Переглянути',
      'common.edit': 'Редагувати',
      'common.download': 'Завантажити',
      'common.user_default': 'Користувач',
      'common.synced': 'Синхронізовано',
      'common.sync_status': 'Синхронізовано 2 хв тому',

      // Navigation
      'nav.home': 'Головна',
      'nav.notifications': 'Сповіщення',
      'nav.profile': 'Профіль',

      // Categories
      'cat.electronics': 'Електроніка',
      'cat.appliances': 'Побутова техніка',
      'cat.furniture': 'Меблі',
      'cat.clothing': 'Одяг та взуття',
      'cat.other': 'Інше',

      // Units
      'unit.months': 'місяців',
      'unit.years': 'років',
      'unit.days': 'днів',

      // Warranty Statuses
      'status.active': 'Активна гарантія',
      'status.expiring': 'Закінчується < 30 днів',
      'status.critical': 'Критична < 7 днів',
      'status.expired': 'Термін вичерпано / Архів',
      'status_label.active': 'Активна (ще {days} днів)',
      'status_label.expiring': 'Закінчується ({days} днів)',
      'status_label.critical': 'Критична ({days} дні!)',
      'status_label.expired': 'Закінчилась',
      'end_label.until': 'до {date}',
      'end_label.expired_on': 'Термін сплив {date}',

      // Sort & Date ranges
      'sort.date_newest': 'За датою придбання (спочатку нові)',
      'sort.expiry_critical': 'За терміном гарантії (спочатку критичні)',
      'sort.price_high': 'За вартістю (від більшої до меншої)',
      'sort.name_az': 'За назвою (А-Я)',
      'range.last_month': 'Останній місяць',
      'range.this_year': 'Цей рік',
      'range.all_time': 'За весь час',

      // Document badges & notes
      'doc.type.png_receipt': 'PNG ЧЕК',
      'doc.type.pdf_card': 'PDF ТАЛОН',
      'doc.type.pdf_receipt': 'PDF ЧЕК',
      'doc.type.png_card': 'PNG ТАЛОН',
      'doc.type.jpg_act': 'JPG АКТ',
      'doc.verify.ocr_ok': 'OCR розпізнано успішно',
      'doc.verify.ocr_short': 'Розпізнано OCR',
      'doc.verify.applecare': 'AppleCare офіційний',
      'doc.verify.tax_receipt': 'Фіскальний чек ДПС',
      'doc.verify.serial_verified': 'Серійний номер підтверджено',
      'doc.verify.rozetka_receipt': 'Електронний чек Rozetka',
      'card.doc_note.ocr': 'Чек підтверджено OCR',
      'card.doc_note.two_files': '2 файли додано',
      'card.doc_note.attention': 'Потребує уваги',

      // Dashboard & SummaryCard
      'dashboard.title': 'Мої покупки',
      'dashboard.fab_tooltip': 'Додати новий товар',
      'dashboard.search_hint': 'Пошук товарів за назвою чи брендом...',
      'dashboard.filter_tooltip': 'Розширена фільтрація та сортування',
      'dashboard.chip.all': 'Всі ({count})',
      'dashboard.chip.active': 'Активні ({count})',
      'dashboard.chip.expiring': 'Закінчуються ({count})',
      'dashboard.chip.critical': 'Критичні ({count})',
      'dashboard.chip.expired': 'Закінчені ({count})',
      'dashboard.sort_tooltip': 'Змінити сортування',
      'dashboard.view_list': 'Показати списком (ListView)',
      'dashboard.view_grid': 'Показати сіткою (GridView)',
      'dashboard.showing': 'Відображено: {shown} з {total}',
      'dashboard.empty': 'Нічого не знайдено. Змініть пошуковий запит або фільтр.',
      'dashboard.reset_all': 'Скинути всі фільтри',
      'summary.total': 'Всього товарів: {total}',
      'summary.weekly_chip': '2 за тиждень',
      'summary.active': 'Гарантійні: {count}',
      'summary.expired': 'Закінчені: {count}',

      // WarrantyCard
      'card.actions_tooltip': 'Дії з товаром',
      'card.action.view': 'Переглянути деталі та чеки',
      'card.action.edit': 'Редагувати товар',
      'card.action.delete': 'Видалити запис',
      'card.receipt_chip': 'Чек',
      'card.btn.archive_details': 'Архівні деталі',
      'card.btn.extend': 'Продовжити',

      // Delete Warranty Dialog
      'delete_dialog.banner': 'ВИМОГА 7: ВИДАЛЕННЯ ТОВАРУ (DELETE)',
      'delete_dialog.title': 'Видалити товар?',
      'delete_dialog.serial': 'Серійний номер: S/N: {serial}',
      'delete_dialog.body':
          'Ви впевнені, що хочете видалити товар «{title}»? Ця дія не може бути скасована. Всі пов\'язані документи, фіскальні чеки та нагадування про гарантію також будуть безповоротно видалені.',
      'delete_dialog.confirm_checkbox':
          'Я розумію, що втрачу доступ до збережених чеків та гарантійної історії',
      'delete_dialog.badge.receipts': '{count} чеки',
      'delete_dialog.badge.notifications': '1 сповіщення',
      'delete_dialog.badge.no_backup': 'Без бекапу',
      'delete_dialog.btn.delete': 'Видалити назавжди',
      'delete_dialog.toast': 'Товар видалено',
      'delete_dialog.footer': 'Захищений запит через безпечний токен сесії',

      // Filter Screen
      'filter.title': 'Фільтрація та сортування товарів',
      'filter.subtitle':
          'Налаштуйте критерії пошуку за категорією, статусом гарантії та чеками',
      'filter.search_hint': 'Введіть назву товару, бренд або серійний номер...',
      'filter.found': 'Знайдено товарів: {count}',
      'filter.active_count': '{count} фільтри активні',
      'filter.sec.category': '1. Категорія',
      'filter.sec.status': '2. Статус гарантії',
      'filter.status.all': 'Всі товари',
      'filter.sec.dates': '3. Діапазон дат придбання',
      'filter.period_label': 'Період купівлі',
      'filter.date_from': 'Від (дд.мм.рррр)',
      'filter.date_to': 'До (дд.мм.рррр)',
      'filter.sec.sort': '4. Сортування',
      'filter.sec.receipts': '5. Документи та чеки',
      'filter.only_receipts': 'Тільки товари з прикріпленими чеками',
      'filter.preview_title': 'Знайдені товари за критеріями',
      'filter.results_count': '{count} результати',
      'filter.empty': 'За обраними фільтрами товарів не знайдено.',
      'filter.purchased_prefix': 'Куплено: {date} • {store}',
      'filter.apply_btn': 'Застосувати фільтри ({count} товари)',

      // Warranty Detail Screen
      'detail.header': 'Деталі гарантії',
      'detail.not_found': 'Товар не знайдено',
      'detail.model_badge': 'Модель: {model}',
      'detail.serial_mfg': 'S/N: {serial} • Виробник: {manufacturer}',
      'detail.price_label': 'Вартість придбання',
      'detail.date_store': 'Дата та магазин',
      'detail.percent_left': '{percent}% терміну',
      'detail.notes': 'Примітки: {notes}',
      'detail.docs_title': 'Чеки та фіскальні документи',
      'detail.docs_count': '{count} документи',
      'detail.docs_empty':
          'До цього товару ще не прикріплено жодного чека чи гарантійного талона.',
      'detail.doc_added': 'Додано: {date}',
      'detail.doc_downloaded': 'Файл завантажено на пристрій',
      'detail.doc_delete_tooltip': 'Видалити чек',
      'detail.upload.title': 'Додати новий чек або талон',
      'detail.upload.subtitle':
          'Перетягніть чек або сфотографуйте на камеру смартфона\nФормати: JPG, PNG, PDF до 10 МБ',
      'detail.upload.btn': 'Вибрати файл / Скан чека',
      'detail.upload.camera_tooltip': 'Камера',
      'detail.btn.edit_item': 'Редагувати дані товару',
      'detail.add_doc.file_label': 'Назва файлу документа',
      'detail.add_doc.type_label': 'Тип документа',
      'detail.add_doc.verify_label': 'Статус верифікації',
      'detail.add_doc.submit': 'Завантажити чек',
      'detail.add_doc.toast': 'Документ успішно додано',
      'detail.preview.product': 'Товар:',
      'detail.preview.model': 'Модель:',
      'detail.preview.serial': 'Серійний №:',
      'detail.preview.date': 'Дата купівлі:',
      'detail.preview.warranty': 'Гарантія:',
      'detail.preview.total': 'СУМА ДО СПЛАТИ:',
      'detail.preview.close': 'Закрити перегляд',

      // Warranty Form Screen
      'form.title_edit': 'Редагувати товар',
      'form.title_add': 'Додати новий товар',
      'form.badge.active_days': 'Активна гарантія - ще 280 днів',
      'form.badge.edited_fields': '2 поля відредаговано',
      'form.subtitle':
          'Оновіть відомості про пристрій, умови гарантійного договору або прикріплені фіскальні чеки.',
      'form.btn.delete_item': 'Видалити товар',
      'form.btn.create': 'Створити запис',
      'form.sec.basic': 'Основна інформація',
      'form.field.title': 'НАЗВА ТОВАРУ',
      'form.field.title_hint': 'Наприклад, Apple iPhone 15 Pro Max',
      'form.field.title_error': 'Введіть назву товару',
      'form.field.category': 'КАТЕГОРІЯ',
      'form.field.manufacturer': 'ВИРОБНИК',
      'form.field.model': 'МОДЕЛЬ',
      'form.field.serial': 'СЕРІЙНИЙ НОМЕР (S/N)',
      'form.sec.purchase': 'Покупка та гарантія',
      'form.field.purchase_date': 'ДАТА ПРИДБАННЯ',
      'form.field.purchase_date_error': 'Вкажіть дату придбання',
      'form.field.store': 'МАГАЗИН / МІСЦЕ КУПІВЛІ',
      'form.field.price': 'ВАРТІСТЬ ТОВАРУ',
      'form.field.currency': 'ВАЛЮТА',
      'form.field.duration': 'ГАРАНТІЙНИЙ ТЕРМІН',
      'form.field.unit': 'ОДИНИЦЯ ТЕРМІНУ',
      'form.field.notes': 'ОПИС / КОМЕНТАРІ ТА ПРИМІТКИ',
      'form.field.notes_hint': 'Додаткові умови гарантії або комплектація...',
      'form.encryption.title': 'Шифрування даних та безпека',
      'form.encryption.desc':
          'Усі зміни фіскальних даних шифруються за протоколом AES-256 та синхронізуються із захищеною базою гарантій.',
      'form.encryption.updated': 'Останнє оновлення: сьогодні',
      'form.preview.header': 'КАРТКА ПРИСТРОЮ',
      'form.preview.in_db': 'В базі',
      'form.preview.draft': 'Чернетка',
      'form.preview.new_device': 'Новий пристрій',
      'form.preview.not_specified': 'Не вказано',
      'form.preview.left': 'Залишилось гарантії:',
      'form.preview.left_val': '280 днів (76%)',
      'form.preview.purchased': 'Куплено: {date}',
      'form.preview.valid_until': 'Діє до: 15.09.2025',
      'form.receipts.title': 'Прикріплені чеки (Вимога 8)',
      'form.receipts.one_file': '1 файл',
      'form.receipts.uploaded': 'PNG, 2.4 МБ • Завантажено',
      'form.receipts.ocr': '✓ Розпізнано OCR',
      'form.receipts.save_first': 'Спочатку збережіть товар для перегляду чеків',
      'form.receipts.replace': 'Замінити чек',
      'form.receipts.replaced_toast': 'Новий файл чека вибрано',
      'form.receipts.add_card': 'Додати гарантійний талон / акт',
      'form.receipts.queued_toast':
          'Гарантійний талон додано до черги завантаження',
      'form.danger.title': 'Небезпечна зона',
      'form.danger.desc':
          'Видалення товару призведе до анулювання історії оновлень та скасування запланованих нагадувань.',
      'form.danger.btn': 'Видалити товар з бази даних',

      // Notifications Screen
      'notifications.title': 'Сповіщення',
      'notifications.new_count': '{count} нових',
      'notifications.mark_all_read': 'Позначити всі як прочитані',
      'notifications.mark_all_toast': 'Усі сповіщення позначено як прочитані',
      'notifications.tab.all': 'Всі ({count})',
      'notifications.tab.important': 'Важливі ({count})',
      'notifications.tab.unread': 'Непрочитані ({count})',
      'notifications.tab.read': 'Прочитані ({count})',
      'notifications.empty': 'У цій категорії немає сповіщень.',
      'notifications.delete_tooltip': 'Видалити сповіщення',
      'notif.n-1.title': 'Гарантія закінчується через 30 днів',
      'notif.n-1.message':
          'Гарантія на Ноутбук ASUS ROG Zephyrus G16 закінчується 20.04.2025. Перевірте працездатність пристрою.',
      'notif.n-1.time': 'Сьогодні, 10:30',
      'notif.n-1.action': 'Деталі товару →',
      'notif.n-2.badge': 'УВАГА • 4 ДНІ',
      'notif.n-2.title': 'Критично: залишилося 4 дні!',
      'notif.n-2.message':
          'Гарантія на Пральна машина LG AI DD Steam спливає 10.12.2024! Оформіть сервісне звернення у разі неполадок.',
      'notif.n-2.time': 'Вчора, 18:15',
      'notif.n-2.action': 'Переглянути гарантію',
      'notif.n-3.title': 'Гарантійний термін вичерпано',
      'notif.n-3.message':
          "Гарантія на Кавомашина De'Longhi Magnifica Evo завершилась (05.11.2023). Товар переміщено в архів.",
      'notif.n-3.time': '3 дні тому',
      'notif.n-3.action': 'Архівований',
      'notif.n-4.title': 'Дані успішно синхронізовано',
      'notif.n-4.message': 'Всі покупки та прикріплені чеки збережені в хмарі.',
      'notif.n-4.time': '2 хвилини тому',
      'notif.n-4.action': 'Синхронізовано',
      'notif.n-5.title': 'Резервна копія створена',
      'notif.n-5.message':
          'Товари та скани чеків успішно збережено на захищеному сервері.',
      'notif.n-5.time': '5 днів тому',
      'notif.n-5.action': 'Хмарний бекап',

      // Export Screen
      'export.title': 'Експорт моїх даних',
      'export.subtitle':
          'Сформуйте виписку за всіма покупками та гарантійними талонами у зручному форматі',
      'export.format_title': 'Формат документа',
      'export.pdf.title': 'PDF звіт',
      'export.pdf.subtitle':
          'Офіційний документ із фотографіями чеків, печатками та повною історією',
      'export.pdf.badge': 'Рекомендовано',
      'export.pdf.size': '~4.2 МБ',
      'export.csv.title': 'CSV таблиця',
      'export.csv.subtitle':
          'Таблиця для Excel або Google Таблиць з усіма параметрами',
      'export.csv.badge': 'Легкий формат',
      'export.csv.size': '~18 КБ',
      'export.preview.title': 'Попередній перегляд виписки',
      'export.preview.ready': 'Готово до друку',
      'export.preview.archive': 'Архів чеків #EXP-9042',
      'export.preview.owner': 'Власник: {owner} ({count} записів)',
      'export.preview.encryption': 'Шифрування: AES-256 GCM',
      'export.settings.title': 'Налаштування експорту',
      'export.settings.filename': 'Назва файлу',
      'export.settings.range': 'Діапазон вибірки',
      'export.settings.range_all': 'Всі товари ({count} шт)',
      'export.settings.range_active': 'Лише активні гарантії',
      'export.settings.scans': 'Скан-копії чеків та квитанцій',
      'export.settings.scans_sub': 'Додає графічні зображення у звіт',
      'export.settings.tech': 'Детальна тех. інформація',
      'export.settings.tech_sub': 'Серійні номери, IMEI та артикули виробника',
      'export.fields.title': 'Поля для вибірки',
      'export.fields.selected': 'Обрано {count} з 4',
      'export.fields.title_cat': 'Назва товару та категорія',
      'export.fields.date_price': 'Дата придбання та вартість',
      'export.fields.status': 'Термін та статус гарантії',
      'export.fields.serial': 'Серійні номери та виробник',
      'export.btn.download': 'Завантажити звіт ({format})',
      'export.btn.generating': 'Формування файлу...',
      'export.footer_note':
          'Вимога 12: Користувач експортує дані у PDF/CSV з шифруванням. Ваші персональні дані захищені локальним криптографічним ключем перед збереженням.',
      'export.toast.title': 'Звіт {format} успішно сформовано ({count} записів)',
      'export.toast.subtitle': 'Файл: {file}',
      'export.toast.error': 'Помилка під час формування файлу',

      // Profile Screen
      'profile.title': 'Профіль',
      'profile.subtitle': 'Керуйте особистими даними та безпекою',
      'profile.saving': 'Збереження...',
      'profile.changes_cancelled': 'Зміни скасовано',
      'profile.sec.personal': 'Персональна інформація',
      'profile.field.first_name': "Ім'я",
      'profile.field.first_name_err': "Введіть ім'я",
      'profile.field.last_name': 'Прізвище',
      'profile.field.email': 'Електронна пошта',
      'profile.field.phone': 'Номер телефону',
      'profile.field.reg_date': 'Дата реєстрації',
      'profile.sec.settings': 'Налаштування застосунку ',
      'profile.field.language': 'Мова інтерфейсу',
      'profile.field.theme': 'Тема оформлення',
      'profile.theme.light': 'Світла',
      'profile.theme.dark': 'Темна',
      'profile.theme.auto': 'Авто',
      'profile.sec.notifications': 'Сповіщення та нагадування',
      'profile.switch.push': 'Push-сповіщення',
      'profile.switch.push_sub': 'Закінчення гарантій та важливі події',
      'profile.switch.email': 'Email-нагадування',
      'profile.switch.email_sub': 'Листи за 30 та 7 днів до фінішу',
      'profile.switch.monthly': 'Щомісячний звіт',
      'profile.switch.monthly_sub': 'Аналітика та сума витрат на покупки',
      'profile.sec.security': 'Безпека та пароль',
      'profile.field.curr_pass': 'Поточний пароль',
      'profile.field.curr_pass_hint': 'Введіть поточний пароль для підтвердження',
      'profile.field.curr_pass_err':
          'Введіть поточний пароль для переавтентифікації',
      'profile.field.new_pass': 'Новий пароль',
      'profile.field.new_pass_hint': 'Введіть новий пароль',
      'profile.field.new_pass_err_empty': 'Введіть новий пароль',
      'profile.field.new_pass_err_short': 'Мінімум 8 символів',
      'profile.btn.updating_pass': 'Оновлення...',
      'profile.btn.update_pass': 'Оновити пароль',
      'profile.btn.export': 'Експортувати мої дані (PDF / CSV)',
      'profile.btn.sign_out': 'Вийти з акаунта',
      'profile.btn.delete_account': 'Видалити акаунт назавжди',
      'profile.avatar.title': 'Змінити фото профілю',
      'profile.avatar.presets': 'Оберіть із готових зображень:',
      'profile.avatar.custom_label': 'Або введіть власне HTTPS-посилання',
      'profile.avatar.https_err': 'Посилання має починатися з https://',
      'profile.delete_dialog.title': 'Видалити акаунт?',
      'profile.delete_dialog.body':
          'Усі збережені чеки та обліковий запис буде видалено без можливості відновлення.',

      // Password Strength
      'password.strength': 'Складність пароля',
      'password.weak': 'Слабкий',
      'password.medium': 'Середній',
      'password.strong': 'Надійний',
      'password.enter': 'Введіть пароль',
      'password.level_suffix': '{level} рівень',
      'password.req.length': '8+ символів',
      'password.req.digits': 'Цифри',
      'password.req.special': 'Спецсимволи',

      // Auth Screens
      'auth.login.welcome': 'Ласкаво просимо назад',
      'auth.login.subtitle':
          'Увійдіть для доступу до збережених чеків та гарантій',
      'auth.login.remember': "Запам'ятати мене",
      'auth.login.forgot': 'Забули пароль?',
      'auth.login.loading': 'Вхід...',
      'auth.login.submit': 'Увійти',
      'auth.login.or_with': 'або увійти через',
      'auth.login.google': 'Продовжити через Google',
      'auth.login.new_user': 'Новий користувач?',
      'auth.login.register': 'Зареєструватися',
      'auth.login.success': 'Успішний вхід у систему!',
      'auth.field.password': 'Пароль',
      'auth.err.email_empty': 'Введіть електронну пошту',
      'auth.err.email_invalid': 'Некоректний формат електронної пошти',
      'auth.err.password_empty': 'Введіть пароль',
      'auth.err.password_short': 'Пароль має містити щонайменше 8 символів',

      'auth.register.title': 'Створіть акаунт',
      'auth.register.subtitle': 'Приєднайтесь до Менеджера гарантій',
      'auth.register.have_account': 'Вже маєте акаунт?',
      'auth.register.first_name_hint': 'Олександр',
      'auth.register.first_name_min': 'Мінімум 2 символи',
      'auth.register.last_name_hint': 'Коваленко',
      'auth.register.last_name_err': 'Введіть прізвище',
      'auth.register.email_available': 'Вільний e-mail',
      'auth.register.phone_err_empty': 'Введіть номер телефону',
      'auth.register.phone_err_digits': 'Введіть 9 цифр номера після +380',
      'auth.register.terms':
          'Приймаю умови обслуговування та політику приватності',
      'auth.register.terms_err': 'Необхідно прийняти умови обслуговування',
      'auth.register.loading': 'Реєстрація...',
      'auth.register.success': 'Акаунт успішно створено!',

      'auth.forgot.title': 'Відновлення пароля',
      'auth.forgot.subtitle':
          'Вкажіть e-mail, і ми надішлемо посилання для створення нового пароля',
      'auth.forgot.remembered': 'Згадали пароль?',
      'auth.forgot.sent_banner':
          'Лист із посиланням для відновлення надіслано на вашу пошту.',
      'auth.forgot.sending': 'Надсилання...',
      'auth.forgot.resend': 'Надіслати ще раз',
      'auth.forgot.send': 'Надіслати посилання',
      'auth.forgot.back': 'Повернутися до входу',
      'auth.forgot.toast_title': 'Лист надіслано',
      'auth.forgot.toast_sub': 'Перевірте вхідні повідомлення та папку Спам',

      // BLoC & Repository messages
      'bloc.profile.saved': 'Дані профілю та налаштування збережено',
      'bloc.profile.avatar_updated': 'Фото профілю оновлено',
      'bloc.profile.password_updated': 'Пароль успішно оновлено',
      'bloc.warranty.filters_applied': 'Фільтри застосовано',
      'bloc.warranty.filters_reset': 'Усі фільтри скинуто',
      'bloc.warranty.created': 'Товар «{title}» додано до реєстру',
      'bloc.warranty.updated': 'Зміни для «{title}» збережено',
      'bloc.warranty.deleted': 'Запис про товар остаточно видалено',
      'bloc.warranty.doc_attached': 'Чек «{title}» прикріплено',
      'bloc.warranty.doc_deleted': 'Документ видалено',

      'repo.auth.signup_fail': 'Не вдалося зареєструватися. Спробуйте пізніше.',
      'repo.auth.signin_fail':
          'Не вдалося увійти. Перевірте з\'єднання з мережею.',
      'repo.auth.google_fail': 'Не вдалося виконати вхід через Google.',
      'repo.auth.unauthorized': 'Користувач не авторизований.',
      'repo.auth.session_expired': 'Сеанс завершено. Увійдіть повторно.',
      'repo.auth.err.invalid_email': 'Невірний формат електронної пошти.',
      'repo.auth.err.user_disabled': 'Цей обліковий запис заблоковано.',
      'repo.auth.err.invalid_credential':
          'Не вдалося увійти. Перевірте email і пароль.',
      'repo.auth.err.email_in_use':
          'Обліковий запис із цією поштою вже існує.',
      'repo.auth.err.weak_password':
          'Пароль занадто слабкий (мінімум 6 символів).',
      'repo.auth.err.requires_recent_login':
          'З міркувань безпеки потрібно ввести поточний пароль або перезайти в акаунт.',
      'repo.auth.err.already_linked':
          'Цей спосіб входу вже прив\'язаний до акаунту.',
      'repo.auth.err.too_many_requests':
          'Забагато спроб. Зачекайте кілька хвилин і спробуйте знову.',
      'repo.auth.err.network': 'Відсутнє підключення до Інтернету.',
      'repo.auth.err.default': 'Помилка авторизації ({code}). Спробуйте ще раз.',
    },
    'en': {
      // App / Common
      'app.title': 'Warranty Manager',
      'common.cancel': 'Cancel',
      'common.delete': 'Delete',
      'common.save_changes': 'Save Changes',
      'common.apply': 'Apply',
      'common.reset': 'Reset',
      'common.back': 'Back',
      'common.go_back': 'Go back',
      'common.view': 'View',
      'common.edit': 'Edit',
      'common.download': 'Download',
      'common.user_default': 'User',
      'common.synced': 'Synced',
      'common.sync_status': 'Synced 2 min ago',

      // Navigation
      'nav.home': 'Home',
      'nav.notifications': 'Notifications',
      'nav.profile': 'Profile',

      // Categories
      'cat.electronics': 'Electronics',
      'cat.appliances': 'Home Appliances',
      'cat.furniture': 'Furniture',
      'cat.clothing': 'Clothing & Shoes',
      'cat.other': 'Other',

      // Units
      'unit.months': 'months',
      'unit.years': 'years',
      'unit.days': 'days',

      // Warranty Statuses
      'status.active': 'Active warranty',
      'status.expiring': 'Expiring < 30 days',
      'status.critical': 'Critical < 7 days',
      'status.expired': 'Expired / Archive',
      'status_label.active': 'Active ({days} days left)',
      'status_label.expiring': 'Expiring ({days} days)',
      'status_label.critical': 'Critical ({days} days!)',
      'status_label.expired': 'Expired',
      'end_label.until': 'until {date}',
      'end_label.expired_on': 'Expired on {date}',

      // Sort & Date ranges
      'sort.date_newest': 'By purchase date (newest first)',
      'sort.expiry_critical': 'By warranty expiry (critical first)',
      'sort.price_high': 'By price (high to low)',
      'sort.name_az': 'By name (A-Z)',
      'range.last_month': 'Last month',
      'range.this_year': 'This year',
      'range.all_time': 'All time',

      // Document badges & notes
      'doc.type.png_receipt': 'PNG RECEIPT',
      'doc.type.pdf_card': 'PDF WARRANTY',
      'doc.type.pdf_receipt': 'PDF RECEIPT',
      'doc.type.png_card': 'PNG WARRANTY',
      'doc.type.jpg_act': 'JPG ACT',
      'doc.verify.ocr_ok': 'OCR verified successfully',
      'doc.verify.ocr_short': 'OCR verified',
      'doc.verify.applecare': 'Official AppleCare',
      'doc.verify.tax_receipt': 'Official fiscal receipt',
      'doc.verify.serial_verified': 'Serial number verified',
      'doc.verify.rozetka_receipt': 'Rozetka e-receipt',
      'card.doc_note.ocr': 'Receipt verified by OCR',
      'card.doc_note.two_files': '2 files attached',
      'card.doc_note.attention': 'Needs attention',

      // Dashboard & SummaryCard
      'dashboard.title': 'My Purchases',
      'dashboard.fab_tooltip': 'Add new item',
      'dashboard.search_hint': 'Search items by name or brand...',
      'dashboard.filter_tooltip': 'Advanced filtering and sorting',
      'dashboard.chip.all': 'All ({count})',
      'dashboard.chip.active': 'Active ({count})',
      'dashboard.chip.expiring': 'Expiring ({count})',
      'dashboard.chip.critical': 'Critical ({count})',
      'dashboard.chip.expired': 'Expired ({count})',
      'dashboard.sort_tooltip': 'Change sorting',
      'dashboard.view_list': 'Show as list (ListView)',
      'dashboard.view_grid': 'Show as grid (GridView)',
      'dashboard.showing': 'Showing: {shown} of {total}',
      'dashboard.empty': 'Nothing found. Try changing your search query or filter.',
      'dashboard.reset_all': 'Reset all filters',
      'summary.total': 'Total items: {total}',
      'summary.weekly_chip': '2 this week',
      'summary.active': 'Under warranty: {count}',
      'summary.expired': 'Expired: {count}',

      // WarrantyCard
      'card.actions_tooltip': 'Item actions',
      'card.action.view': 'View details & receipts',
      'card.action.edit': 'Edit item',
      'card.action.delete': 'Delete item',
      'card.receipt_chip': 'Receipt',
      'card.btn.archive_details': 'Archive Details',
      'card.btn.extend': 'Renew',

      // Delete Warranty Dialog
      'delete_dialog.banner': 'REQUIREMENT 7: DELETE ITEM',
      'delete_dialog.title': 'Delete item?',
      'delete_dialog.serial': 'Serial number: S/N: {serial}',
      'delete_dialog.body':
          'Are you sure you want to delete «{title}»? This action cannot be undone. All linked documents, fiscal receipts, and warranty reminders will also be permanently deleted.',
      'delete_dialog.confirm_checkbox':
          'I understand that I will lose access to saved receipts and warranty history',
      'delete_dialog.badge.receipts': '{count} receipts',
      'delete_dialog.badge.notifications': '1 notification',
      'delete_dialog.badge.no_backup': 'No backup',
      'delete_dialog.btn.delete': 'Delete permanently',
      'delete_dialog.toast': 'Item deleted',
      'delete_dialog.footer': 'Protected request via secure session token',

      // Filter Screen
      'filter.title': 'Filter & Sort Items',
      'filter.subtitle':
          'Configure search criteria by category, warranty status, and receipts',
      'filter.search_hint': 'Enter item name, brand, or serial number...',
      'filter.found': 'Items found: {count}',
      'filter.active_count': '{count} filters active',
      'filter.sec.category': '1. Category',
      'filter.sec.status': '2. Warranty Status',
      'filter.status.all': 'All items',
      'filter.sec.dates': '3. Purchase Date Range',
      'filter.period_label': 'Purchase period',
      'filter.date_from': 'From (dd.mm.yyyy)',
      'filter.date_to': 'To (dd.mm.yyyy)',
      'filter.sec.sort': '4. Sorting',
      'filter.sec.receipts': '5. Documents & Receipts',
      'filter.only_receipts': 'Only items with attached receipts',
      'filter.preview_title': 'Matching items',
      'filter.results_count': '{count} results',
      'filter.empty': 'No items match the selected filters.',
      'filter.purchased_prefix': 'Purchased: {date} • {store}',
      'filter.apply_btn': 'Apply filters ({count} items)',

      // Warranty Detail Screen
      'detail.header': 'Warranty Details',
      'detail.not_found': 'Item not found',
      'detail.model_badge': 'Model: {model}',
      'detail.serial_mfg': 'S/N: {serial} • Manufacturer: {manufacturer}',
      'detail.price_label': 'Purchase Price',
      'detail.date_store': 'Date & Store',
      'detail.percent_left': '{percent}% left',
      'detail.notes': 'Notes: {notes}',
      'detail.docs_title': 'Receipts & Fiscal Documents',
      'detail.docs_count': '{count} documents',
      'detail.docs_empty':
          'No receipts or warranty cards have been attached to this item yet.',
      'detail.doc_added': 'Added: {date}',
      'detail.doc_downloaded': 'File downloaded to device',
      'detail.doc_delete_tooltip': 'Delete receipt',
      'detail.upload.title': 'Add new receipt or warranty card',
      'detail.upload.subtitle':
          'Drag a receipt here or take a photo with your smartphone\nFormats: JPG, PNG, PDF up to 10 MB',
      'detail.upload.btn': 'Choose File / Scan Receipt',
      'detail.upload.camera_tooltip': 'Camera',
      'detail.btn.edit_item': 'Edit item details',
      'detail.add_doc.file_label': 'Document file name',
      'detail.add_doc.type_label': 'Document type',
      'detail.add_doc.verify_label': 'Verification status',
      'detail.add_doc.submit': 'Upload receipt',
      'detail.add_doc.toast': 'Document added successfully',
      'detail.preview.product': 'Product:',
      'detail.preview.model': 'Model:',
      'detail.preview.serial': 'Serial No.:',
      'detail.preview.date': 'Purchase date:',
      'detail.preview.warranty': 'Warranty:',
      'detail.preview.total': 'TOTAL PAID:',
      'detail.preview.close': 'Close preview',

      // Warranty Form Screen
      'form.title_edit': 'Edit Item',
      'form.title_add': 'Add New Item',
      'form.badge.active_days': 'Active warranty - 280 days left',
      'form.badge.edited_fields': '2 fields edited',
      'form.subtitle':
          'Update device details, warranty terms, or attached fiscal receipts.',
      'form.btn.delete_item': 'Delete item',
      'form.btn.create': 'Create record',
      'form.sec.basic': 'Basic Information',
      'form.field.title': 'PRODUCT NAME',
      'form.field.title_hint': 'e.g., Apple iPhone 15 Pro Max',
      'form.field.title_error': 'Enter product name',
      'form.field.category': 'CATEGORY',
      'form.field.manufacturer': 'MANUFACTURER',
      'form.field.model': 'MODEL',
      'form.field.serial': 'SERIAL NUMBER (S/N)',
      'form.sec.purchase': 'Purchase & Warranty',
      'form.field.purchase_date': 'PURCHASE DATE',
      'form.field.purchase_date_error': 'Enter purchase date',
      'form.field.store': 'STORE / PLACE OF PURCHASE',
      'form.field.price': 'ITEM PRICE',
      'form.field.currency': 'CURRENCY',
      'form.field.duration': 'WARRANTY DURATION',
      'form.field.unit': 'DURATION UNIT',
      'form.field.notes': 'DESCRIPTION / COMMENTS & NOTES',
      'form.field.notes_hint': 'Additional warranty terms or accessories...',
      'form.encryption.title': 'Data Encryption & Security',
      'form.encryption.desc':
          'All fiscal data changes are encrypted with AES-256 and synced with the secure warranty database.',
      'form.encryption.updated': 'Last updated: today',
      'form.preview.header': 'DEVICE CARD',
      'form.preview.in_db': 'Saved',
      'form.preview.draft': 'Draft',
      'form.preview.new_device': 'New device',
      'form.preview.not_specified': 'Not specified',
      'form.preview.left': 'Warranty remaining:',
      'form.preview.left_val': '280 days (76%)',
      'form.preview.purchased': 'Purchased: {date}',
      'form.preview.valid_until': 'Valid until: 15.09.2025',
      'form.receipts.title': 'Attached Receipts (Req. 8)',
      'form.receipts.one_file': '1 file',
      'form.receipts.uploaded': 'PNG, 2.4 MB • Uploaded',
      'form.receipts.ocr': '✓ OCR Verified',
      'form.receipts.save_first': 'Save the item first to view receipts',
      'form.receipts.replace': 'Replace receipt',
      'form.receipts.replaced_toast': 'New receipt file selected',
      'form.receipts.add_card': 'Add warranty card / act',
      'form.receipts.queued_toast': 'Warranty card added to upload queue',
      'form.danger.title': 'Danger Zone',
      'form.danger.desc':
          'Deleting this item will erase its update history and cancel scheduled reminders.',
      'form.danger.btn': 'Delete item from database',

      // Notifications Screen
      'notifications.title': 'Notifications',
      'notifications.new_count': '{count} new',
      'notifications.mark_all_read': 'Mark all as read',
      'notifications.mark_all_toast': 'All notifications marked as read',
      'notifications.tab.all': 'All ({count})',
      'notifications.tab.important': 'Important ({count})',
      'notifications.tab.unread': 'Unread ({count})',
      'notifications.tab.read': 'Read ({count})',
      'notifications.empty': 'No notifications in this category.',
      'notifications.delete_tooltip': 'Delete notification',
      'notif.n-1.title': 'Warranty expires in 30 days',
      'notif.n-1.message':
          'Warranty for ASUS ROG Zephyrus G16 expires on 20.04.2025. Check your device condition.',
      'notif.n-1.time': 'Today, 10:30',
      'notif.n-1.action': 'Item details →',
      'notif.n-2.badge': 'WARNING • 4 DAYS',
      'notif.n-2.title': 'Critical: 4 days remaining!',
      'notif.n-2.message':
          'Warranty for LG AI DD Steam Washing Machine expires on 10.12.2024! Submit a service request if needed.',
      'notif.n-2.time': 'Yesterday, 18:15',
      'notif.n-2.action': 'View warranty',
      'notif.n-3.title': 'Warranty period expired',
      'notif.n-3.message':
          "Warranty for De'Longhi Magnifica Evo Coffee Machine expired (05.11.2023). Item moved to archive.",
      'notif.n-3.time': '3 days ago',
      'notif.n-3.action': 'Archived',
      'notif.n-4.title': 'Data synced successfully',
      'notif.n-4.message':
          'All purchases and attached receipts are saved in the cloud.',
      'notif.n-4.time': '2 minutes ago',
      'notif.n-4.action': 'Synced',
      'notif.n-5.title': 'Backup created',
      'notif.n-5.message':
          'Items and receipt scans have been safely backed up to the secure server.',
      'notif.n-5.time': '5 days ago',
      'notif.n-5.action': 'Cloud backup',

      // Export Screen
      'export.title': 'Export My Data',
      'export.subtitle':
          'Generate a statement for all your purchases and warranty cards in a convenient format',
      'export.format_title': 'Document Format',
      'export.pdf.title': 'PDF Report',
      'export.pdf.subtitle':
          'Official document with receipt photos, stamps, and complete history',
      'export.pdf.badge': 'Recommended',
      'export.pdf.size': '~4.2 MB',
      'export.csv.title': 'CSV Spreadsheet',
      'export.csv.subtitle':
          'Spreadsheet for Excel or Google Sheets with all parameters',
      'export.csv.badge': 'Lightweight',
      'export.csv.size': '~18 KB',
      'export.preview.title': 'Statement Preview',
      'export.preview.ready': 'Ready to print',
      'export.preview.archive': 'Receipt Archive #EXP-9042',
      'export.preview.owner': 'Owner: {owner} ({count} records)',
      'export.preview.encryption': 'Encryption: AES-256 GCM',
      'export.settings.title': 'Export Settings',
      'export.settings.filename': 'File Name',
      'export.settings.range': 'Selection Range',
      'export.settings.range_all': 'All items ({count} pcs)',
      'export.settings.range_active': 'Active warranties only',
      'export.settings.scans': 'Scanned receipts & invoices',
      'export.settings.scans_sub': 'Includes receipt images in the report',
      'export.settings.tech': 'Detailed technical info',
      'export.settings.tech_sub': 'Serial numbers, IMEI, and manufacturer SKUs',
      'export.fields.title': 'Fields to Include',
      'export.fields.selected': '{count} of 4 selected',
      'export.fields.title_cat': 'Product name and category',
      'export.fields.date_price': 'Purchase date and price',
      'export.fields.status': 'Warranty period and status',
      'export.fields.serial': 'Serial numbers and manufacturer',
      'export.btn.download': 'Download Report ({format})',
      'export.btn.generating': 'Generating file...',
      'export.footer_note':
          'Requirement 12: User exports encrypted data to PDF/CSV. Your personal data is protected by a local cryptographic key before saving.',
      'export.toast.title': '{format} report generated ({count} records)',
      'export.toast.subtitle': 'File: {file}',
      'export.toast.error': 'Failed to generate file',

      // Profile Screen
      'profile.title': 'Profile',
      'profile.subtitle': 'Manage personal information and security',
      'profile.saving': 'Saving...',
      'profile.changes_cancelled': 'Changes discarded',
      'profile.sec.personal': 'Personal Information',
      'profile.field.first_name': 'First Name',
      'profile.field.first_name_err': 'Enter first name',
      'profile.field.last_name': 'Last Name',
      'profile.field.email': 'Email Address',
      'profile.field.phone': 'Phone Number',
      'profile.field.reg_date': 'Registration Date',
      'profile.sec.settings': 'App Settings (SharedPreferences)',
      'profile.field.language': 'Interface Language',
      'profile.field.theme': 'Appearance Theme',
      'profile.theme.light': 'Light',
      'profile.theme.dark': 'Dark',
      'profile.theme.auto': 'Auto',
      'profile.sec.notifications': 'Notifications & Reminders',
      'profile.switch.push': 'Push Notifications',
      'profile.switch.push_sub': 'Expiring warranties and important events',
      'profile.switch.email': 'Email Reminders',
      'profile.switch.email_sub': 'Emails 30 and 7 days before expiry',
      'profile.switch.monthly': 'Monthly Report',
      'profile.switch.monthly_sub': 'Analytics and purchase spending summary',
      'profile.sec.security': 'Security & Password',
      'profile.field.curr_pass': 'Current Password',
      'profile.field.curr_pass_hint': 'Enter current password to confirm',
      'profile.field.curr_pass_err':
          'Enter current password for re-authentication',
      'profile.field.new_pass': 'New Password',
      'profile.field.new_pass_hint': 'Enter new password',
      'profile.field.new_pass_err_empty': 'Enter new password',
      'profile.field.new_pass_err_short': 'Minimum 8 characters',
      'profile.btn.updating_pass': 'Updating...',
      'profile.btn.update_pass': 'Update Password',
      'profile.btn.export': 'Export My Data (PDF / CSV)',
      'profile.btn.sign_out': 'Sign Out',
      'profile.btn.delete_account': 'Delete Account Permanently',
      'profile.avatar.title': 'Change Profile Photo',
      'profile.avatar.presets': 'Choose from preset avatars:',
      'profile.avatar.custom_label': 'Or enter a custom HTTPS URL',
      'profile.avatar.https_err': 'URL must start with https://',
      'profile.delete_dialog.title': 'Delete account?',
      'profile.delete_dialog.body':
          'All saved receipts and your account will be permanently deleted without the ability to recover.',

      // Password Strength
      'password.strength': 'Password strength',
      'password.weak': 'Weak',
      'password.medium': 'Medium',
      'password.strong': 'Strong',
      'password.enter': 'Enter password',
      'password.level_suffix': '{level} level',
      'password.req.length': '8+ characters',
      'password.req.digits': 'Digits',
      'password.req.special': 'Special chars',

      // Auth Screens
      'auth.login.welcome': 'Welcome Back',
      'auth.login.subtitle': 'Sign in to access your saved receipts and warranties',
      'auth.login.remember': 'Remember me',
      'auth.login.forgot': 'Forgot password?',
      'auth.login.loading': 'Signing in...',
      'auth.login.submit': 'Sign In',
      'auth.login.or_with': 'or continue with',
      'auth.login.google': 'Continue with Google',
      'auth.login.new_user': 'New user?',
      'auth.login.register': 'Sign Up',
      'auth.login.success': 'Signed in successfully!',
      'auth.field.password': 'Password',
      'auth.err.email_empty': 'Enter email address',
      'auth.err.email_invalid': 'Invalid email format',
      'auth.err.password_empty': 'Enter password',
      'auth.err.password_short': 'Password must be at least 8 characters',

      'auth.register.title': 'Create Account',
      'auth.register.subtitle': 'Join Warranty Manager',
      'auth.register.have_account': 'Already have an account?',
      'auth.register.first_name_hint': 'Oleksandr',
      'auth.register.first_name_min': 'Minimum 2 characters',
      'auth.register.last_name_hint': 'Kovalenko',
      'auth.register.last_name_err': 'Enter last name',
      'auth.register.email_available': 'Available e-mail',
      'auth.register.phone_err_empty': 'Enter phone number',
      'auth.register.phone_err_digits': 'Enter 9 digits after +380',
      'auth.register.terms': 'I accept the Terms of Service and Privacy Policy',
      'auth.register.terms_err': 'You must accept the Terms of Service',
      'auth.register.loading': 'Signing up...',
      'auth.register.success': 'Account created successfully!',

      'auth.forgot.title': 'Password Recovery',
      'auth.forgot.subtitle':
          'Enter your e-mail and we will send a link to create a new password',
      'auth.forgot.remembered': 'Remembered your password?',
      'auth.forgot.sent_banner':
          'A password recovery link has been sent to your email.',
      'auth.forgot.sending': 'Sending...',
      'auth.forgot.resend': 'Send again',
      'auth.forgot.send': 'Send link',
      'auth.forgot.back': 'Back to Sign In',
      'auth.forgot.toast_title': 'Email sent',
      'auth.forgot.toast_sub': 'Check your inbox and Spam folder',

      // BLoC & Repository messages
      'bloc.profile.saved': 'Profile data and settings saved',
      'bloc.profile.avatar_updated': 'Profile photo updated',
      'bloc.profile.password_updated': 'Password updated successfully',
      'bloc.warranty.filters_applied': 'Filters applied',
      'bloc.warranty.filters_reset': 'All filters reset',
      'bloc.warranty.created': 'Item «{title}» added to registry',
      'bloc.warranty.updated': 'Changes for «{title}» saved',
      'bloc.warranty.deleted': 'Item record permanently deleted',
      'bloc.warranty.doc_attached': 'Receipt «{title}» attached',
      'bloc.warranty.doc_deleted': 'Document deleted',

      'repo.auth.signup_fail': 'Could not register. Please try again later.',
      'repo.auth.signin_fail': 'Could not sign in. Check your network connection.',
      'repo.auth.google_fail': 'Could not sign in with Google.',
      'repo.auth.unauthorized': 'User is not authenticated.',
      'repo.auth.session_expired': 'Session expired. Please sign in again.',
      'repo.auth.err.invalid_email': 'Invalid email format.',
      'repo.auth.err.user_disabled': 'This account has been disabled.',
      'repo.auth.err.invalid_credential':
          'Could not sign in. Check your email and password.',
      'repo.auth.err.email_in_use': 'An account with this email already exists.',
      'repo.auth.err.weak_password':
          'Password is too weak (minimum 6 characters).',
      'repo.auth.err.requires_recent_login':
          'For security reasons, enter your current password or sign in again.',
      'repo.auth.err.already_linked':
          'This sign-in method is already linked to the account.',
      'repo.auth.err.too_many_requests':
          'Too many attempts. Please wait a few minutes and try again.',
      'repo.auth.err.network': 'No internet connection.',
      'repo.auth.err.default': 'Authentication error ({code}). Please try again.',
    },
  };
}

/// InheritedWidget that notifies all descendant widgets when the active language changes.
class AppLocalizationScope extends InheritedWidget {
  final AppLocalizations localizations;

  const AppLocalizationScope({
    super.key,
    required this.localizations,
    required super.child,
  });

  @override
  bool updateShouldNotify(AppLocalizationScope oldWidget) =>
      localizations.language != oldWidget.localizations.language;
}

/// Ergonomic extension on [BuildContext] for key-value localization.
extension LocalizationContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);

  String tr(String key, {Map<String, String> params = const {}}) =>
      AppLocalizations.of(this).get(key, params: params);
}
