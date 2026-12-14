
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

  // ==========================================
  // KONVERSI ANGKA DARI RESPONS LARAVEL
  // ==========================================

  static int _toInt(dynamic value) {
    if (value is num) {
      return value.toInt();
    }

    if (value is String) {
      return num.tryParse(value.trim())?.toInt() ?? 0;
    }

    return 0;
  }

  // ==========================================
  // PARSING DATA BOOKING
  // ==========================================

  factory CreatedPhotoBooking.fromJson(
      Map<String, dynamic> json,
      ) {
    return CreatedPhotoBooking(
      id: _toInt(json['id']),
      packageId: _toInt(json['package_id']),
      roomId: _toInt(json['room_id']),
      date: json['date']?.toString() ??
          json['booking_date']?.toString() ??
          '',
      startTime: json['start_time']?.toString() ?? '',
      endTime: json['end_time']?.toString() ?? '',
      bookingStatus:
      json['booking_status']?.toString() ?? '',
      specialRequest:
      json['special_request']?.toString() ?? '',
      orderId: json['order_id']?.toString() ?? '',
      grossAmount: _toInt(json['gross_amount']),
    );
  }

  // ==========================================
  // FORMAT NOMINAL PEMBAYARAN
  // ==========================================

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

  static const Duration _timeout = Duration(seconds: 20);

  // ==========================================
  // MEMBUAT BOOKING BARU
  // ==========================================

  static Future<CreateBookingResult> createBooking({
    required int packageId,
    required String date,
    required String startTime,
    required String specialRequest,
  }) async {
    // ========================================
    // 1. AMBIL TOKEN LOGIN DARI PERANGKAT
    // ========================================

    String? storedToken;

    try {
      storedToken = await SessionStorage.getToken();
    } catch (_) {
      return const CreateBookingResult(
        success: false,
        message: 'Gagal membaca sesi login di perangkat.',
        statusCode: 0,
      );
    }

    // ========================================
    // 2. PERIKSA APAKAH TOKEN TERSEDIA
    // ========================================

    final token = storedToken?.trim() ?? '';

    if (token.isEmpty) {
      return const CreateBookingResult(
        success: false,
        message:
        'Sesi login tidak ditemukan. '
            'Silakan login kembali.',
        statusCode: 401,
      );
    }

    // Tidak memeriksa panjang atau pola token.
    //
    // Token dikirim ke Laravel sebagai Bearer Token.
    // Middleware auth:sanctum di Laravel yang akan
    // memeriksa apakah token benar-benar valid.
    //
    // Jangan menampilkan token pada debugPrint/log.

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
          .timeout(_timeout);

      // ======================================
      // 5. BACA RESPONS JSON
      // ======================================

      Map<String, dynamic> responseData;

      try {
        final decoded = jsonDecode(response.body);

        if (decoded is! Map<String, dynamic>) {
          return CreateBookingResult(
            success: false,
            message: response.statusCode == 201
                ? 'Booking mungkin sudah dibuat, tetapi '
                'format respons tidak sesuai. '
                'Periksa riwayat sebelum mencoba lagi.'
                : 'Format respons server tidak sesuai.',
            statusCode: response.statusCode,
          );
        }

        responseData = decoded;
      } on FormatException {
        return CreateBookingResult(
          success: false,
          message: response.statusCode == 201
              ? 'Booking mungkin sudah dibuat, tetapi '
              'respons server tidak dapat dibaca. '
              'Periksa riwayat sebelum mencoba lagi.'
              : 'Server mengirim respons yang tidak valid.',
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

          // Pastikan identitas booking valid.
          if (booking.id <= 0) {
            return const CreateBookingResult(
              success: false,
              message:
              'Booking mungkin sudah dibuat, tetapi '
                  'ID booking tidak valid. '
                  'Periksa riwayat booking sebelum mencoba lagi.',
              statusCode: 201,
            );
          }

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
      // 7. TOKEN DITOLAK LARAVEL
      // ======================================

      if (response.statusCode == 401) {
        return const CreateBookingResult(
          success: false,
          message:
          'Sesi login tidak berlaku di Laravel. '
              'Silakan logout lalu login kembali.',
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