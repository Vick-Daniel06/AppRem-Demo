import 'dart:typed_data';

import 'package:apprem_v1/Domain/services_interfaces/camera_services.dart';
import 'package:apprem_v1/Domain/services_interfaces/signature_services.dart';
import 'package:equatable/equatable.dart';

abstract class DeviceActionEvent extends Equatable{
  const DeviceActionEvent();

  @override
  List<Object?>get props =>[];
}
//open de camera or galery anda comprees and save the foto
final class CaptureEvidencePhotoEvent extends DeviceActionEvent {
  final ImageCaptureSource source;

  const CaptureEvidencePhotoEvent(this.source);

  @override
  List<Object?> get props => [source];
}
final class RemoveEvidencePhotoEvent extends DeviceActionEvent {
  const RemoveEvidencePhotoEvent();
}
//validate, snipping and save the signature PNG
final class SaveRemissionSignatureEvent extends DeviceActionEvent {
  final Uint8List pngBytes;
  final SignatureOwner owner;

  const SaveRemissionSignatureEvent({
    required this.pngBytes,
    required this.owner,
  });

  @override
  List<Object?> get props => [pngBytes, owner];
}
final class RemoveRemissionSignatureEvent extends DeviceActionEvent {
  final SignatureOwner owner;

  const RemoveRemissionSignatureEvent(this.owner);

  @override
  List<Object?> get props => [owner];
}
final class DiscardDraftMediaEvent extends DeviceActionEvent {
  const DiscardDraftMediaEvent();
}
final class ResetDeviceActionStateEvent extends DeviceActionEvent {
  const ResetDeviceActionStateEvent();
}