import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'session_storage.dart';

// Model booking dan draft pembayaran dari Laravel.
class CreatedPhotoBooking {
  final int id;
  final int packageId;
  final int roomId;
  final String date;
  final String startTime;
  final String endTime;
  final String bookingStatus;
  final String specialRequest;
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

  static int _toInt(dynamic value) {
    if (value is num) return value.toInt();
    if (value is String) return num.tryParse(value.trim())?.toInt() ?? 0;
    return 0;
  }

  factory CreatedPhotoBooking.fromJson(Map<String, dynamic> json) {
    return CreatedPhotoBooking(
      id: _toInt(json['id']),
      packageId: _toInt(json['package_id']),
      roomId: _toInt(json['room_id']),
      date: json['date']?.toString() ??
          json['booking_date']?.toString() ??
          '',
      startTime: json['start_time']?.toString() ?? '',
      endTime: json['end_time']?.toString() ?? '',
      bookingStatus: json['booking_status']?.toString() ?? '',
      specialRequest: json['special_request']?.toString() ?? '',
      orderId: json['order_id']?.toString() ?? '',
      grossAmount: _toInt(json['gross_amount']),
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

class BookingCreateService {
  BookingCreateService._();

  static const Duration _timeout = Duration(seconds: 20);

  static Future<CreateBookingResult> createBooking({
    required int packageId,
    required String date,
    required String startTime,
    required String specialRequest,
  }) async {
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

    final token = storedToken?.trim() ?? '';
    if (token.isEmpty) {
      return const CreateBookingResult(
        success: false,
        message: 'Sesi login tidak ditemukan. Silakan login kembali.',
        statusCode: 401,
      );
    }

    // Validitas Bearer token ditentukan Laravel Sanctum, bukan regex di Flutter.
    final requestBody = jsonEncode({
      'package_id': packageId,
      'date': date,
      'start_time': startTime,
      'special_request': specialRequest,
    });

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

      // Diagnostik tidak mengandung token, nama, email, atau nomor rekening.
      // Jangan menampilkan response.body mentah pada log.
      Map<String, dynamic> data;
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is! Map<String, dynamic>) {
          return CreateBookingResult(
            success: false,
            message: response.statusCode >= 200 && response.statusCode < 300
                ? 'Booking mungkin sudah dibuat, tetapi format respons tidak sesuai. Periksa riwayat sebelum mencoba lagi.'
                : 'Format respons server tidak sesuai.',
            statusCode: response.statusCode,
          );
        }
        data = decoded;
      } on FormatException {
        return CreateBookingResult(
          success: false,
          message: response.statusCode >= 200 && response.statusCode < 300
              ? 'Booking mungkin sudah dibuat, tetapi respons tidak dapat dibaca. Periksa riwayat sebelum mencoba lagi.'
              : 'Server mengirim respons yang tidak valid.',
          statusCode: response.statusCode,
        );
      }

      final message = data['message']?.toString() ??
          'Terjadi kesalahan saat memproses booking.';
      final httpSuccess = response.statusCode == 200 || response.statusCode == 201;
      final apiSuccess = data['success'] == true;

      if (httpSuccess && apiSuccess) {
        try {
          // Laravel BookingController mengirim booking langsung pada key ini.
          final rawBooking = data['booking'];
          if (rawBooking is! Map<String, dynamic>) {
            return CreateBookingResult(
              success: false,
              message: 'Booking mungkin sudah dibuat, tetapi detail booking tidak lengkap. Periksa riwayat sebelum mencoba lagi.',
              statusCode: response.statusCode,
            );
          }

          final booking = CreatedPhotoBooking.fromJson(rawBooking);
          if (booking.id <= 0 || booking.orderId.isEmpty || booking.grossAmount <= 0) {
            return CreateBookingResult(
              success: false,
              message: 'Booking mungkin sudah dibuat, tetapi data pesanan atau pembayaran belum lengkap. Periksa riwayat sebelum mencoba lagi.',
              statusCode: response.statusCode,
            );
          }

          return CreateBookingResult(
            success: true,
            message: message,
            statusCode: response.statusCode,
            booking: booking,
          );
        } catch (_) {
          return CreateBookingResult(
            success: false,
            message: 'Booking mungkin sudah dibuat, tetapi detail respons tidak dapat dibaca. Periksa riwayat sebelum mencoba lagi.',
            statusCode: response.statusCode,
          );
        }
      }

      if (response.statusCode == 401) {
        return const CreateBookingResult(
          success: false,
          message: 'Sesi login tidak berlaku di Laravel. Silakan logout lalu login kembali.',
          statusCode: 401,
        );
      }

      return CreateBookingResult(
        success: false,
        message: message,
        statusCode: response.statusCode,
      );
    } on TimeoutException {
      return const CreateBookingResult(
        success: false,
        message: 'Permintaan terlalu lama. Booking mungkin sudah tersimpan. Periksa riwayat sebelum mencoba lagi.',
        statusCode: 0,
      );
    } on SocketException {
      return const CreateBookingResult(
        success: false,
        message: 'Koneksi server terputus. Hasil booking belum dapat dipastikan. Jangan langsung mengirim ulang.',
        statusCode: 0,
      );
    } catch (_) {
      return const CreateBookingResult(
        success: false,
        message: 'Tidak dapat memastikan hasil booking. Periksa riwayat booking sebelum mencoba lagi.',
        statusCode: 0,
      );
    }
  }
}