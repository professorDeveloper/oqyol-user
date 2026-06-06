import '../../domain/entities/dispute.dart';

Dispute disputeFromJson(Map<String, dynamic> j) {
  final order = j['order'] as Map?;
  return Dispute(
    id: (j['id'] ?? '').toString(),
    orderId: (j['orderId'] ?? order?['id'] ?? '').toString(),
    reason: (j['reason'] ?? '').toString(),
    description: (j['description'] ?? '').toString(),
    status: DisputeStatus.parse(j['status']?.toString()),
    createdAt:
        DateTime.tryParse(j['createdAt']?.toString() ?? '') ?? DateTime.now(),
    resolution: j['resolution']?.toString(),
    resolvedAt: DateTime.tryParse(j['resolvedAt']?.toString() ?? ''),
    orderStatus: order?['status']?.toString(),
  );
}
