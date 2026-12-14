
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_config.dart';

// ============================================
// MODEL DATA PAKET DARI LARAVEL API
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

  // Mengubah angka Laravel, baik int, double, maupun String.
  static int _toInt(dynamic value) {
    if (value is num) {
      return value.toInt();
    }

    if (value is String) {
      return num.tryParse(value.trim())?.toInt() ?? 0;
    }

    return 0;
  }

  // Mendukung boolean dan nilai 0/1 dari Laravel.
  static bool _toBool(dynamic value) {
    if (value is bool) {
      return value;
    }

    if (value is num) {
      return value != 0;
    }

    if (value is String) {
      final text = value.trim().toLowerCase();
      return text == 'true' || text == '1';
    }

    return false;
  }

  factory PhotoPackage.fromJson(Map<String, dynamic> json) {
    final room = json['room'];

    String roomName = json['room_name']?.toString() ?? '';

    // Jika Laravel mengirim relasi room, gunakan nama dari relasi.
    if (roomName.isEmpty && room is Map) {
      roomName = room['name']?.toString() ?? '';
    }

    return PhotoPackage(
      id: _toInt(json['id']),
      name: json['name']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      shortDescription: json['short_description']?.toString() ?? '',
      duration: _toInt(json['duration']),
      price: _toInt(json['price']),
      maxPeople: _toInt(json['max_people']),
      roomId: _toInt(json['room_id']),
      roomName: roomName,
      isPopular: _toBool(json['is_popular']),
    );
  }

  // Tampilkan Silver, Gold, Platinum seperti desain.
  String get displayName {
    return name.replaceFirst(
      RegExp(r'^Paket\s+', caseSensitive: false),
      '',
    );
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
// SERVICE BOOKING - LARAVEL API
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
        headers: {
          'Accept': 'application/json',
        },
      )
          .timeout(_timeout);

      final decoded = jsonDecode(response.body);

      if (decoded is! Map<String, dynamic>) {
        return const PackagesResult(
          success: false,
          message: 'Respons server tidak valid.',
          packages: [],
        );
      }

      if (response.statusCode != 200) {
        return PackagesResult(
          success: false,
          message: decoded['message']?.toString() ??
              'Gagal mengambil daftar paket.',
          packages: const [],
        );
      }

      // Laravel: { "message": "...", "data": [...] }
      // Dukungan format lama untuk kompatibilitas sementara.
      final rawPackages = decoded['data'] ?? decoded['packages'];

      if (rawPackages is! List) {
        return const PackagesResult(
          success: false,
          message: 'Format daftar paket tidak valid.',
          packages: [],
        );
      }

      if (decoded['success'] == false) {
        return PackagesResult(
          success: false,
          message: decoded['message']?.toString() ??
              'Gagal mengambil daftar paket.',
          packages: const [],
        );
      }

      final packages = rawPackages.map((item) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException('Format data paket tidak valid.');
        }

        return PhotoPackage.fromJson(item);
      }).toList();

      return PackagesResult(
        success: true,
        message: decoded['message']?.toString() ??
            'Daftar paket berhasil diambil.',
        packages: packages,
      );
    } on FormatException {
      return const PackagesResult(
        success: false,
        message: 'Format data paket dari Laravel tidak valid.',
        packages: [],
      );
    } catch (_) {
      return const PackagesResult(
        success: false,
        message:
        'Gagal terhubung ke server Laravel. '
            'Periksa koneksi internet atau server.',
        packages: [],
      );
    }
  }
}