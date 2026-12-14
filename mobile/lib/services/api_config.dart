
class ApiConfig {
  ApiConfig._();

  // Backend Laravel untuk Android Emulator.
  static const String baseUrl = 'http://10.0.2.2:8000';

  // ==========================================
  // AUTENTIKASI PELANGGAN
  // ==========================================

  static const String register = '$baseUrl/api/register';
  static const String login = '$baseUrl/api/login';
  static const String me = '$baseUrl/api/me';
  static const String logout = '$baseUrl/api/logout';
  static const String changePassword = '$baseUrl/api/me/password';

  // ==========================================
  // BOOKING
  // ==========================================

  static const String bookings = '$baseUrl/api/bookings';
  static const String myBookings = bookings;
}