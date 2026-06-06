import '../../../../core/result/result.dart';
import '../entities/dispute.dart';

abstract class DisputesRepository {
  Future<Result<List<Dispute>>> myDisputes({int page = 1, int limit = 30});
  Future<Result<Dispute>> open({
    required String orderId,
    required String reason,
    required String description,
  });
}
