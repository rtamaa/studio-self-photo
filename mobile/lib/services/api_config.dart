
import 'package:flutter/foundation.dart';

class ApiConfig {
  ApiConfig._();

  // Dapat diganti saat menjalankan aplikasi dengan
  // --dart-define=API_BASE_URL=https://domain-kamu.com
  static const String _configuredBaseUrl =
  String.fromEnvironment('API_BASE_URL');

  // Website menggunakan localhost komputer.
  // Android Emulator menggunakan 10.0.2.2.
  static String get baseUrl {
    if (_configuredBaseUrl.isNotEmpty) {
      return _configuredBaseUrl.replaceAll(RegExp(r'/$'), '');
    }

    if (kIsWeb) {
      return 'http://127.0.0.1:8000';
    }

    return 'http://10.0.2.2:8000';
  }

  // ==========================================
  // AUTENTIKASI PELANGGAN
  // ==========================================

  static String get register => '$baseUrl/api/register';
  static String get login => '$baseUrl/api/login';
  static String get me => '$baseUrl/api/me';
  static String get logout => '$baseUrl/api/logout';

  static String get changePassword =>
      '$baseUrl/api/me/password';

  // ==========================================
  // BOOKING
  // ==========================================

  static String get bookings => '$baseUrl/api/bookings';

  static String get myBookings => bookings;
}