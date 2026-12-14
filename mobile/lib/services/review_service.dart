import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'session_storage.dart';

class ReviewApiResult {
  final bool success;
  final String message;
  final int statusCode;
  final List<int> reviewedBookingIds;

  const ReviewApiResult({
    required this.success,
    required this.message,
    required this.statusCode,
    this.reviewedBookingIds = const [],
  });
}

class ReviewService {
  ReviewService._();
  static const _timeout = Duration(seconds: 15);

  static Future<ReviewApiResult> getMyReviews() async {
    try {
      final token = await SessionStorage.getToken();
      if (token == null || token.trim().isEmpty) {
        return const ReviewApiResult(success: false, message: 'Silakan login kembali.', statusCode: 401);
      }
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/reviews'),
        headers: {'Accept': 'application/json', 'Authorization': 'Bearer $token'},
      ).timeout(_timeout);
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) throw const FormatException();
      if (response.statusCode != 200 || decoded['success'] != true || decoded['data'] is! List) {
        return ReviewApiResult(success: false, message: _message(decoded, 'Gagal mengambil review.'), statusCode: response.statusCode);
      }
      final ids = <int>[];
      for (final item in decoded['data'] as List) {
        if (item is Map) {
          final id = int.tryParse('${item['booking_id']}');
          if (id != null) ids.add(id);
        }
      }
      return ReviewApiResult(success: true, message: 'Review berhasil dimuat.', statusCode: 200, reviewedBookingIds: ids);
    } on TimeoutException {
      return const ReviewApiResult(success: false, message: 'Permintaan review terlalu lama.', statusCode: 0);
    } catch (_) {
      return const ReviewApiResult(success: false, message: 'Tidak dapat memuat review dari Laravel.', statusCode: 0);
    }
  }

  static Future<ReviewApiResult> sendReview({
    required int bookingId,
    required int rating,
    required String comment,
  }) async {
    if (rating < 1 || rating > 5 || comment.trim().length < 10 || comment.trim().length > 1000) {
      return const ReviewApiResult(success: false, message: 'Rating harus 1–5 dan komentar 10–1000 karakter.', statusCode: 0);
    }
    try {
      final token = await SessionStorage.getToken();
      if (token == null || token.trim().isEmpty) {
        return const ReviewApiResult(success: false, message: 'Silakan login kembali.', statusCode: 401);
      }
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/reviews'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'booking_id': bookingId, 'rating': rating, 'comment': comment.trim()}),
      ).timeout(_timeout);
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) throw const FormatException();
      return ReviewApiResult(
        success: response.statusCode == 201 && decoded['success'] == true,
        message: _message(decoded, 'Gagal mengirim review.'),
        statusCode: response.statusCode,
      );
    } on TimeoutException {
      return const ReviewApiResult(success: false, message: 'Permintaan terlalu lama. Cek review sebelum mencoba ulang.', statusCode: 0);
    } catch (_) {
      return const ReviewApiResult(success: false, message: 'Koneksi terputus. Periksa daftar review sebelum mencoba ulang.', statusCode: 0);
    }
  }

  static String _message(Map<String, dynamic> data, String fallback) {
    final errors = data['errors'];
    if (errors is Map && errors.isNotEmpty) {
      final first = errors.values.first;
      if (first is List && first.isNotEmpty) return first.first.toString();
    }
    return data['message']?.toString() ?? fallback;
  }
}