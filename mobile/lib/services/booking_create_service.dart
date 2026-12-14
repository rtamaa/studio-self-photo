
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'session_storage.dart';

// ============================================
// MODEL HASIL BOOKING DAN PEMBAYARAN LARAVEL
// ============================================

class CreatedPhotoBooking {
  final int id;
  final int packageId;
  final int roomId;
  final String date;
  final String startTime;
  final String endTime;
  final String bookingStatus;
  final String specialRequest;

  // Data draft pembayaran Laravel.
  final String orderId;
  final int grossAmount;

  const CreatedPhotoBooking({
    required this.id,
    required this.packageId,
    required this.roomId,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.bookingStatus,
    required this.specialRequest,
    required this.orderId,
    required this.grossAmount,
  });

  factory CreatedPhotoBooking.fromJson(
      Map<String, dynamic> json,
      ) {
    return CreatedPhotoBooking(
      id: (json['id'] as num).toInt(),
      packageId: (json['package_id'] as num).toInt(),
      roomId: (json['room_id'] as num).toInt(),
      date: json['date']?.toString() ?? '',
      startTime: json['start_time']?.toString() ?? '',
      endTime: json['end_time']?.toString() ?? '',
      bookingStatus:
      json['booking_status']?.toString() ?? '',
      specialRequest:
      json['special_request']?.toString() ?? '',
      orderId: json['order_id']?.toString() ?? '',
      grossAmount:
      (json['gross_amount'] as num?)?.toInt() ?? 0,
    );
  }

  String get formattedGrossAmount {
    final formatted = grossAmount.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (match) => '.',
    );

    return 'Rp$formatted';
  }
}

// ============================================
// MODEL RESPONS CREATE BOOKING
// ============================================

class CreateBookingResult {
  final bool success;
  final String message;
  final int statusCode;
  final CreatedPhotoBooking? booking;

  const CreateBookingResult({
    required this.success,
    required this.message,
    required this.statusCode,
    this.booking,
  });
}

// ============================================
// SERVICE CREATE BOOKING - LARAVEL
// POST /api/bookings
// ============================================

class BookingCreateService {
  BookingCreateService._();

  static Future<CreateBookingResult> createBooking({
    required int packageId,
    required String date,
    required String startTime,
    required String specialRequest,
  }) async {
    // ========================================
    // 1. AMBIL TOKEN LOGIN
    // ========================================

    String? token;

    try {
      token = await SessionStorage.getToken();
    } catch (_) {
      return const CreateBookingResult(
        success: false,
        message: 'Gagal membaca sesi login di perangkat.',
        statusCode: 0,
      );
    }

    // ========================================
    // 2. VALIDASI TOKEN LARAVEL SANCTUM
    // ========================================

    if (token == null || token.trim().isEmpty) {
      return const CreateBookingResult(
        success: false,
        message:
        'Sesi login tidak ditemukan. '
            'Silakan login kembali.',
        statusCode: 401,
      );
    }

    final validToken = RegExp(r'^\d+\|[a-fA-F0-9]{40}$');

    if (!validToken.hasMatch(token)) {
      return const CreateBookingResult(
        success: false,
        message:
        'Format token Laravel tidak valid. '
            'Silakan login kembali.',
        statusCode: 401,
      );
    }

    // ========================================
    // 3. SIAPKAN DATA BOOKING
    // ========================================

    final requestBody = jsonEncode({
      'package_id': packageId,
      'date': date,
      'start_time': startTime,
      'special_request': specialRequest,
    });

    // ========================================
    // 4. KIRIM BOOKING KE LARAVEL
    // ========================================

    try {
      final response = await http
          .post(
        Uri.parse(ApiConfig.bookings),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: requestBody,
      )
          .timeout(const Duration(seconds: 20));

      // ======================================
      // 5. BACA RESPONS JSON
      // ======================================

      Map<String, dynamic> responseData;

      try {
        final decoded = jsonDecode(response.body);

        if (decoded is! Map<String, dynamic>) {
          return CreateBookingResult(
            success: false,
            message:
            'Format respons server tidak sesuai.',
            statusCode: response.statusCode,
          );
        }

        responseData = decoded;
      } on FormatException {
        return CreateBookingResult(
          success: false,
          message:
          'Server mengirim respons yang tidak valid.',
          statusCode: response.statusCode,
        );
      }

      final message =
          responseData['message']?.toString() ??
              'Terjadi kesalahan saat memproses booking.';

      // ======================================
      // 6. BOOKING BERHASIL
      // ======================================

      if (response.statusCode == 201 &&
          responseData['success'] == true) {
        try {
          final bookingData = responseData['booking'];

          if (bookingData is! Map<String, dynamic>) {
            return const CreateBookingResult(
              success: false,
              message:
              'Booking mungkin sudah dibuat, tetapi '
                  'detail respons tidak lengkap. '
                  'Periksa riwayat booking sebelum mencoba lagi.',
              statusCode: 201,
            );
          }

          final booking =
          CreatedPhotoBooking.fromJson(bookingData);

          // Informasi pembayaran harus tersedia.
          // Jangan tampilkan order_id kosong atau Rp0.
          if (booking.orderId.isEmpty ||
              booking.grossAmount <= 0) {
            return const CreateBookingResult(
              success: false,
              message:
              'Booking mungkin sudah dibuat, tetapi '
                  'informasi pembayaran belum lengkap. '
                  'Periksa riwayat booking sebelum mencoba lagi.',
              statusCode: 201,
            );
          }

          return CreateBookingResult(
            success: true,
            message: message,
            statusCode: 201,
            booking: booking,
          );
        } catch (_) {
          return const CreateBookingResult(
            success: false,
            message:
            'Booking mungkin sudah dibuat, tetapi '
                'data hasil tidak dapat dibaca. '
                'Periksa riwayat booking sebelum mencoba lagi.',
            statusCode: 201,
          );
        }
      }

      // ======================================
      // 7. TOKEN TIDAK VALID
      // ======================================

      if (response.statusCode == 401) {
        return CreateBookingResult(
          success: false,
          message: message,
          statusCode: 401,
        );
      }

      // ======================================
      // 8. SLOT TERISI / VALIDASI GAGAL
      // ======================================

      if (response.statusCode == 409 ||
          response.statusCode == 422) {
        return CreateBookingResult(
          success: false,
          message: message,
          statusCode: response.statusCode,
        );
      }

      // ======================================
      // 9. ERROR LAIN DARI SERVER
      // ======================================

      return CreateBookingResult(
        success: false,
        message: message,
        statusCode: response.statusCode,
      );
    }

    // ========================================
    // 10. TIMEOUT
    // ========================================

    on TimeoutException {
      return const CreateBookingResult(
        success: false,
        message:
        'Permintaan terlalu lama. '
            'Booking mungkin sudah tersimpan. '
            'Periksa riwayat booking sebelum mencoba lagi.',
        statusCode: 0,
      );
    }

    // ========================================
    // 11. KONEKSI TERPUTUS
    // ========================================

    on SocketException {
      return const CreateBookingResult(
        success: false,
        message:
        'Koneksi server terputus. '
            'Hasil booking belum dapat dipastikan. '
            'Jangan langsung mengirim ulang.',
        statusCode: 0,
      );
    }

    // ========================================
    // 12. ERROR TIDAK TERDUGA
    // ========================================

    catch (_) {
      return const CreateBookingResult(
        success: false,
        message:
        'Tidak dapat memastikan hasil booking. '
            'Periksa riwayat booking sebelum mencoba lagi.',
        statusCode: 0,
      );
    }
  }
}