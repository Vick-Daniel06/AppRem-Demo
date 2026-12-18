
import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/remission.dart';


abstract class RemissionRepository {

 Future<Result<void>> saveRemission(Remission remission);
  Future<Result<List<Remission>>> getRemissionsHistory({
    int limit = 20,
    int offset = 0,
  });
  Future<Result<Remission?>> getRemissionById(String id);
  Future<Result<int>> getNextFolio();
  Future<Result<List<Remission>>> searchRemissions({
    required String query,
    int limit = 20,
    int offset = 0,
  });
}