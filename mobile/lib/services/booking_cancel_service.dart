import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'session_storage.dart';

// Hasil pembatalan asli dari PATCH /api/bookings/{id}/cancel.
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

class BookingCancelService {
  BookingCancelService._();

  static Future<CancelBookingResult> cancelBooking(int bookingId) async {
    if (bookingId <= 0) {
      return const CancelBookingResult(
        success: false,
        statusCode: 400,
        message: 'Nomor booking tidak valid.',
      );
    }

    String? token;
    try {
      token = await SessionStorage.getToken();
    } catch (_) {
      return const CancelBookingResult(
        success: false,
        statusCode: 0,
        message: 'Gagal membaca sesi login.',
      );
    }

    if (token == null || !RegExp(r'^[a-fA-F0-9]{64}$').hasMatch(token)) {
      return const CancelBookingResult(
        success: false,
        statusCode: 401,
        message: 'Sesi login tidak tersedia. Silakan login kembali.',
      );
    }

    try {
      final response = await http.patch(
        Uri.parse('${ApiConfig.baseUrl}/api/bookings/$bookingId/cancel'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 20));

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        return CancelBookingResult(
          success: false,
          statusCode: response.statusCode,
          message: 'Respons pembatalan dari server tidak valid. Perbarui riwayat untuk memastikan statusnya.',
        );
      }

      final success = response.statusCode == 200 && decoded['success'] == true;
      return CancelBookingResult(
        success: success,
        statusCode: response.statusCode,
        message: decoded['message']?.toString() ??
            (success ? 'Booking berhasil dibatalkan.' : 'Pembatalan gagal.'),
        bookingId: decoded['booking_id'] is num
            ? (decoded['booking_id'] as num).toInt()
            : null,
        bookingStatus: decoded['booking_status']?.toString(),
      );
    } on TimeoutException {
      return const CancelBookingResult(
        success: false,
        statusCode: 0,
        message: 'Respons server terlalu lama. Pembatalan mungkin sudah diproses. Perbarui riwayat sebelum mencoba lagi.',
      );
    } on SocketException {
      return const CancelBookingResult(
        success: false,
        statusCode: 0,
        message: 'Koneksi terputus. Status pembatalan belum dapat dipastikan. Perbarui riwayat.',
      );
    } catch (_) {
      return const CancelBookingResult(
        success: false,
        statusCode: 0,
        message: 'Hasil pembatalan belum dapat dipastikan. Perbarui riwayat sebelum mencoba lagi.',
      );
    }
  }
}