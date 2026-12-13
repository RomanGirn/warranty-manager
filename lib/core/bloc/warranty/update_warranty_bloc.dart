import 'dart:typed_data';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../models/warranty_item.dart';
import '../../repositories/storage_repository.dart';
import '../../repositories/warranty_repository.dart';
import '../../utils/app_formatters.dart';

// --- Події редагування запису (UpdateWarranty Events) ---
abstract class UpdateWarrantyEvent {
  const UpdateWarrantyEvent();
}

class UpdateWarrantySubmitted extends UpdateWarrantyEvent {
  final WarrantyItem item;
  final Uint8List? newReceiptBytes;
  final String? newReceiptFileName;

  const UpdateWarrantySubmitted({
    required this.item,
    this.newReceiptBytes,
    this.newReceiptFileName,
  });
}

class UpdateWarrantyReset extends UpdateWarrantyEvent {
  const UpdateWarrantyReset();
}

// --- Стани редагування запису (UpdateWarranty States) ---
abstract class UpdateWarrantyState {
  const UpdateWarrantyState();
}

class UpdateWarrantyInitial extends UpdateWarrantyState {
  const UpdateWarrantyInitial();
}

class WarrantyUpdatingState extends UpdateWarrantyState {
  final String statusText;
  const WarrantyUpdatingState({this.statusText = 'Оновлення у Cloud Firestore...'});
}

class WarrantyUpdateSuccessState extends UpdateWarrantyState {
  final WarrantyItem updatedItem;
  const WarrantyUpdateSuccessState(this.updatedItem);
}

class WarrantyUpdateErrorState extends UpdateWarrantyState {
  final String message;
  const WarrantyUpdateErrorState(this.message);
}

/// Окремий BLoC для редагування існуючого запису про товар у Cloud Firestore
/// (Лаб 6, Завдання 7).
class UpdateWarrantyBloc extends Bloc<UpdateWarrantyEvent, UpdateWarrantyState> {
  final WarrantyRepository _warrantyRepository;
  final StorageRepository _storageRepository;

  UpdateWarrantyBloc({
    required WarrantyRepository warrantyRepository,
    required StorageRepository storageRepository,
  })  : _warrantyRepository = warrantyRepository,
        _storageRepository = storageRepository,
        super(const UpdateWarrantyInitial()) {
    on<UpdateWarrantySubmitted>(_onUpdateSubmitted);
    on<UpdateWarrantyReset>((_, emit) => emit(const UpdateWarrantyInitial()));
  }

  Future<void> _onUpdateSubmitted(
    UpdateWarrantySubmitted event,
    Emitter<UpdateWarrantyState> emit,
  ) async {
    emit(const WarrantyUpdatingState());
    try {
      var updated = await _warrantyRepository.updateWarranty(event.item);

      if (event.newReceiptBytes != null &&
          event.newReceiptFileName != null &&
          event.newReceiptFileName!.isNotEmpty) {
        emit(const WarrantyUpdatingState(
          statusText: 'Завантаження нового чека у Supabase Storage...',
        ));

        final uploaded = await _storageRepository.uploadReceipt(
          bytes: event.newReceiptBytes!,
          fileName: event.newReceiptFileName!,
          warrantyId: updated.id,
        );

        final doc = AppFormatters.buildDocumentFromUpload(uploaded: uploaded);

        final savedDoc =
            await _warrantyRepository.addDocument(updated.id, doc);
        updated = updated.copyWith(
          documents: [...updated.documents, savedDoc],
          documentTitle: savedDoc.title,
          documentNote: savedDoc.verificationNote,
        );
      }

      emit(WarrantyUpdateSuccessState(updated));
    } catch (e) {
      emit(WarrantyUpdateErrorState(e.toString()));
    }
  }
}
