import 'package:equatable/equatable.dart';

enum DisputeStatus {
  open,
  reviewing,
  resolved,
  rejected,
  unknown;

  static DisputeStatus parse(String? s) {
    switch (s?.toUpperCase()) {
      case 'OPEN':
        return DisputeStatus.open;
      case 'REVIEWING':
        return DisputeStatus.reviewing;
      case 'RESOLVED':
        return DisputeStatus.resolved;
      case 'REJECTED':
        return DisputeStatus.rejected;
      default:
        return DisputeStatus.unknown;
    }
  }

  bool get isClosed =>
      this == DisputeStatus.resolved || this == DisputeStatus.rejected;
}

class Dispute extends Equatable {
  const Dispute({
    required this.id,
    required this.orderId,
    required this.reason,
    required this.description,
    required this.status,
    required this.createdAt,
    this.resolution,
    this.resolvedAt,
    this.orderStatus,
  });

  final String id;
  final String orderId;
  final String reason;
  final String description;
  final DisputeStatus status;
  final DateTime createdAt;
  final String? resolution;
  final DateTime? resolvedAt;
  final String? orderStatus;

  @override
  List<Object?> get props => [
        id,
        orderId,
        reason,
        description,
        status,
        createdAt,
        resolution,
        resolvedAt,
        orderStatus,
      ];
}
