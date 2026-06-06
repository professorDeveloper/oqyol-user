import '../../../../core/result/result.dart';
import '../../data/datasources/orders_remote_data_source.dart';
import '../repositories/orders_repository.dart';

class CreateOrder {
  CreateOrder(this._repo);
  final OrdersRepository _repo;

  Future<Result<CreatedOrder>> call(CreateOrderRequest req) =>
      _repo.create(req);
}
