import 'package:flutter/foundation.dart';

class ApiConfig {
  ApiConfig._();

  // Dapat diganti menggunakan:
  // --dart-define=API_BASE_URL=https://domain-kamu.com
  static const String _configuredBaseUrl =
  String.fromEnvironment('API_BASE_URL');

  // Website menggunakan localhost komputer.
  // Android Emulator menggunakan 10.0.2.2.
  static String get baseUrl {
    if (_configuredBaseUrl.isNotEmpty) {
      return _configuredBaseUrl.replaceAll(
        RegExp(r'/$'),
        '',
      );
    }

    if (kIsWeb) {
      return 'http://127.0.0.1:8000';
    }

    return 'http://10.0.2.2:8000';
  }

  // ==========================================
  // AUTENTIKASI PELANGGAN - JWT
  // ==========================================

  // Registrasi masih menggunakan endpoint
  // Laravel yang sudah tersedia.
  static String get register => '$baseUrl/api/register';

  // Login JWT
  static String get login => '$baseUrl/api/jwt/login';

  // Profil pelanggan JWT
  static String get me => '$baseUrl/api/jwt/me';

  // Logout JWT
  static String get logout => '$baseUrl/api/jwt/logout';

  // Ganti password JWT
  static String get changePassword =>
      '$baseUrl/api/jwt/me/password';

  // ==========================================
  // BOOKING - JWT
  // ==========================================

  static String get bookings =>
      '$baseUrl/api/jwt/bookings';

  static String get myBookings => bookings;

  // ==========================================
  // REVIEW DAN FEEDBACK - JWT
  // ==========================================

  static String get reviews =>
      '$baseUrl/api/jwt/reviews';

  static String get feedback =>
      '$baseUrl/api/jwt/feedback';

  // ==========================================
  // ENDPOINT PUBLIK
  // ==========================================

  static String get packages =>
      '$baseUrl/api/packages';

  static String get paymentSettings =>
      '$baseUrl/api/payment-settings';
}