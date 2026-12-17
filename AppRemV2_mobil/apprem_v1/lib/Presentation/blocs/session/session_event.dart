import 'dart:typed_data';

import 'package:apprem_v1/Domain/services_interfaces/camera_services.dart';
import 'package:equatable/equatable.dart';

sealed class SessionEvent extends Equatable{
  const SessionEvent();

  @override
  List<Object?> get props => [];
}

final class InitializeSessionEvent extends SessionEvent{
  const InitializeSessionEvent();
}

final class UpdateCompanyProfileEvent extends SessionEvent{
  final String companyName;

  const UpdateCompanyProfileEvent({
    required this.companyName,
  });

  @override
  List<Object?> get props => [companyName];
}
final class PickCompanyLogoEvent extends SessionEvent {
  final ImageCaptureSource source;

  const PickCompanyLogoEvent(this.source);

  @override
  List<Object?> get props => [source];
}

final class RemoveCompanyLogoEvent extends SessionEvent{
  const RemoveCompanyLogoEvent();
}

final class UpdateSellerNameEvent extends SessionEvent{
  final String? userName;
  final bool clearUserName;
  const UpdateSellerNameEvent({
    this.userName,
    this.clearUserName = false,
  });
  @override 
  List<Object?> get props => [userName, clearUserName];
}
//Safe the signature PNG
final class SaveSellerSignatureEvent extends SessionEvent{
  final Uint8List pngBytes;
  const SaveSellerSignatureEvent(this.pngBytes);
  @override
  List<Object?> get props => [pngBytes];
}
final class RemoveSellerSignatureEvent extends SessionEvent{
  const RemoveSellerSignatureEvent();
}

//Cloud, promote
final class ReconcileCloudSessionEvent extends SessionEvent{
  final String cloudAccountId;
  final String cloudUserId;
  final String? verifiedEmail;

  const ReconcileCloudSessionEvent({
    required this.cloudAccountId,
    required this.cloudUserId,
    this.verifiedEmail
  });

  @override
  List<Object?> get props => [cloudAccountId,cloudUserId,verifiedEmail];
}
//reflect changes in subscription
final class UpdateSubscriptionStatusEvent extends SessionEvent{
  final bool isSubscribed;
  final DateTime? expirationDate;

  const UpdateSubscriptionStatusEvent({
    required this.isSubscribed,
    this.expirationDate,
  });
  @override
  List<Object?>get props => [isSubscribed, expirationDate];
}