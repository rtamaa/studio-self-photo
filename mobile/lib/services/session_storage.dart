import 'package:flutter_secure_storage/flutter_secure_storage.dart';

// ============================================
// PENYIMPANAN JWT PELANGGAN STUDIO SELF-PHOTO
// ============================================

class SessionStorage {
  SessionStorage._();

  static const FlutterSecureStorage _storage =
  FlutterSecureStorage();

  // Key baru khusus JWT.
  // Tidak menggunakan token Sanctum yang lama.
  static const String _jwtTokenKey =
      'studio_self_photo_jwt_token';

  // Key lama ketika aplikasi memakai Sanctum.
  static const String _oldSanctumTokenKey =
      'studio_self_photo_token';

  // ==========================================
  // 1. SIMPAN JWT SETELAH LOGIN
  // ==========================================

  static Future<void> saveToken(String token) async {
    if (token.trim().isEmpty) {
      throw ArgumentError('JWT tidak boleh kosong.');
    }

    await _storage.write(
      key: _jwtTokenKey,
      value: token.trim(),
    );

    // Hapus token Sanctum lama setelah JWT tersimpan.
    await _storage.delete(
      key: _oldSanctumTokenKey,
    );
  }

  // ==========================================
  // 2. AMBIL JWT YANG TERSIMPAN
  // ==========================================

  static Future<String?> getToken() async {
    final token = await _storage.read(
      key: _jwtTokenKey,
    );

    if (token == null || token.trim().isEmpty) {
      return null;
    }

    return token.trim();
  }

  // ==========================================
  // 3. HAPUS TOKEN SAAT LOGOUT
  // ==========================================

  static Future<void> clearToken() async {
    await _storage.delete(key: _jwtTokenKey);

    // Bersihkan token Sanctum lama jika masih ada.
    await _storage.delete(
      key: _oldSanctumTokenKey,
    );
  }
}