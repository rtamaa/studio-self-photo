import 'package:flutter_secure_storage/flutter_secure_storage.dart';

// ============================================
// PENYIMPANAN TOKEN LOGIN PELANGGAN
// ============================================
class SessionStorage {
  SessionStorage._();

  static const FlutterSecureStorage _storage =
  FlutterSecureStorage();

  static const String _tokenKey =
      'studio_self_photo_token';

  // Simpan token setelah login berhasil.
  static Future<void> saveToken(String token) async {
    await _storage.write(
      key: _tokenKey,
      value: token,
    );
  }

  // Baca token ketika aplikasi dibuka kembali.
  static Future<String?> getToken() async {
    return await _storage.read(
      key: _tokenKey,
    );
  }

  // Hapus token ketika pelanggan logout.
  static Future<void> clearToken() async {
    await _storage.delete(
      key: _tokenKey,
    );
  }
}