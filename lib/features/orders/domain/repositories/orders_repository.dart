import '../../../../core/result/result.dart';
import '../../data/datasources/orders_remote_data_source.dart';
import '../entities/order.dart';

abstract class OrdersRepository {
  Future<Result<CreatedOrder>> create(CreateOrderRequest req);
  Future<Result<OrdersPage>> mine({
    List<String>? status,
    int page = 1,
    int limit = 20,
  });
  Future<Result<TripOrder>> getById(String id);
  Future<Result<List<DriverOffer>>> offers(String orderId);
  Future<Result<void>> acceptOffer(String offerId);
  Future<Result<void>> rejectOffer(String offerId);
  Future<Result<void>> cancel(String orderId, String reason);
  Future<Result<void>> rate(
    String orderId, {
    required int score,
    String? comment,
  });
}
