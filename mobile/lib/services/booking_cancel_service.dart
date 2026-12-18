
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'session_storage.dart';

// ============================================
// HASIL PEMBATALAN BOOKING DARI LARAVEL API
// ============================================

class CancelBookingResult {
  final bool success;
  final int statusCode;
  final String message;
  final int? bookingId;
  final String? bookingStatus;

  const CancelBookingResult({
    required this.success,
    required this.statusCode,
    required this.message,
    this.bookingId,
    this.bookingStatus,
  });
}

// ============================================
// SERVICE PEMBATALAN BOOKING - LARAVEL
// PATCH /api/bookings/{id}/cancel
// ============================================

class BookingCancelService {
  BookingCancelService._();

  static const Duration _timeout = Duration(seconds: 20);

  // ==========================================
  // MEMBATALKAN BOOKING
  // ==========================================

  static Future<CancelBookingResult> cancelBooking(
      int bookingId,
      ) async {
    // ========================================
    // 1. VALIDASI ID BOOKING
    // ========================================

    if (bookingId <= 0) {
      return const CancelBookingResult(
        success: false,
        statusCode: 400,
        message: 'Nomor booking tidak valid.',
      );
    }

    // ========================================
    // 2. AMBIL TOKEN LOGIN
    // ========================================

    String? storedToken;

    try {
      storedToken = await SessionStorage.getToken();
    } catch (_) {
      return const CancelBookingResult(
        success: false,
        statusCode: 0,
        message: 'Gagal membaca sesi login di perangkat.',
      );
    }

    // ========================================
    // 3. PERIKSA TOKEN YANG TERSIMPAN
    // ========================================

    final token = storedToken?.trim() ?? '';

    if (token.isEmpty) {
      return const CancelBookingResult(
        success: false,
        statusCode: 401,
        message:
        'Sesi login tidak ditemukan. '
            'Silakan login kembali.',
      );
    }

    // Tidak menggunakan RegExp untuk validasi token.
    // Laravel JWT memvalidasi Bearer Token melalui middleware auth:api.
    //
    // Jangan mencetak token pada log aplikasi.

    // ========================================
    // 4. KIRIM PERMINTAAN PEMBATALAN
    // ========================================

    try {
      final response = await http
          .patch(
        Uri.parse(
          '${ApiConfig.bookings}/$bookingId/cancel',
        ),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      )
          .timeout(_timeout);

      // ======================================
      // 5. TOKEN DITOLAK LARAVEL
      // ======================================

      if (response.statusCode == 401) {
        return const CancelBookingResult(
          success: false,
          statusCode: 401,
          message:
          'Sesi login tidak berlaku di Laravel. '
              'Silakan logout lalu login kembali.',
        );
      }

      // ======================================
      // 6. BACA RESPONS JSON
      // ======================================

      final decoded = jsonDecode(response.body);

      if (decoded is! Map<String, dynamic>) {
        return CancelBookingResult(
          success: false,
          statusCode: response.statusCode,
          message:
          'Respons pembatalan dari server tidak valid. '
              'Perbarui riwayat untuk memastikan statusnya.',
        );
      }

      // ======================================
      // 7. PERIKSA HASIL PEMBATALAN
      // ======================================

      final success = response.statusCode == 200 &&
          decoded['success'] == true;

      final message = decoded['message']?.toString() ??
          (success
              ? 'Booking berhasil dibatalkan.'
              : 'Pembatalan gagal.');

      // Mendukung ID numerik atau String dari Laravel.
      final rawBookingId = decoded['booking_id'];

      int? resultBookingId;

      if (rawBookingId is num) {
        resultBookingId = rawBookingId.toInt();
      } else if (rawBookingId is String) {
        resultBookingId = int.tryParse(rawBookingId);
      }

      return CancelBookingResult(
        success: success,
        statusCode: response.statusCode,
        message: message,
        bookingId: resultBookingId,
        bookingStatus:
        decoded['booking_status']?.toString(),
      );
    }

    // ========================================
    // 8. TIMEOUT
    // ========================================

    on TimeoutException {
      return const CancelBookingResult(
        success: false,
        statusCode: 0,
        message:
        'Respons server terlalu lama. '
            'Pembatalan mungkin sudah diproses. '
            'Perbarui riwayat sebelum mencoba lagi.',
      );
    }

    // ========================================
    // 9. KONEKSI TERPUTUS
    // ========================================

    on SocketException {
      return const CancelBookingResult(
        success: false,
        statusCode: 0,
        message:
        'Koneksi terputus. '
            'Status pembatalan belum dapat dipastikan. '
            'Perbarui riwayat.',
      );
    }

    // ========================================
    // 10. FORMAT RESPONS TIDAK VALID
    // ========================================

    on FormatException {
      return const CancelBookingResult(
        success: false,
        statusCode: 0,
        message:
        'Format respons pembatalan tidak sesuai. '
            'Perbarui riwayat untuk memastikan statusnya.',
      );
    }

    // ========================================
    // 11. ERROR TIDAK TERDUGA
    // ========================================

    catch (_) {
      return const CancelBookingResult(
        success: false,
        statusCode: 0,
        message:
        'Hasil pembatalan belum dapat dipastikan. '
            'Perbarui riwayat sebelum mencoba lagi.',
      );
    }
  }
}