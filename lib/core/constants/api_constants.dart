class ApiConstants {
  ApiConstants._();

  // Production API over HTTPS (Cloudflare → nginx → Node backend).
  static const String baseUrl = 'https://oqyol.sozla.app/';

  static const String appType = 'PASSENGER';
  static const int otpLength = 5;

  static const String sendOtp = '/api/auth/send-otp';
  static const String verifyOtp = '/api/auth/verify-otp';
  static const String completeRegister = '/api/auth/complete-register';
  static const String refresh = '/api/auth/refresh';
  static const String logout = '/api/auth/logout';
  static const String sessions = '/api/auth/sessions';

  static const String me = '/api/me';
  static const String meDeletionRequest = '/api/me/deletion/request';

  static const String regions = '/api/regions';

  static String districtsFor(String regionId) =>
      '/api/regions/$regionId/districts';
  static const String routes = '/api/routes';
  static const String orders = '/api/orders';
  static const String myOrders = '/api/orders/mine';

  static String orderById(String id) => '/api/orders/$id';

  static String orderOffers(String id) => '/api/orders/$id/offers';

  static String orderCancel(String id) => '/api/orders/$id/cancel';

  static String orderRatings(String id) => '/api/orders/$id/ratings';
  static String offerAccept(String id) => '/api/offers/$id/accept';

  static String offerReject(String id) => '/api/offers/$id/reject';

  static const String mapboxToken ="";
  static const String mapboxStyle = 'mapbox/streets-v12';

  static String mapboxTileUrl() =>
      'https://api.mapbox.com/styles/v1/$mapboxStyle/tiles/256/{z}/{x}/{y}@2x?access_token=$mapboxToken';
}
