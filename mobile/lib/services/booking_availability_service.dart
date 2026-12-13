import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_config.dart';

// Slot jadwal yang dikirim oleh Go API.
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

  factory AvailabilitySlot.fromJson(Map<String, dynamic> json) {
    return AvailabilitySlot(
      startTime: json['start_time']?.toString() ?? '',
      endTime: json['end_time']?.toString() ?? '',
      available: json['available'] == true,
      reason: json['reason']?.toString() ?? '',
    );
  }
}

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

class BookingAvailabilityService {
  BookingAvailabilityService._();

  static Future<AvailabilityResult> getAvailability({
    required int packageId,
    required String date,
  }) async {
    try {
      final uri = Uri.parse(
        '${ApiConfig.baseUrl}/api/booking-availability',
      ).replace(queryParameters: {
        'package_id': packageId.toString(),
        'date': date,
      });

      final response = await http.get(
        uri,
        headers: {'Accept': 'application/json'},
      ).timeout(const Duration(seconds: 15));

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        return const AvailabilityResult(
          success: false,
          message: 'Format respons jadwal tidak valid.',
          slots: [],
        );
      }

      if (response.statusCode != 200 || decoded['success'] != true) {
        return AvailabilityResult(
          success: false,
          message: decoded['message']?.toString() ??
              'Gagal mengambil ketersediaan jadwal.',
          slots: const [],
        );
      }

      final rawSlots = decoded['slots'];
      if (rawSlots is! List) {
        return const AvailabilityResult(
          success: false,
          message: 'Format daftar slot tidak valid.',
          slots: [],
        );
      }

      return AvailabilityResult(
        success: true,
        message: decoded['message']?.toString() ?? 'Jadwal berhasil diambil.',
        slots: rawSlots
            .map((item) => AvailabilitySlot.fromJson(
          item as Map<String, dynamic>,
        ))
            .toList(),
      );
    } catch (_) {
      return const AvailabilityResult(
        success: false,
        message: 'Gagal menghubungi Go API. Periksa koneksi dan coba lagi.',
        slots: [],
      );
    }
  }
}