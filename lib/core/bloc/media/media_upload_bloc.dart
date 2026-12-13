import 'dart:typed_data';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../models/warranty_item.dart';
import '../../repositories/storage_repository.dart';
import '../../repositories/warranty_repository.dart';
import '../../utils/app_formatters.dart';

// --- Події завантаження медіафайлів (Media Events) ---
abstract class MediaUploadEvent {
  const MediaUploadEvent();
}

class UploadReceiptFileEvent extends MediaUploadEvent {
  final String warrantyId;
  final Uint8List bytes;
  final String fileName;
  final String verificationNote;

  const UploadReceiptFileEvent({
    required this.warrantyId,
    required this.bytes,
    required this.fileName,
    this.verificationNote = 'Завантажено у Supabase Storage',
  });
}

class UploadAvatarFileEvent extends MediaUploadEvent {
  final String userId;
  final Uint8List bytes;
  final String fileName;

  const UploadAvatarFileEvent({
    required this.userId,
    required this.bytes,
    required this.fileName,
  });
}

class ResetMediaUploadEvent extends MediaUploadEvent {
  const ResetMediaUploadEvent();
}

// --- Стани завантаження медіафайлів (Media States) ---
abstract class MediaUploadState {
  const MediaUploadState();
}

class MediaUploadInitial extends MediaUploadState {
  const MediaUploadInitial();
}

class MediaUploadingState extends MediaUploadState {
  final double progress;
  final String fileName;

  const MediaUploadingState({
    required this.progress,
    required this.fileName,
  });
}

class ReceiptUploadSuccessState extends MediaUploadState {
  final WarrantyDocument document;
  final UploadedFileResult fileResult;

  const ReceiptUploadSuccessState({
    required this.document,
    required this.fileResult,
  });
}

class AvatarUploadSuccessState extends MediaUploadState {
  final String publicUrl;

  const AvatarUploadSuccessState(this.publicUrl);
}

class MediaUploadErrorState extends MediaUploadState {
  final String message;

  const MediaUploadErrorState(this.message);
}

/// BLoC для завантаження чеків та фото профілю у Supabase Storage
/// та збереження метаданих у Cloud Firestore (Лаб 6, Завдання 8).
class MediaUploadBloc extends Bloc<MediaUploadEvent, MediaUploadState> {
  final StorageRepository _storageRepository;
  final WarrantyRepository _warrantyRepository;

  MediaUploadBloc({
    required StorageRepository storageRepository,
    required WarrantyRepository warrantyRepository,
  })  : _storageRepository = storageRepository,
        _warrantyRepository = warrantyRepository,
        super(const MediaUploadInitial()) {
    on<UploadReceiptFileEvent>(_onUploadReceipt);
    on<UploadAvatarFileEvent>(_onUploadAvatar);
    on<ResetMediaUploadEvent>((_, emit) => emit(const MediaUploadInitial()));
  }

  Future<void> _onUploadReceipt(
    UploadReceiptFileEvent event,
    Emitter<MediaUploadState> emit,
  ) async {
    emit(MediaUploadingState(progress: 0.1, fileName: event.fileName));
    try {
      final uploaded = await _storageRepository.uploadReceipt(
        bytes: event.bytes,
        fileName: event.fileName,
        warrantyId: event.warrantyId,
        onProgress: (p) {
          if (!emit.isDone) {
            emit(MediaUploadingState(progress: p, fileName: event.fileName));
          }
        },
      );

      final doc = AppFormatters.buildDocumentFromUpload(
        uploaded: uploaded,
        verificationNote: event.verificationNote,
      );

      final savedDoc =
          await _warrantyRepository.addDocument(event.warrantyId, doc);

      emit(ReceiptUploadSuccessState(document: savedDoc, fileResult: uploaded));
    } catch (e) {
      emit(MediaUploadErrorState(e.toString()));
    }
  }

  Future<void> _onUploadAvatar(
    UploadAvatarFileEvent event,
    Emitter<MediaUploadState> emit,
  ) async {
    emit(MediaUploadingState(progress: 0.15, fileName: event.fileName));
    try {
      final uploaded = await _storageRepository.uploadAvatar(
        bytes: event.bytes,
        fileName: event.fileName,
        userId: event.userId,
        onProgress: (p) {
          if (!emit.isDone) {
            emit(MediaUploadingState(progress: p, fileName: event.fileName));
          }
        },
      );
      emit(AvatarUploadSuccessState(uploaded.publicUrl));
    } catch (e) {
      emit(MediaUploadErrorState(e.toString()));
    }
  }
}
