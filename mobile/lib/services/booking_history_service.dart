
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'session_storage.dart';

// ============================================
// MODEL DATA RIWAYAT BOOKING DARI LARAVEL API
// ============================================

class CustomerBookingHistory {
  final int id;
  final int packageId;
  final String packageName;
  final int? roomId;
  final String roomName;
  final String bookingDate;
  final String startTime;
  final String endTime;
  final String bookingStatus;
  final String specialRequest;
  final int price;
  final String createdAt;

  const CustomerBookingHistory({
    required this.id,
    required this.packageId,
    required this.packageName,
    required this.roomId,
    required this.roomName,
    required this.bookingDate,
    required this.startTime,
    required this.endTime,
    required this.bookingStatus,
    required this.specialRequest,
    required this.price,
    required this.createdAt,
  });

  // ==========================================
  // KONVERSI ANGKA DARI LARAVEL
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
  // MEMBACA DATA JSON DARI LARAVEL
  // ==========================================

  factory CustomerBookingHistory.fromJson(
      Map<String, dynamic> json,
      ) {
    return CustomerBookingHistory(
      id: _toInt(json['id']),
      packageId: _toInt(json['package_id']),
      packageName: json['package_name']?.toString() ?? '',
      roomId: json['room_id'] == null
          ? null
          : _toInt(json['room_id']),
      roomName: json['room_name']?.toString() ?? '',
      bookingDate: json['booking_date']?.toString() ?? '',
      startTime: json['start_time']?.toString() ?? '',
      endTime: json['end_time']?.toString() ?? '',
      bookingStatus:
      json['booking_status']?.toString() ?? '',
      specialRequest:
      json['special_request']?.toString() ?? '',
      price: _toInt(json['price']),
      createdAt: json['created_at']?.toString() ?? '',
    );
  }

  // ==========================================
  // KODE BOOKING
  // ==========================================

  String get code => '#$id';

  // ==========================================
  // NAMA PAKET
  // ==========================================

  String get displayPackageName {
    return packageName.startsWith('Paket ')
        ? packageName.substring(6)
        : packageName;
  }

  // ==========================================
  // FORMAT HARGA RUPIAH
  // ==========================================

  String get priceText {
    final digits = price.toString();

    final formatted = digits.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (match) => '.',
    );

    return 'Rp$formatted';
  }

  // ==========================================
  // STATUS BOOKING
  // ==========================================

  String get statusText {
    switch (bookingStatus) {
      case 'pending':
        return 'Menunggu Pembayaran';

      case 'waiting_confirmation':
        return 'Menunggu Konfirmasi Admin';

      case 'confirmed':
        return 'Dikonfirmasi';

      case 'cancelled':
        return 'Dibatalkan';

      case 'draft':
        return 'Draft';

      default:
        return bookingStatus.isEmpty
            ? 'Tidak diketahui'
            : bookingStatus;
    }
  }

  // ==========================================
  // FORMAT TANGGAL BAHASA INDONESIA
  // ==========================================

  String get dateText {
    final value = DateTime.tryParse(bookingDate);

    if (value == null) {
      return bookingDate;
    }

    const days = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];

    const months = [
      '',
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];

    return '${days[value.weekday - 1]}, '
        '${value.day} ${months[value.month]} ${value.year}';
  }

  // ==========================================
  // FORMAT JAM BOOKING
  // ==========================================

  String get timeText {
    return '${startTime.replaceAll(':', '.')}–'
        '${endTime.replaceAll(':', '.')} WIB';
  }

  // ==========================================
  // DURASI BOOKING
  // ==========================================

  String get durationText {
    final start = startTime.split(':');
    final end = endTime.split(':');

    if (start.length < 2 || end.length < 2) {
      return '-';
    }

    final startMinutes =
        (int.tryParse(start[0]) ?? 0) * 60 +
            (int.tryParse(start[1]) ?? 0);

    final endMinutes =
        (int.tryParse(end[0]) ?? 0) * 60 +
            (int.tryParse(end[1]) ?? 0);

    return '${endMinutes - startMinutes} menit';
  }
}

// ============================================
// MODEL HASIL PERMINTAAN RIWAYAT BOOKING
// ============================================

class CustomerBookingHistoryResult {
  final bool success;
  final String message;
  final int statusCode;
  final List<CustomerBookingHistory> bookings;

  const CustomerBookingHistoryResult({
    required this.success,
    required this.message,
    required this.statusCode,
    required this.bookings,
  });
}

