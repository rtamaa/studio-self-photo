import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'session_storage.dart';

class FeedbackApiResult {
  final bool success;
  final String message;
  final int statusCode;

  const FeedbackApiResult({required this.success, required this.message, required this.statusCode});
}

class FeedbackService {
  FeedbackService._();
  static const _timeout = Duration(seconds: 15);

  static Future<FeedbackApiResult> sendFeedback(String message) async {
    final clean = message.trim();
    if (clean.isEmpty || clean.length > 1000) {
      return const FeedbackApiResult(success: false, message: 'Pesan wajib diisi, maksimal 1000 karakter.', statusCode: 0);
    }
    try {
      final token = await SessionStorage.getToken();
      if (token == null || token.trim().isEmpty) {
        return const FeedbackApiResult(success: false, message: 'Silakan login kembali.', statusCode: 401);
      }
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/feedback'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'message': clean, 'priority': 'low'}),
      ).timeout(_timeout);
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) throw const FormatException();
      final errors = decoded['errors'];
      String errorMessage = decoded['message']?.toString() ?? 'Gagal mengirim kritik dan saran.';
      if (errors is Map && errors.isNotEmpty) {
        final first = errors.values.first;
        if (first is List && first.isNotEmpty) errorMessage = first.first.toString();
      }
      return FeedbackApiResult(success: response.statusCode == 201 && decoded['success'] == true,
          message: errorMessage, statusCode: response.statusCode);
    } on TimeoutException {
      return const FeedbackApiResult(success: false, message: 'Permintaan terlalu lama. Periksa riwayat feedback sebelum mengirim ulang.', statusCode: 0);
    } catch (_) {
      return const FeedbackApiResult(success: false, message: 'Tidak dapat menghubungi Laravel. Periksa koneksi sebelum mengirim ulang.', statusCode: 0);
    }
  }
}