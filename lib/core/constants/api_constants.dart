/// API base URL and endpoint constants
class ApiConstants {
  static const String baseUrl = 'http://localhost:8000';
  static const String apiV1 = '$baseUrl/api/v1';

  // Auth
  static const String login = '$apiV1/auth/login';
  static const String register = '$apiV1/auth/register';

  // Farms
  static const String farms = '$apiV1/farms';

  // Crops
  static const String crops = '$apiV1/crops';

  // Listings
  static const String listings = '$apiV1/listings';

  // Negotiations
  static const String negotiations = '$apiV1/negotiations';

  // Market
  static const String market = '$apiV1/market';

  // Health
  static const String health = '$baseUrl/health';
}
