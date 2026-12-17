
import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/services_interfaces/camera_services.dart';
import 'package:apprem_v1/Domain/services_interfaces/signature_services.dart';
import 'package:apprem_v1/Domain/usecases/media/capture_image_usecase.dart';
import 'package:apprem_v1/Domain/usecases/media/delete_local_image_usecase.dart';
import 'package:apprem_v1/Domain/usecases/media/delete_local_signature_usecase.dart';
import 'package:apprem_v1/Domain/usecases/media/save_signature_usecase.dart';
import 'package:apprem_v1/Presentation/blocs/deviceAction/device_action_event.dart';
import 'package:apprem_v1/Presentation/blocs/deviceAction/device_action_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class DeviceActionBloc extends Bloc<DeviceActionEvent, DeviceActionState> {
 final CaptureImageUsecase _captureImage;
  final DeleteLocalImageUsecase _deleteLocalImage;
  final SaveSignatureUsecase _saveSignature;
  final DeleteLocalSignatureUsecase _deleteLocalSignature;

  DeviceActionBloc({
    required CaptureImageUsecase captureImage,
    required DeleteLocalImageUsecase deleteLocalImage,
    required SaveSignatureUsecase saveSignature,
    required DeleteLocalSignatureUsecase deleteLocalSignature,
  })  : _captureImage = captureImage,
        _deleteLocalImage = deleteLocalImage,
        _saveSignature = saveSignature,
        _deleteLocalSignature = deleteLocalSignature,
        super(const DeviceActionState()) {
    on<CaptureEvidencePhotoEvent>(_onCaptureEvidencePhoto);
    on<RemoveEvidencePhotoEvent>(_onRemoveEvidencePhoto);
    on<SaveRemissionSignatureEvent>(_onSaveRemissionSignature);
    on<RemoveRemissionSignatureEvent>(_onRemoveRemissionSignature);
    on<DiscardDraftMediaEvent>(_onDiscardDraftMedia);
    on<ResetDeviceActionStateEvent>(_onResetDeviceActionState);
  }
  Future<void> _onCaptureEvidencePhoto(
    CaptureEvidencePhotoEvent event,
    Emitter<DeviceActionState> emit,
  ) async {
    if (state.isBusy) return;

    emit(state.copyWith(status: DeviceActionStatus.processingPhoto));

    final result = await _captureImage(
      source: event.source,
      category: ImageCategory.evidence,
    );

    if (result is Failure<String?>) {
      emit(state.copyWith(
        status: DeviceActionStatus.error,
        errorMessage: result.errorMessage,
      ));
      return;
    }

    final newPhotoPath = (result as Success<String?>).value;

    // if the user canceled the camera or galery
    if (newPhotoPath == null) {
      emit(state.copyWith(status: DeviceActionStatus.ready));
      return;
    }

    // clean the previo foto
    final previousPhoto = state.evidencePhotoPath;
    if (previousPhoto != null && previousPhoto != newPhotoPath) {
      await _deleteLocalImage(previousPhoto);
    }

    emit(state.copyWith(
      status: DeviceActionStatus.ready,
      evidencePhotoPath: newPhotoPath,
      successMessage: 'Foto de evidencia adjuntada.',
    ));
  }

  Future<void> _onRemoveEvidencePhoto(
    RemoveEvidencePhotoEvent event,
    Emitter<DeviceActionState> emit,
  ) async {
    if (state.isBusy || !state.hasEvidencePhoto) return;

    emit(state.copyWith(status: DeviceActionStatus.processingPhoto));

    final result = await _deleteLocalImage(state.evidencePhotoPath!);

    switch (result) {
      case Success():
        emit(state.copyWith(
          status: DeviceActionStatus.ready,
          clearEvidencePhoto: true,
          successMessage: 'Foto de evidencia eliminada.',
        ));
      case Failure(errorMessage: final msg):
        emit(state.copyWith(
          status: DeviceActionStatus.error,
          errorMessage: msg,
        ));
    }
  }

  Future<void> _onSaveRemissionSignature(
    SaveRemissionSignatureEvent event,
    Emitter<DeviceActionState> emit,
  ) async {
    if (state.isBusy) return;

    emit(state.copyWith(status: DeviceActionStatus.processingSignature));

    final result = await _saveSignature(
      pngBytes: event.pngBytes,
      owner: event.owner,
    );

    if (result is Failure<String>) {
      emit(state.copyWith(
        status: DeviceActionStatus.error,
        errorMessage: result.errorMessage,
      ));
      return;
    }

    final newSignaturePath = (result as Success<String>).value;
    final isClient = event.owner == SignatureOwner.client;
    final previousPath =
        isClient ? state.clientSignaturePath : state.sellerSignaturePath;

    
    if (previousPath != null && previousPath != newSignaturePath) {
      await _deleteLocalSignature(previousPath);
    }

    emit(state.copyWith(
      status: DeviceActionStatus.ready,
      clientSignaturePath: isClient ? newSignaturePath : null,
      sellerSignaturePath: isClient ? null : newSignaturePath,
      successMessage: isClient
          ? 'Firma del cliente guardada.'
          : 'Firma del vendedor guardada.',
    ));
  }

  Future<void> _onRemoveRemissionSignature(
    RemoveRemissionSignatureEvent event,
    Emitter<DeviceActionState> emit,
  ) async {
    if (state.isBusy) return;

    final isClient = event.owner == SignatureOwner.client;
    final currentPath =
        isClient ? state.clientSignaturePath : state.sellerSignaturePath;

    if (currentPath == null || currentPath.isEmpty) return;

    emit(state.copyWith(status: DeviceActionStatus.processingSignature));

    final result = await _deleteLocalSignature(currentPath);

    switch (result) {
      case Success():
        emit(state.copyWith(
          status: DeviceActionStatus.ready,
          clearClientSignature: isClient,
          clearSellerSignature: !isClient,
          successMessage: isClient
              ? 'Firma del cliente eliminada.'
              : 'Firma del vendedor eliminada.',
        ));
      case Failure(errorMessage: final msg):
        emit(state.copyWith(
          status: DeviceActionStatus.error,
          errorMessage: msg,
        ));
    }
  }

  Future<void> _onDiscardDraftMedia(
    DiscardDraftMediaEvent event,
    Emitter<DeviceActionState> emit,
  ) async {
    if (state.hasEvidencePhoto) {
      await _deleteLocalImage(state.evidencePhotoPath!);
    }
    if (state.hasClientSignature) {
      await _deleteLocalSignature(state.clientSignaturePath!);
    }
    if (state.hasSellerSignature) {
      await _deleteLocalSignature(state.sellerSignaturePath!);
    }

    emit(const DeviceActionState());
  }

  void _onResetDeviceActionState(
    ResetDeviceActionStateEvent event,
    Emitter<DeviceActionState> emit,
  ) {
    emit(const DeviceActionState());
  }
}