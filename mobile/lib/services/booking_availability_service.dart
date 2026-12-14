
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_config.dart';

// ============================================
// MODEL SLOT JADWAL DARI LARAVEL API
// ============================================

class AvailabilitySlot {
  final String startTime;
  final String endTime;
  final bool available;
  final String reason;

  const AvailabilitySlot({
    required this.startTime,
    required this.endTime,
    required this.available,
    required this.reason,
  });

  factory AvailabilitySlot.fromJson(
      Map<String, dynamic> json,
      ) {
    return AvailabilitySlot(
      startTime: json['start_time']?.toString() ?? '',
      endTime: json['end_time']?.toString() ?? '',
      available: json['available'] == true,
      reason: json['reason']?.toString() ?? '',
    );
  }
}

// ============================================
// MODEL HASIL KETERSEDIAAN JADWAL
// ============================================

class AvailabilityResult {
  final bool success;
  final String message;
  final List<AvailabilitySlot> slots;

  const AvailabilityResult({
    required this.success,
    required this.message,
    required this.slots,
  });
}

// ============================================
// SERVICE KETERSEDIAAN BOOKING LARAVEL
// GET /api/packages/{id}/available-slots
// ============================================

class BookingAvailabilityService {
  BookingAvailabilityService._();

  static Future<AvailabilityResult> getAvailability({
    required int packageId,
    required String date,
  }) async {
    try {
      // ======================================
      // 1. SIAPKAN ENDPOINT LARAVEL
      // ======================================

      final uri = Uri.parse(
        '${ApiConfig.baseUrl}/api/packages/'
            '$packageId/available-slots',
      ).replace(
        queryParameters: {
          'date': date,
        },
      );

      // ======================================
      // 2. KIRIM PERMINTAAN
      // ======================================

      final response = await http
          .get(
        uri,
        headers: {
          'Accept': 'application/json',
        },
      )
          .timeout(const Duration(seconds: 15));

      // ======================================
      // 3. BACA RESPONS JSON
      // ======================================

      final decoded = jsonDecode(response.body);

      if (decoded is! Map<String, dynamic>) {
        return const AvailabilityResult(
          success: false,
          message: 'Format respons jadwal tidak valid.',
          slots: [],
        );
      }

      // ======================================
      // 4. PERIKSA STATUS RESPONS
      // ======================================

      if (response.statusCode != 200 ||
          decoded['success'] != true) {
        return AvailabilityResult(
          success: false,
          message:
          decoded['message']?.toString() ??
              'Gagal mengambil ketersediaan jadwal.',
          slots: const [],
        );
      }

      // ======================================
      // 5. AMBIL DAFTAR SLOT
      // ======================================

      final rawSlots = decoded['slots'];

      if (rawSlots is! List) {
        return const AvailabilityResult(
          success: false,
          message: 'Format daftar slot tidak valid.',
          slots: [],
        );
      }

      // ======================================
      // 6. KONVERSI JSON KE MODEL FLUTTER
      // ======================================

      final slots = rawSlots.map((item) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException(
            'Format item slot tidak valid.',
          );
        }

        return AvailabilitySlot.fromJson(item);
      }).toList();

      return AvailabilityResult(
        success: true,
        message:
        decoded['message']?.toString() ??
            'Jadwal berhasil diambil.',
        slots: slots,
      );
    } catch (_) {
      return const AvailabilityResult(
        success: false,
        message:
        'Gagal menghubungi Laravel API. '
            'Periksa koneksi dan coba kembali.',
        slots: [],
      );
    }
  }
}