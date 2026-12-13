import 'dart:typed_data';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../models/warranty_item.dart';
import '../../repositories/storage_repository.dart';
import '../../repositories/warranty_repository.dart';
import '../../utils/app_formatters.dart';

// --- Події створення запису (CreateWarranty Events) ---
abstract class CreateWarrantyEvent {
  const CreateWarrantyEvent();
}

class CreateWarrantySubmitted extends CreateWarrantyEvent {
  final WarrantyItem item;
  final Uint8List? receiptBytes;
  final String? receiptFileName;

  const CreateWarrantySubmitted({
    required this.item,
    this.receiptBytes,
    this.receiptFileName,
  });
}

class CreateWarrantyReset extends CreateWarrantyEvent {
  const CreateWarrantyReset();
}

// --- Стани створення запису (CreateWarranty States) ---
abstract class CreateWarrantyState {
  const CreateWarrantyState();
}

class CreateWarrantyInitial extends CreateWarrantyState {
  const CreateWarrantyInitial();
}

class WarrantyCreatingState extends CreateWarrantyState {
  final String statusText;
  const WarrantyCreatingState({this.statusText = 'Збереження у Cloud Firestore...'});
}

class WarrantyCreateSuccessState extends CreateWarrantyState {
  final WarrantyItem createdItem;
  const WarrantyCreateSuccessState(this.createdItem);
}

class WarrantyCreateErrorState extends CreateWarrantyState {
  final String message;
  const WarrantyCreateErrorState(this.message);
}

/// Окремий BLoC для створення нового запису про товар у Cloud Firestore
/// із опційним завантаженням файлу чека у Supabase Storage (Лаб 6, Завдання 7).
class CreateWarrantyBloc extends Bloc<CreateWarrantyEvent, CreateWarrantyState> {
  final WarrantyRepository _warrantyRepository;
  final StorageRepository _storageRepository;

  CreateWarrantyBloc({
    required WarrantyRepository warrantyRepository,
    required StorageRepository storageRepository,
  })  : _warrantyRepository = warrantyRepository,
        _storageRepository = storageRepository,
        super(const CreateWarrantyInitial()) {
    on<CreateWarrantySubmitted>(_onCreateSubmitted);
    on<CreateWarrantyReset>((_, emit) => emit(const CreateWarrantyInitial()));
  }

  Future<void> _onCreateSubmitted(
    CreateWarrantySubmitted event,
    Emitter<CreateWarrantyState> emit,
  ) async {
    emit(const WarrantyCreatingState());
    try {
      var created = await _warrantyRepository.addWarranty(event.item);

      if (event.receiptBytes != null &&
          event.receiptFileName != null &&
          event.receiptFileName!.isNotEmpty) {
        emit(const WarrantyCreatingState(
          statusText: 'Завантаження чека у Supabase Storage...',
        ));

        final uploaded = await _storageRepository.uploadReceipt(
          bytes: event.receiptBytes!,
          fileName: event.receiptFileName!,
          warrantyId: created.id,
        );

        final doc = AppFormatters.buildDocumentFromUpload(uploaded: uploaded);

        final savedDoc =
            await _warrantyRepository.addDocument(created.id, doc);
        created = created.copyWith(
          documents: [...created.documents, savedDoc],
          documentTitle: savedDoc.title,
          documentNote: savedDoc.verificationNote,
        );
      }

      emit(WarrantyCreateSuccessState(created));
    } catch (e) {
      emit(WarrantyCreateErrorState(e.toString()));
    }
  }
}
