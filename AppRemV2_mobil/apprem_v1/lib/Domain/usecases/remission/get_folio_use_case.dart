
import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/respositories_interfaces/remission_repository.dart';

class GetFolioUseCase {
  final RemissionRepository _repository;
  GetFolioUseCase(this._repository);

  Future<Result<String>> call() async {
    final result = await _repository.getNextFolio();
    return switch (result) {
      Success(value: final nextNumber) =>
        Success(nextNumber.toString().padLeft(4, '0')),
      Failure(errorMessage: final msg) => Failure(msg),
    };
  }
}