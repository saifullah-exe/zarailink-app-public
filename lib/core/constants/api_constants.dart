/// API base URL and endpoint constants
class ApiConstants {
  static const String baseUrl = 'http://localhost:8000';
  static const String apiV1 = '$baseUrl/api/v1';

  // Auth
  static const String login = '$apiV1/auth/login';
  static const String register = '$apiV1/auth/register';
  static const String verifyOtp = '$apiV1/auth/verify-otp';
  static const String refresh = '$apiV1/auth/refresh';

  // User Profile
  static const String usersMe = '$apiV1/users/me';
  static const String farmPlots = '$apiV1/users/me/farm-plots';

  // Disease Detection
  static const String diseaseDetect = '$apiV1/disease/detect';
  static const String diseaseHistory = '$apiV1/disease/history';

  // Farms (stub)
  static const String farms = '$apiV1/farms';

  // Crops (stub)
  static const String crops = '$apiV1/crops';

  // Listings
  static const String listings = '$apiV1/listings';
  static const String myListings = '$apiV1/listings/my';

  // Negotiations (stub)
  static const String negotiations = '$apiV1/negotiations';

  // Market (Buyer)
  static const String market = '$apiV1/market';
  static const String marketListings = '$apiV1/market/listings';
  static const String myOrders = '$apiV1/market/my-orders';

  // Health
  static const String health = '$baseUrl/health';
  static const String healthConnections = '$baseUrl/health/connections';
}
