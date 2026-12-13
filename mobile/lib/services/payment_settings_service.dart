
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'api_config.dart';

// ============================================
// MODEL INFORMASI PEMBAYARAN MANUAL
// ============================================
class StudioPaymentSettings {
  final String bankName;
  final String accountNumber;
  final String accountHolder;
  final String whatsappNumber;

  const StudioPaymentSettings({
    required this.bankName,
    required this.accountNumber,
    required this.accountHolder,
    required this.whatsappNumber,
  });

  factory StudioPaymentSettings.fromJson(
      Map<String, dynamic> json,
      ) {
    return StudioPaymentSettings(
      bankName: json['bank_name']?.toString().trim() ?? '',
      accountNumber:
      json['account_number']?.toString().trim() ?? '',
      accountHolder:
      json['account_holder']?.toString().trim() ?? '',
      whatsappNumber:
      json['whatsapp_number']?.toString().trim() ?? '',
    );
  }

  bool get isComplete =>
      bankName.isNotEmpty &&
          accountNumber.isNotEmpty &&
          accountHolder.isNotEmpty &&
          whatsappNumber.isNotEmpty;
}

// ============================================
// MODEL HASIL GET PAYMENT SETTINGS
// ============================================
class PaymentSettingsResult {
  final bool success;
  final bool configured;
  final String message;
  final StudioPaymentSettings? settings;

  const PaymentSettingsResult({
    required this.success,
    required this.configured,
    required this.message,
    this.settings,
  });
}

// ============================================
// SERVICE GET /api/payment-settings
// ============================================
class PaymentSettingsService {
  PaymentSettingsService._();

  static Future<PaymentSettingsResult> getSettings() async {
    try {
      final response = await http
          .get(
        Uri.parse(
          '${ApiConfig.baseUrl}/api/payment-settings',
        ),
        headers: {
          'Accept': 'application/json',
        },
      )
          .timeout(const Duration(seconds: 15));

      final decoded = jsonDecode(response.body);

      if (decoded is! Map<String, dynamic>) {
        return const PaymentSettingsResult(
          success: false,
          configured: false,
          message: 'Format informasi pembayaran tidak valid.',
        );
      }

      final message =
          decoded['message']?.toString() ??
              'Informasi pembayaran belum tersedia.';

      if (response.statusCode != 200 ||
          decoded['success'] != true) {
        return PaymentSettingsResult(
          success: false,
          configured: false,
          message: message,
        );
      }

      if (decoded['configured'] != true) {
        return PaymentSettingsResult(
          success: true,
          configured: false,
          message: message,
        );
      }

      final rawSettings = decoded['payment_settings'];

      if (rawSettings is! Map<String, dynamic>) {
        return const PaymentSettingsResult(
          success: false,
          configured: false,
          message: 'Detail rekening belum lengkap.',
        );
      }

      final settings =
      StudioPaymentSettings.fromJson(rawSettings);

      if (!settings.isComplete) {
        return const PaymentSettingsResult(
          success: false,
          configured: false,
          message: 'Informasi pembayaran belum lengkap.',
        );
      }

      return PaymentSettingsResult(
        success: true,
        configured: true,
        message: message,
        settings: settings,
      );
    } on TimeoutException {
      return const PaymentSettingsResult(
        success: false,
        configured: false,
        message: 'Server terlalu lama merespons.',
      );
    } on SocketException {
      return const PaymentSettingsResult(
        success: false,
        configured: false,
        message: 'Tidak dapat terhubung ke Go API.',
      );
    } catch (_) {
      return const PaymentSettingsResult(
        success: false,
        configured: false,
        message: 'Gagal membaca informasi pembayaran.',
      );
    }
  }
}