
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
  // MEMBACA DATA JSON DARI LARAVEL API
  // ==========================================

  factory CustomerBookingHistory.fromJson(
      Map<String, dynamic> json,
      ) {
    int requiredInt(String key) {
      final value = json[key];

      if (value is num) {
        return value.toInt();
      }

      return int.parse(value.toString());
    }

    return CustomerBookingHistory(
      id: requiredInt('id'),
      packageId: requiredInt('package_id'),
      packageName: json['package_name']?.toString() ?? '',
      roomId: json['room_id'] == null
          ? null
          : int.tryParse(json['room_id'].toString()),
      roomName: json['room_name']?.toString() ?? '',
      bookingDate: json['booking_date']?.toString() ?? '',
      startTime: json['start_time']?.toString() ?? '',
      endTime: json['end_time']?.toString() ?? '',
      bookingStatus:
      json['booking_status']?.toString() ?? '',
      specialRequest:
      json['special_request']?.toString() ?? '',
      price: requiredInt('price'),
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
    final buffer = StringBuffer();

    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        buffer.write('.');
      }

      buffer.write(digits[i]);
    }

    return 'Rp$buffer';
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

    final a = (int.tryParse(start[0]) ?? 0) * 60 +
        (int.tryParse(start[1]) ?? 0);

    final b = (int.tryParse(end[0]) ?? 0) * 60 +
        (int.tryParse(end[1]) ?? 0);

    return '${b - a} menit';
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

  static Future<CustomerBookingHistoryResult> getMyBookings() async {
    // ========================================
    // 1. AMBIL TOKEN LOGIN
    // ========================================

    String? token;

    try {
      token = await SessionStorage.getToken();
    } catch (_) {
      return const CustomerBookingHistoryResult(
        success: false,
        message: 'Gagal membaca sesi login di perangkat.',
        statusCode: 0,
        bookings: [],
      );
    }

    // ========================================
    // 2. VALIDASI TOKEN LARAVEL SANCTUM
    // ========================================

    if (token == null ||
        !RegExp(r'^\d+\|[a-fA-F0-9]{40}$').hasMatch(token)) {
      return const CustomerBookingHistoryResult(
        success: false,
        message:
        'Sesi login Laravel tidak valid. Silakan login kembali.',
        statusCode: 401,
        bookings: [],
      );
    }

    // ========================================
    // 3. KIRIM PERMINTAAN KE LARAVEL API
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
          .timeout(const Duration(seconds: 15));

      // ======================================
      // 4. BACA RESPONS JSON
      // ======================================

      final decoded = jsonDecode(response.body);

      if (decoded is! Map<String, dynamic>) {
        throw const FormatException(
          'Respons bukan objek JSON',
        );
      }

      final message =
          decoded['message']?.toString() ??
              'Gagal memuat riwayat.';

      // ======================================
      // 5. PERIKSA STATUS RESPONS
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
      // 6. AMBIL DAFTAR BOOKING
      // ======================================

      final raw = decoded['bookings'];

      if (raw is! List) {
        throw const FormatException(
          'Daftar booking tidak valid',
        );
      }

      final bookings = raw.map((item) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException(
            'Item booking tidak valid',
          );
        }

        return CustomerBookingHistory.fromJson(item);
      }).toList();

      // ======================================
      // 7. KEMBALIKAN HASIL KE FLUTTER
      // ======================================

      return CustomerBookingHistoryResult(
        success: true,
        message: message,
        statusCode: response.statusCode,
        bookings: bookings,
      );
    }

    // ========================================
    // 8. PENANGANAN TIMEOUT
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
    // 9. PENANGANAN KONEKSI
    // ========================================

    on SocketException {
      return const CustomerBookingHistoryResult(
        success: false,
        message:
        'Tidak dapat terhubung ke server Laravel.',
        statusCode: 0,
        bookings: [],
      );
    }

    // ========================================
    // 10. PENANGANAN ERROR LAIN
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