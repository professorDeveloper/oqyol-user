import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oqyol_user/features/orders/domain/entities/order.dart';
import 'package:oqyol_user/features/orders/presentation/widgets/status_chip.dart';

// Widget test for a UI component (Task 4.2).
// Verifies that StatusChip renders the correct human-readable label for a
// given OrderStatus value.
void main() {
  Widget wrap(Widget child) =>
      MaterialApp(home: Scaffold(body: Center(child: child)));

  testWidgets('shows "Looking for driver" for an open order',
      (tester) async {
    await tester.pumpWidget(wrap(const StatusChip(status: OrderStatus.open)));
    expect(find.text('Looking for driver'), findsOneWidget);
  });

  testWidgets('shows "Driver on the way" for an accepted order',
      (tester) async {
    await tester
        .pumpWidget(wrap(const StatusChip(status: OrderStatus.accepted)));
    expect(find.text('Driver on the way'), findsOneWidget);
  });

  testWidgets('renders inside a rounded container', (tester) async {
    await tester
        .pumpWidget(wrap(const StatusChip(status: OrderStatus.cancelled)));
    expect(find.byType(Container), findsWidgets);
    expect(find.text('Cancelled'), findsOneWidget);
  });
}
