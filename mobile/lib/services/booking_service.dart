import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_config.dart';

// ============================================
// MODEL DATA PAKET DARI GO API
// ============================================
class PhotoPackage {
  final int id;
  final String name;
  final String slug;
  final String description;
  final String shortDescription;
  final int duration;
  final int price;
  final int maxPeople;
  final int roomId;
  final String roomName;
  final bool isPopular;

  const PhotoPackage({
    required this.id,
    required this.name,
    required this.slug,
    required this.description,
    required this.shortDescription,
    required this.duration,
    required this.price,
    required this.maxPeople,
    required this.roomId,
    required this.roomName,
    required this.isPopular,
  });

  factory PhotoPackage.fromJson(Map<String, dynamic> json) {
    return PhotoPackage(
      id: (json['id'] as num).toInt(),
      name: json['name']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      shortDescription: json['short_description']?.toString() ?? '',
      duration: (json['duration'] as num).toInt(),
      price: (json['price'] as num).toInt(),
      maxPeople: (json['max_people'] as num).toInt(),
      roomId: (json['room_id'] as num).toInt(),
      roomName: json['room_name']?.toString() ?? '',
      isPopular: json['is_popular'] == true,
    );
  }

  // Tampilkan Silver, Gold, Platinum seperti desain.
  String get displayName {
    return name.replaceFirst(RegExp(r'^Paket\s+', caseSensitive: false), '');
  }

  String get formattedPrice {
    final digits = price.toString();

    final formatted = digits.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );

    return 'Rp$formatted';
  }

  String get formattedDuration => '$duration menit';

  String get feature {
    final plainText = description
        .replaceAll(RegExp(r'<[^>]*>'), ' ')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    return plainText.isNotEmpty ? plainText : shortDescription;
  }
}

// ============================================
// HASIL PERMINTAAN PAKET
// ============================================
class PackagesResult {
  final bool success;
  final String message;
  final List<PhotoPackage> packages;

  const PackagesResult({
    required this.success,
    required this.message,
    required this.packages,
  });
}

// ============================================
// SERVICE BOOKING
// ============================================
class BookingService {
  BookingService._();

  static const Duration _timeout = Duration(seconds: 15);

  // ==========================================
  // 1. AMBIL DAFTAR PAKET
  // GET /api/packages
  // ==========================================
  static Future<PackagesResult> getPackages() async {
    try {
      final response = await http
          .get(
            Uri.parse('${ApiConfig.baseUrl}/api/packages'),
            headers: {'Accept': 'application/json'},
          )
          .timeout(_timeout);

      final data = jsonDecode(response.body);

      if (data is! Map<String, dynamic>) {
        return const PackagesResult(
          success: false,
          message: 'Respons server tidak valid.',
          packages: [],
        );
      }

      if (response.statusCode != 200 || data['success'] != true) {
        return PackagesResult(
          success: false,
          message:
              data['message']?.toString() ?? 'Gagal mengambil daftar paket.',
          packages: const [],
        );
      }

      final rawPackages = data['packages'];

      if (rawPackages is! List) {
        return const PackagesResult(
          success: false,
          message: 'Format daftar paket tidak valid.',
          packages: [],
        );
      }

      final packages = rawPackages.map((item) {
        return PhotoPackage.fromJson(item as Map<String, dynamic>);
      }).toList();

      return PackagesResult(
        success: true,
        message:
            data['message']?.toString() ?? 'Daftar paket berhasil diambil.',
        packages: packages,
      );
    } catch (_) {
      return const PackagesResult(
        success: false,
        message:
            'Gagal terhubung ke Go API. '
            'Periksa koneksi dan server.',
        packages: [],
      );
    }
  }
}
