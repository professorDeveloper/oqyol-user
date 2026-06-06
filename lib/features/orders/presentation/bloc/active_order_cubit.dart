import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/order.dart';
import '../../domain/repositories/orders_repository.dart';

enum ActiveOrderStatus { loading, loaded, failure, gone }

class ActiveOrderState extends Equatable {
  const ActiveOrderState({
    this.status = ActiveOrderStatus.loading,
    this.order,
    this.offers = const [],
    this.cancelling = false,
    this.acceptingOfferId,
    this.errorMessage,
  });

  final ActiveOrderStatus status;
  final TripOrder? order;
  final List<DriverOffer> offers;
  final bool cancelling;
  final String? acceptingOfferId;
  final String? errorMessage;

  ActiveOrderState copyWith({
    ActiveOrderStatus? status,
    TripOrder? order,
    List<DriverOffer>? offers,
    bool? cancelling,
    String? acceptingOfferId,
    bool clearAcceptingOffer = false,
    String? errorMessage,
  }) =>
      ActiveOrderState(
        status: status ?? this.status,
        order: order ?? this.order,
        offers: offers ?? this.offers,
        cancelling: cancelling ?? this.cancelling,
        acceptingOfferId: clearAcceptingOffer
            ? null
            : (acceptingOfferId ?? this.acceptingOfferId),
        errorMessage: errorMessage,
      );

  @override
  List<Object?> get props => [
        status,
        order,
        offers,
        cancelling,
        acceptingOfferId,
        errorMessage,
      ];
}

class ActiveOrderCubit extends Cubit<ActiveOrderState> {
  ActiveOrderCubit({required this.repo, required this.orderId})
      : super(const ActiveOrderState());

  final OrdersRepository repo;
  final String orderId;

  Timer? _pollTimer;
  bool _disposed = false;

  Future<void> start() async {
    await _refreshOrder();
    await _refreshOffers();
    _maybeStartPolling();
  }

  /// Faqat OPEN holatda 10 soniyalik polling. Order ACCEPTED/ARRIVED/FOUND
  /// yoki terminal holatga o'tsa, timer to'xtaydi — qolgan yangilanishlar
  /// pull-to-refresh orqali keladi.
  void _maybeStartPolling() {
    if (_disposed) return;
    final current = state.order;
    final shouldPoll = current == null || current.status == OrderStatus.open;
    if (shouldPoll) {
      _pollTimer ??= Timer.periodic(
        const Duration(seconds: 10),
        (_) async {
          await _refreshOrder();
          await _refreshOffers();
        },
      );
    } else {
      _pollTimer?.cancel();
      _pollTimer = null;
    }
  }

  /// Pull-to-refresh uchun ochiq metod.
  Future<void> refresh() async {
    await _refreshOrder();
    await _refreshOffers();
  }

  Future<void> _refreshOrder() async {
    if (_disposed) return;
    final res = await repo.getById(orderId);
    if (_disposed) return;
    res.when(
      success: (order) {
        emit(state.copyWith(
          status: ActiveOrderStatus.loaded,
          order: order,
        ));
        // Status o'zgarishi polling'ni davom ettirish/to'xtatishni belgilaydi.
        _maybeStartPolling();
      },
      failure: (e) {
        if (state.order == null) {
          emit(state.copyWith(
            status: ActiveOrderStatus.failure,
            errorMessage: e.toString(),
          ));
        }
      },
    );
  }

  Future<void> _refreshOffers() async {
    if (_disposed) return;
    final current = state.order;
    if (current != null && current.status != OrderStatus.open) {
      if (state.offers.isNotEmpty) {
        emit(state.copyWith(offers: const []));
      }
      return;
    }
    final res = await repo.offers(orderId);
    if (_disposed) return;
    res.when(
      success: (list) => emit(state.copyWith(offers: list)),
      failure: (_) {/* swallow polling errors */},
    );
  }

  Future<bool> acceptOffer(String offerId) async {
    emit(state.copyWith(acceptingOfferId: offerId, errorMessage: null));
    final res = await repo.acceptOffer(offerId);
    if (_disposed) return false;
    return res.when(
      success: (_) async {
        await _refreshOrder();
        emit(state.copyWith(
          offers: const [],
          clearAcceptingOffer: true,
        ));
        return true;
      },
      failure: (e) {
        emit(state.copyWith(
          clearAcceptingOffer: true,
          errorMessage: e.toString(),
        ));
        return false;
      },
    );
  }

  Future<void> rejectOffer(String offerId) async {
    final res = await repo.rejectOffer(offerId);
    res.when(
      success: (_) {
        emit(state.copyWith(
          offers: state.offers.where((o) => o.id != offerId).toList(),
        ));
      },
      failure: (e) {
        emit(state.copyWith(errorMessage: e.toString()));
      },
    );
  }

  Future<bool> cancel(String reason) async {
    emit(state.copyWith(cancelling: true, errorMessage: null));
    final res = await repo.cancel(orderId, reason);
    if (_disposed) return false;
    return res.when(
      success: (_) async {
        await _refreshOrder();
        emit(state.copyWith(cancelling: false));
        return true;
      },
      failure: (e) {
        emit(state.copyWith(
          cancelling: false,
          errorMessage: e.toString(),
        ));
        return false;
      },
    );
  }

  Future<bool> rate({required int score, String? comment}) async {
    final res = await repo.rate(orderId, score: score, comment: comment);
    if (_disposed) return false;
    return res.when(
      success: (_) async {
        await _refreshOrder();
        return true;
      },
      failure: (e) {
        emit(state.copyWith(errorMessage: e.toString()));
        return false;
      },
    );
  }

  @override
  Future<void> close() {
    _disposed = true;
    _pollTimer?.cancel();
    return super.close();
  }
}
