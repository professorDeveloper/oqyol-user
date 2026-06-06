class RouteNames {
  RouteNames._();

  static const String splash = '/';
  static const String intro = '/intro';
  static const String phone = '/phone';
  static const String otp = '/otp';
  static const String register = '/register';
  static const String home = '/home';
  static const String sessions = '/sessions';
  static const String accountDeletion = '/account-deletion';
  static const String legal = '/legal';
  static const String legalPrivacy = '/legal/privacy';
  static const String legalTerms = '/legal/terms';
  static const String mapPick = '/map-pick';
  static const String routeResults = '/route-results';
  static const String activeOrder = '/orders';
  static String orderDetail(String id) => '/orders/$id';
  static const String homeAddress = '/home-address';
  static const String homeAddressOnboard = '/home-address?onboard=1';

  // [+] FAB order-creation flow
  static const String createOrder = '/order/create';
  static const String createOrderDropoffMap = '/order/create/dropoff-map';
  static const String createOrderPickup = '/order/create/pickup';
  static const String createOrderPickupMap = '/order/create/pickup-map';
  static const String createOrderConfirm = '/order/create/confirm';

  static const String editProfile = '/profile/edit';

  static const String disputes = '/disputes';
  static const String createDispute = '/disputes/create';
}
