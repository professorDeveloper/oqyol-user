import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/routing/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../notifications/presentation/bloc/notifications_cubit.dart';
import '../../../orders/presentation/bloc/order_draft_cubit.dart';
import '../../../profile/presentation/bloc/profile_cubit.dart';
import '../widgets/home_bottom_nav.dart';
import '../widgets/home_shell_scope.dart';
import 'tabs/home_tab.dart';
import 'tabs/notifications_tab.dart';
import 'tabs/orders_tab.dart';
import 'tabs/profile_tab.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<ProfileCubit>()..load(),
      child: const _HomeView(),
    );
  }
}

class _HomeView extends StatefulWidget {
  const _HomeView();

  @override
  State<_HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<_HomeView> {
  int _index = 0;
  late final NotificationsCubit _notifications;

  static const _tabs = <Widget>[
    HomeTab(),
    OrdersTab(),
    NotificationsTab(),
    ProfileTab(),
  ];

  @override
  void initState() {
    super.initState();
    _notifications = sl<NotificationsCubit>();
    _notifications.load();
    // Slower background poll for the badge while away from the Inbox tab.
    _notifications.startPolling(const Duration(seconds: 60));
  }

  @override
  void dispose() {
    _notifications.stopPolling();
    super.dispose();
  }

  void _onCreateOrderPressed() {
    // Start a fresh flow — clear any half-filled previous draft.
    sl<OrderDraftCubit>().reset();
    context.push(RouteNames.createOrder);
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _notifications,
      child: Scaffold(
        extendBody: true,
        backgroundColor: AppColors.background,
        body: HomeShellScope(
          switchToTab: (i) {
            if (i < 0 || i >= _tabs.length) return;
            setState(() => _index = i);
          },
          child: IndexedStack(index: _index, children: _tabs),
        ),
        floatingActionButton: _CenterFab(onPressed: _onCreateOrderPressed),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        bottomNavigationBar: BlocBuilder<NotificationsCubit, NotificationsState>(
          builder: (context, notifState) {
            return HomeBottomNav(
              currentIndex: _index,
              onTap: (i) => setState(() => _index = i),
              items: [
                HomeNavItem(
                  icon: HomeIcons.home,
                  activeIcon: HomeIcons.homeFill,
                  label: 'tab_home'.tr(),
                ),
                HomeNavItem(
                  icon: HomeIcons.orders,
                  activeIcon: HomeIcons.ordersFill,
                  label: 'tab_orders'.tr(),
                ),
                HomeNavItem(
                  icon: HomeIcons.notifications,
                  activeIcon: HomeIcons.notificationsFill,
                  label: 'tab_notifications'.tr(),
                  badgeCount: notifState.unreadTotal,
                ),
                HomeNavItem(
                  icon: HomeIcons.profile,
                  activeIcon: HomeIcons.profileFill,
                  label: 'tab_profile'.tr(),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CenterFab extends StatelessWidget {
  const _CenterFab({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 62,
      height: 62,
      child: FloatingActionButton(
        onPressed: onPressed,
        backgroundColor: AppColors.black,
        foregroundColor: Colors.white,
        elevation: 6,
        highlightElevation: 8,
        shape: const CircleBorder(),
        tooltip: 'fab_create_order'.tr(),
        child: Icon(HomeIcons.plus, size: 28),
      ),
    );
  }
}
