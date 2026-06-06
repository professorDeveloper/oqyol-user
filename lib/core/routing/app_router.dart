import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/args/otp_args.dart';
import '../../features/auth/presentation/args/register_args.dart';
import '../../features/auth/presentation/bloc/auth/auth_bloc.dart';
import '../../features/auth/presentation/pages/otp_page.dart';
import '../../features/auth/presentation/pages/phone_input_page.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/auth/presentation/pages/sessions_page.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/intro/domain/usecases/has_seen_intro.dart';
import '../../features/intro/presentation/pages/intro_page.dart';
import '../../features/legal/data/legal_text.dart';
import '../../features/legal/presentation/pages/legal_document_page.dart';
import '../../features/legal/presentation/pages/legal_info_page.dart';
import '../../features/home_address/presentation/pages/home_address_page.dart';
import '../../features/map/presentation/pages/map_pick_page.dart';
import '../../features/orders/presentation/pages/active_order_page.dart';
import '../../features/orders/presentation/pages/create_flow/o1_destination_page.dart';
import '../../features/orders/presentation/pages/create_flow/o2_dropoff_map_page.dart';
import '../../features/orders/presentation/pages/create_flow/o3_pickup_page.dart';
import '../../features/orders/presentation/pages/create_flow/o4_confirm_page.dart';
import '../../features/orders/presentation/pages/create_flow/single_pin_map_page.dart';
import '../../features/disputes/presentation/pages/create_dispute_page.dart';
import '../../features/disputes/presentation/pages/disputes_page.dart';
import '../../features/profile/presentation/pages/account_deletion_page.dart';
import '../../features/profile/presentation/pages/edit_profile_page.dart';
import '../../features/routes/presentation/pages/route_results_page.dart';
import '../../features/splash/presentation/pages/splash_page.dart';
import 'route_names.dart';

GoRouter buildAppRouter(AuthBloc authBloc, HasSeenIntro hasSeenIntro) {
  return GoRouter(
    initialLocation: RouteNames.splash,
    refreshListenable: _AuthListenable(authBloc),
    redirect: (context, state) {
      final status = authBloc.state.status;
      final loc = state.matchedLocation;

      final isSplash = loc == RouteNames.splash;
      final isIntro = loc == RouteNames.intro;
      final inAuthFlow =
          loc == RouteNames.phone ||
          loc == RouteNames.otp ||
          loc == RouteNames.register;

      switch (status) {
        case AuthStatus.unknown:
          return isSplash ? null : RouteNames.splash;
        case AuthStatus.authenticated:
          if (isSplash || isIntro || inAuthFlow) return RouteNames.home;
          return null;
        case AuthStatus.unauthenticated:
          final seenIntro = hasSeenIntro();
          final firstStop = seenIntro ? RouteNames.phone : RouteNames.intro;
          if (isSplash) return firstStop;
          if (loc == RouteNames.home || loc == RouteNames.sessions) {
            return firstStop;
          }
          if (!seenIntro && inAuthFlow) return RouteNames.intro;
          if (seenIntro && isIntro) return RouteNames.phone;
          return null;
      }
    },
    routes: [
      GoRoute(path: RouteNames.splash, builder: (_, _) => const SplashPage()),
      GoRoute(path: RouteNames.intro, builder: (_, _) => const IntroPage()),
      GoRoute(
        path: RouteNames.phone,
        builder: (_, _) => const PhoneInputPage(),
      ),
      GoRoute(
        path: RouteNames.otp,
        builder: (_, state) => OtpPage(args: state.extra as OtpArgs),
      ),
      GoRoute(
        path: RouteNames.register,
        builder: (_, state) => RegisterPage(args: state.extra as RegisterArgs),
      ),
      GoRoute(path: RouteNames.home, builder: (_, _) => const HomePage()),
      GoRoute(
        path: RouteNames.sessions,
        builder: (_, _) => const SessionsPage(),
      ),
      GoRoute(
        path: RouteNames.accountDeletion,
        builder: (_, _) => const AccountDeletionPage(),
      ),
      GoRoute(
        path: RouteNames.legal,
        builder: (_, _) => const LegalInfoPage(),
      ),
      GoRoute(
        path: RouteNames.legalPrivacy,
        builder: (context, _) => LegalDocumentPage(
          title: 'legal_privacy'.tr(),
          sections: LegalText.privacy,
        ),
      ),
      GoRoute(
        path: RouteNames.legalTerms,
        builder: (context, _) => LegalDocumentPage(
          title: 'legal_terms'.tr(),
          sections: LegalText.terms,
        ),
      ),
      GoRoute(
        path: RouteNames.mapPick,
        builder: (_, state) => MapPickPage(args: state.extra as MapPickArgs?),
      ),
      GoRoute(
        path: RouteNames.routeResults,
        builder: (_, _) => const RouteResultsPage(),
      ),
      GoRoute(
        path: '/orders/:id',
        builder: (_, state) => ActiveOrderPage(
          orderId: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: RouteNames.homeAddress,
        builder: (_, state) {
          final onboard = state.uri.queryParameters['onboard'] == '1';
          return HomeAddressPage(allowSkip: !onboard);
        },
      ),

      // [+] FAB order-creation flow
      GoRoute(
        path: RouteNames.createOrder,
        builder: (_, _) => const O1DestinationPage(),
      ),
      GoRoute(
        path: RouteNames.createOrderDropoffMap,
        builder: (_, _) => const O2DropoffMapPage(),
      ),
      GoRoute(
        path: RouteNames.createOrderPickup,
        builder: (_, _) => const O3PickupPage(),
      ),
      GoRoute(
        path: RouteNames.createOrderPickupMap,
        builder: (_, _) => const SinglePinMapPage(mode: SinglePinMode.pickup),
      ),
      GoRoute(
        path: RouteNames.createOrderConfirm,
        builder: (_, _) => const O4ConfirmPage(),
      ),
      GoRoute(
        path: RouteNames.editProfile,
        builder: (_, _) => const EditProfilePage(),
      ),
      GoRoute(
        path: RouteNames.disputes,
        builder: (_, _) => const DisputesPage(),
      ),
      GoRoute(
        path: RouteNames.createDispute,
        builder: (_, state) =>
            CreateDisputePage(orderId: state.extra as String?),
      ),
    ],
  );
}

class _AuthListenable extends ChangeNotifier {
  _AuthListenable(this._bloc) {
    _sub = _bloc.stream.listen((_) => notifyListeners());
  }

  final AuthBloc _bloc;
  late final StreamSubscription _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