// ============================================
// SERVICE RIWAYAT BOOKING - LARAVEL
// GET /api/bookings
// ============================================

class BookingHistoryService {
  BookingHistoryService._();

  static const Duration _timeout = Duration(seconds: 15);

  static Future<CustomerBookingHistoryResult> getMyBookings() async {
    // ========================================
    // 1. AMBIL TOKEN LOGIN
    // ========================================

    String? storedToken;

    try {
      storedToken = await SessionStorage.getToken();
    } catch (_) {
      return const CustomerBookingHistoryResult(
        success: false,
        message: 'Gagal membaca sesi login di perangkat.',
        statusCode: 0,
        bookings: [],
      );
    }

    // ========================================
    // 2. PERIKSA TOKEN YANG TERSIMPAN
    // ========================================

    final token = storedToken?.trim() ?? '';

    if (token.isEmpty) {
      return const CustomerBookingHistoryResult(
        success: false,
        message:
        'Sesi login tidak ditemukan. '
            'Silakan login kembali.',
        statusCode: 401,
        bookings: [],
      );
    }

    // Tidak menggunakan RegExp untuk memvalidasi token.
    // Laravel Sanctum akan memvalidasi Bearer Token.
    //
    // Jangan mencetak token pada log aplikasi.

    // ========================================
    // 3. KIRIM PERMINTAAN KE LARAVEL
    // ========================================

    try {
      final response = await http
          .get(
        Uri.parse(ApiConfig.myBookings),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      )
          .timeout(_timeout);

      // ======================================
      // 4. TOKEN DITOLAK LARAVEL
      // ======================================

      if (response.statusCode == 401) {
        return const CustomerBookingHistoryResult(
          success: false,
          message:
          'Sesi login tidak berlaku di Laravel. '
              'Silakan logout lalu login kembali.',
          statusCode: 401,
          bookings: [],
        );
      }

      // ======================================
      // 5. BACA RESPONS JSON
      // ======================================

      final decoded = jsonDecode(response.body);

      if (decoded is! Map<String, dynamic>) {
        throw const FormatException(
          'Respons server bukan objek JSON.',
        );
      }

      final message =
          decoded['message']?.toString() ??
              'Gagal memuat riwayat booking.';

      // ======================================
      // 6. PERIKSA STATUS RESPONS
      // ======================================

      if (response.statusCode != 200 ||
          decoded['success'] != true) {
        return CustomerBookingHistoryResult(
          success: false,
          message: message,
          statusCode: response.statusCode,
          bookings: const [],
        );
      }

      // ======================================
      // 7. AMBIL DAFTAR BOOKING
      // ======================================

      final rawBookings = decoded['bookings'];

      if (rawBookings is! List) {
        throw const FormatException(
          'Daftar booking dari Laravel tidak valid.',
        );
      }

      // ======================================
      // 8. KONVERSI DATA BOOKING
      // ======================================

      final bookings = rawBookings.map((item) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException(
            'Item booking dari Laravel tidak valid.',
          );
        }

        return CustomerBookingHistory.fromJson(item);
      }).toList();

      // ======================================
      // 9. KEMBALIKAN HASIL
      // ======================================

      return CustomerBookingHistoryResult(
        success: true,
        message: message,
        statusCode: response.statusCode,
        bookings: bookings,
      );
    }

    // ========================================
    // 10. TIMEOUT
    // ========================================

    on TimeoutException {
      return const CustomerBookingHistoryResult(
        success: false,
        message:
        'Server terlalu lama merespons. '
            'Coba perbarui riwayat.',
        statusCode: 0,
        bookings: [],
      );
    }

    // ========================================
    // 11. KONEKSI TERPUTUS
    // ========================================

    on SocketException {
      return const CustomerBookingHistoryResult(
        success: false,
        message: 'Tidak dapat terhubung ke server Laravel.',
        statusCode: 0,
        bookings: [],
      );
    }

    // ========================================
    // 12. FORMAT JSON TIDAK SESUAI
    // ========================================

    on FormatException {
      return const CustomerBookingHistoryResult(
        success: false,
        message:
        'Format data riwayat dari Laravel tidak sesuai.',
        statusCode: 0,
        bookings: [],
      );
    }

    // ========================================
    // 13. ERROR TIDAK TERDUGA
    // ========================================

    catch (_) {
      return const CustomerBookingHistoryResult(
        success: false,
        message:
        'Gagal membaca riwayat booking dari server.',
        statusCode: 0,
        bookings: [],
      );
    }
  }
}