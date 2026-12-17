import 'package:equatable/equatable.dart';

enum DeviceActionStatus {
  initial,
  processingPhoto,
  processingSignature,
  ready,
  error,
}

class DeviceActionState extends Equatable {
  final DeviceActionStatus status;
  final String? evidencePhotoPath;
  final String? clientSignaturePath;

  /// Firma opcional trazada en el formulario si el vendedor no tiene firma fija en SessionBloc
  final String? sellerSignaturePath;

  final String? errorMessage;
  final String? successMessage;

  const DeviceActionState({
    this.status = DeviceActionStatus.initial,
    this.evidencePhotoPath,
    this.clientSignaturePath,
    this.sellerSignaturePath,
    this.errorMessage,
    this.successMessage,
  });
  bool get isProcessingPhoto => status == DeviceActionStatus.processingPhoto;

  bool get isProcessingSignature =>
      status == DeviceActionStatus.processingSignature;

  bool get isBusy => isProcessingPhoto || isProcessingSignature;

  bool get hasEvidencePhoto =>
      evidencePhotoPath != null && evidencePhotoPath!.isNotEmpty;

  bool get hasClientSignature =>
      clientSignaturePath != null && clientSignaturePath!.isNotEmpty;

  bool get hasSellerSignature =>
      sellerSignaturePath != null && sellerSignaturePath!.isNotEmpty;
      DeviceActionState copyWith({
    DeviceActionStatus? status,
    String? evidencePhotoPath,
    String? clientSignaturePath,
    String? sellerSignaturePath,
    bool clearEvidencePhoto = false,
    bool clearClientSignature = false,
    bool clearSellerSignature = false,
    String? errorMessage,
    String? successMessage,
  }) {
    return DeviceActionState(
      status: status ?? this.status,
      evidencePhotoPath: clearEvidencePhoto
          ? null
          : (evidencePhotoPath ?? this.evidencePhotoPath),
      clientSignaturePath: clearClientSignature
          ? null
          : (clientSignaturePath ?? this.clientSignaturePath),
      sellerSignaturePath: clearSellerSignature
          ? null
          : (sellerSignaturePath ?? this.sellerSignaturePath),
      errorMessage: errorMessage,
      successMessage: successMessage,
    );
  }

  @override
  List<Object?> get props => [
        status,
        evidencePhotoPath,
        clientSignaturePath,
        sellerSignaturePath,
        errorMessage,
        successMessage,
      ];
}
