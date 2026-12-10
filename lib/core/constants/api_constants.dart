class ApiConstants {
  const ApiConstants._();

  static const String baseUrl = 'https://mola.forloop.my.id/api';
  static const String storageBaseUrl = 'https://mola.forloop.my.id/storage';
  static const String apiKey = 'moL@-2026';
  static const String apiKeyHeader = 'api-key';

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 15);

  static const String skipAuthRedirectKey = 'skipAuthRedirect';

  // Endpoint Authentication
  static const String register = '/register';
  static const String login = '/login';
  static const String logout = '/logout';

  // Endpoint Profile
  static const String profile = '/profile';
  static const String profileAvatar = '/profile/avatar';

  // Endpoint Products
  static const String products = '/products';
  static const String productsSearch = '/products/search';
  static const String productsByCategory = '/products/category';

  // Endpoint Categories
  static const String categories = '/categories';
}
