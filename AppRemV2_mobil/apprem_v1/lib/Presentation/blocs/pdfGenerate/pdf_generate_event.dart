import 'package:apprem_v1/Domain/entities/remission.dart';
import 'package:equatable/equatable.dart';


sealed class PdfGenerateEvent extends Equatable{
  const PdfGenerateEvent();
  @override
  List<Object?> get props => [];

}

final class GeneratePdfPreviewEvent extends PdfGenerateEvent{
  final Remission remission;
  final String? clientLocation;
  final String? sellerName;

  const GeneratePdfPreviewEvent({
    required this.remission,
    this.clientLocation,
    this.sellerName,
  });
  @override
  List<Object?>get props => [remission, clientLocation, sellerName];
}
final class SharePdfEvent extends PdfGenerateEvent{
  final Remission remission;
  final String? clientLocation;
  final String? sellerName;

  const SharePdfEvent({
    required this.remission,
    this.clientLocation,
    this.sellerName
  });
  @override
  List<Object?>get props => [remission, clientLocation, sellerName];
}
final class ResetPdfStateEvent extends PdfGenerateEvent{
  const ResetPdfStateEvent();
}