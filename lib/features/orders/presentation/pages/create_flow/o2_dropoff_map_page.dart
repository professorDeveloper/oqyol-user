import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/di/injection.dart';
import '../../../../../core/routing/route_names.dart';
import '../../../../geo/presentation/bloc/geo_cubit.dart';
import '../../bloc/order_draft_cubit.dart';
import '_region_match.dart';
import 'single_pin_map_page.dart';

class O2DropoffMapPage extends StatelessWidget {
  const O2DropoffMapPage({super.key});

  @override
  Widget build(BuildContext context) {
    final draft = sl<OrderDraftCubit>().state;
    sl<GeoCubit>().loadRegions();
    return SinglePinMapPage(
      mode: SinglePinMode.dropoff,
      initialPoint: draft.dropoff,
      initialAddress: draft.dropoffAddress,
      onConfirm: (point, address) async {
        final d = sl<OrderDraftCubit>();
        d.setDropoff(point, address);
        final match =
            matchRegionFromAddress(address, sl<GeoCubit>().state.regions);
        if (match != null) {
          d.setToRegion(id: match.id, name: match.name);
        }
        if (!context.mounted) return;
        context.pushReplacement(RouteNames.createOrderPickup);
      },
    );
  }
}
