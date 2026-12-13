class ApiConfig {
  ApiConfig._();

  // Alamat backend Go dari Android Emulator.
  static const String baseUrl = 'http://10.0.2.2:8080';

  // Endpoint autentikasi pelanggan.
  static const String register = '$baseUrl/api/register';
  static const String login = '$baseUrl/api/login';
  static const String me = '$baseUrl/api/me';
  static const String logout = '$baseUrl/api/logout';
}