import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:mime/mime.dart';
import '../config/supabase_config.dart';

/// Результат завантаження файлу в хмарне сховище.
class UploadedFileResult {
  final String fileName;
  final String publicUrl;
  final String storagePath;
  final String bucket;
  final String mimeType;
  final int sizeBytes;

  const UploadedFileResult({
    required this.fileName,
    required this.publicUrl,
    required this.storagePath,
    required this.bucket,
    required this.mimeType,
    required this.sizeBytes,
  });

  String get formattedSize {
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }
}

/// Контракт репозиторію для роботи з хмарним файловим сховищем (Лаб 6, Завдання 8).
abstract interface class StorageRepository {
  Future<UploadedFileResult> uploadReceipt({
    required Uint8List bytes,
    required String fileName,
    required String warrantyId,
    String? contentType,
    void Function(double progress)? onProgress,
  });

  Future<UploadedFileResult> uploadAvatar({
    required Uint8List bytes,
    required String fileName,
    required String userId,
    String? contentType,
    void Function(double progress)? onProgress,
  });

  Future<void> deleteFile({
    required String bucket,
    required String storagePath,
  });
}

/// Реалізація хмарного сховища через REST API Supabase Storage за допомогою бібліотеки Dio
/// (Лабораторна робота №6, Завдання 8b та демонстрація REST API з Dio).
class SupabaseStorageRepository implements StorageRepository {
  final Dio _dio;

  SupabaseStorageRepository({Dio? dio}) : _dio = dio ?? _createDioClient();

  static Dio _createDioClient() {
    final dio = Dio(
      BaseOptions(
        baseUrl: SupabaseConfig.supabaseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 30),
        headers: {
          'apikey': SupabaseConfig.supabaseAnonKey,
          'Authorization': 'Bearer ${SupabaseConfig.supabaseAnonKey}',
        },
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          options.headers['apikey'] = SupabaseConfig.supabaseAnonKey;
          options.headers['Authorization'] =
              'Bearer ${SupabaseConfig.supabaseAnonKey}';
          return handler.next(options);
        },
        onError: (DioException e, handler) {
          return handler.next(e);
        },
      ),
    );

    return dio;
  }

  String _sanitizeFileName(String rawName) {
    return rawName
        .replaceAll(RegExp(r'[^\w.\-]+'), '_')
        .replaceAll(RegExp(r'_+'), '_');
  }

  Future<UploadedFileResult> _uploadBytes({
    required String bucket,
    required String storagePath,
    required Uint8List bytes,
    required String fileName,
    String? contentType,
    void Function(double progress)? onProgress,
  }) async {
    if (!SupabaseConfig.isConfigured) {
      throw 'Supabase Storage ще не налаштовано. Вкажіть SUPABASE_URL та SUPABASE_ANON_KEY у lib/core/config/supabase_config.dart (див. LAB6_GUIDE.md).';
    }

    final resolvedMime =
        contentType ?? lookupMimeType(fileName, headerBytes: bytes) ?? 'application/octet-stream';

    try {
      final response = await _dio.post<dynamic>(
        '/storage/v1/object/$bucket/$storagePath',
        data: bytes,
        options: Options(
          contentType: resolvedMime,
          headers: {
            'Content-Type': resolvedMime,
            'x-upsert': 'true',
          },
        ),
        onSendProgress: (sent, total) {
          if (total > 0 && onProgress != null) {
            onProgress((sent / total).clamp(0.0, 1.0));
          }
        },
      );

      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300) {
        final publicUrl =
            '${SupabaseConfig.supabaseUrl}/storage/v1/object/public/$bucket/$storagePath';
        return UploadedFileResult(
          fileName: fileName,
          publicUrl: publicUrl,
          storagePath: storagePath,
          bucket: bucket,
          mimeType: resolvedMime,
          sizeBytes: bytes.length,
        );
      }

      throw 'Помилка завантаження у Supabase Storage (HTTP ${response.statusCode})';
    } on DioException catch (e) {
      final serverMsg = e.response?.data?.toString() ?? e.message ?? '';
      if (e.response?.statusCode == 400 || e.response?.statusCode == 403) {
        throw 'Доступ до Supabase Storage заборонено (HTTP ${e.response?.statusCode}). Перевірте політики доступу (Storage Policies) для bucket "$bucket".';
      }
      if (e.response?.statusCode == 404) {
        throw 'Bucket "$bucket" не знайдено у Supabase Storage. Створіть публічний bucket "$bucket".';
      }
      throw 'Помилка мережі при завантаженні файлу: $serverMsg';
    }
  }

  @override
  Future<UploadedFileResult> uploadReceipt({
    required Uint8List bytes,
    required String fileName,
    required String warrantyId,
    String? contentType,
    void Function(double progress)? onProgress,
  }) {
    final safeName = _sanitizeFileName(fileName);
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final path = 'warranties/$warrantyId/${timestamp}_$safeName';
    return _uploadBytes(
      bucket: SupabaseConfig.receiptsBucket,
      storagePath: path,
      bytes: bytes,
      fileName: fileName,
      contentType: contentType,
      onProgress: onProgress,
    );
  }

  @override
  Future<UploadedFileResult> uploadAvatar({
    required Uint8List bytes,
    required String fileName,
    required String userId,
    String? contentType,
    void Function(double progress)? onProgress,
  }) {
    final safeName = _sanitizeFileName(fileName);
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final path = 'users/$userId/${timestamp}_$safeName';
    return _uploadBytes(
      bucket: SupabaseConfig.avatarsBucket,
      storagePath: path,
      bytes: bytes,
      fileName: fileName,
      contentType: contentType,
      onProgress: onProgress,
    );
  }

  @override
  Future<void> deleteFile({
    required String bucket,
    required String storagePath,
  }) async {
    if (!SupabaseConfig.isConfigured || storagePath.isEmpty) return;
    try {
      await _dio.delete<dynamic>('/storage/v1/object/$bucket/$storagePath');
    } on DioException {
      // Ігноруємо помилку, якщо файл уже видалено у хмарі
    }
  }
}
