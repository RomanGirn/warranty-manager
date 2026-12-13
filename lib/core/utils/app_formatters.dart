import '../models/warranty_item.dart';
import '../repositories/storage_repository.dart';

/// Спільні утиліти форматування дат, валідації та побудови документів.
class AppFormatters {
  AppFormatters._();

  static final RegExp _emailRegex = RegExp(r'^[\w\-.]+@([\w-]+\.)+[\w-]{2,4}$');

  /// Форматує дату у вигляд `dd.MM.yyyy`.
  static String formatDate(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$d.$m.${date.year}';
  }

  /// Повертає поточну дату у форматі `dd.MM.yyyy`.
  static String today() => formatDate(DateTime.now());

  /// Перевіряє коректність формату електронної пошти.
  static bool isValidEmail(String value) => _emailRegex.hasMatch(value.trim());

  /// Створює метадані [WarrantyDocument] із результату завантаження у Supabase Storage.
  static WarrantyDocument buildDocumentFromUpload({
    required UploadedFileResult uploaded,
    String verificationNote = 'Завантажено у Supabase Storage',
  }) {
    final ext = uploaded.fileName.contains('.')
        ? uploaded.fileName.split('.').last.toUpperCase()
        : 'FILE';
    final typeBadge = ext == 'PDF' ? 'PDF ДОКУМЕНТ' : '$ext ЧЕК';

    return WarrantyDocument(
      id: '',
      title: uploaded.fileName,
      typeBadge: typeBadge,
      addedDate: today(),
      fileSize: uploaded.formattedSize,
      verificationNote: verificationNote,
      isVerified: true,
      fileUrl: uploaded.publicUrl,
      storagePath: uploaded.storagePath,
      mimeType: uploaded.mimeType,
    );
  }
}
