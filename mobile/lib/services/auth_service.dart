import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'session_storage.dart';

// ============================================
// HASIL PERMINTAAN API
// ============================================
class AuthResult {
  final bool success;
  final String message;
  final int? userId;
  final Map<String, dynamic>? user;
  final String? token;

  const AuthResult({
    required this.success,
    required this.message,
    this.userId,
    this.user,
    this.token,
  });
}

// ============================================
// SERVICE AUTENTIKASI FLUTTER
// ============================================
class AuthService {
  AuthService._();

  static const Duration _timeout = Duration(seconds: 15);

  // ==========================================
  // 1. REGISTRASI PELANGGAN
  // POST /api/register
  // ==========================================
  static Future<AuthResult> register({
    required String fullName,
    required String email,
    required String whatsapp,
    required String password,
  }) async {
    try {
      final response = await http
          .post(
        Uri.parse(ApiConfig.register),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'full_name': fullName.trim(),
          'email': email.trim().toLowerCase(),
          'whatsapp': whatsapp.trim(),
          'password': password,
        }),
      )
          .timeout(_timeout);

      final data = jsonDecode(response.body);

      if (data is! Map<String, dynamic>) {
        return const AuthResult(
          success: false,
          message: 'Respons server tidak valid',
        );
      }

      return AuthResult(
        success: response.statusCode == 201 &&
            data['success'] == true,
        message: data['message']?.toString() ??
            'Tidak ada pesan dari server',
        userId: data['user_id'] is int
            ? data['user_id'] as int
            : null,
      );
    } catch (_) {
      return const AuthResult(
        success: false,
        message:
        'Tidak dapat terhubung ke server. '
            'Periksa koneksi dan backend Go.',
      );
    }
  }

  // ==========================================
  // 2. LOGIN PELANGGAN
  // POST /api/login
  // ==========================================
  static Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await http
          .post(
        Uri.parse(ApiConfig.login),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'email': email.trim().toLowerCase(),
          'password': password,
        }),
      )
          .timeout(_timeout);

      final data = jsonDecode(response.body);

      if (data is! Map<String, dynamic>) {
        return const AuthResult(
          success: false,
          message: 'Respons server tidak valid',
        );
      }

      // ======================================
      // AMBIL TOKEN DARI RESPONS GO API
      // ======================================
      final session = data['session'];

      final bool loginBerhasil =
          response.statusCode == 200 &&
              data['success'] == true;

      final String? tokenLogin =
      session is Map<String, dynamic>
          ? session['token']?.toString()
          : null;

      // ======================================
      // SIMPAN TOKEN SETELAH LOGIN BERHASIL
      // ======================================
      if (loginBerhasil &&
          tokenLogin != null &&
          tokenLogin.isNotEmpty) {
        await SessionStorage.saveToken(tokenLogin);
      }

      // ======================================
      // KEMBALIKAN HASIL LOGIN
      // ======================================
      return AuthResult(
        success: loginBerhasil,
        message: data['message']?.toString() ??
            'Tidak ada pesan dari server',
        user: data['user'] is Map<String, dynamic>
            ? data['user'] as Map<String, dynamic>
            : null,
        token: tokenLogin,
      );
    } catch (_) {
      return const AuthResult(
        success: false,
        message:
        'Tidak dapat terhubung ke server. '
            'Periksa koneksi dan backend Go.',
      );
    }
  }

  // ==========================================
  // 3. PERIKSA SESI LOGIN TERSIMPAN
  // GET /api/me
  // ==========================================
  static Future<AuthResult> checkSession() async {
    try {
      final token = await SessionStorage.getToken();

      if (token == null || token.isEmpty) {
        return const AuthResult(
          success: false,
          message: 'Belum ada sesi login',
        );
      }

      // ======================================
      // VALIDASI TOKEN MELALUI GO API
      // ======================================
      final response = await http
          .get(
        Uri.parse(ApiConfig.me),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      )
          .timeout(_timeout);

      final data = jsonDecode(response.body);

      if (data is! Map<String, dynamic>) {
        return const AuthResult(
          success: false,
          message: 'Respons server tidak valid',
        );
      }

      // ======================================
      // SESI MASIH AKTIF
      // ======================================
      if (response.statusCode == 200 &&
          data['success'] == true &&
          data['user'] is Map<String, dynamic>) {
        return AuthResult(
          success: true,
          message: 'Sesi login masih aktif',
          user: data['user'] as Map<String, dynamic>,
          token: token,
        );
      }

      // ======================================
      // TOKEN SUDAH TIDAK BERLAKU
      // ======================================
      if (response.statusCode == 401) {
        await SessionStorage.clearToken();
      }

      return AuthResult(
        success: false,
        message: data['message']?.toString() ??
            'Sesi login tidak valid',
      );
    } catch (_) {
      // Token tidak dihapus ketika server bermasalah.
      return const AuthResult(
        success: false,
        message: 'Gagal memeriksa sesi login',
      );
    }
  }

  // ==========================================
  // 4. UPDATE PROFIL PELANGGAN
  // PUT /api/me
  //
  // Flutter -> Go API -> MariaDB
  // ==========================================
  static Future<AuthResult> updateProfile({
    required String fullName,
    required String email,
    required String whatsapp,
  }) async {
    try {
      // ======================================
      // AMBIL TOKEN LOGIN
      // ======================================
      final token = await SessionStorage.getToken();

      if (token == null || token.isEmpty) {
        return const AuthResult(
          success: false,
          message:
          'Sesi login tidak ditemukan. '
              'Silakan login kembali.',
        );
      }

      // ======================================
      // KIRIM DATA UPDATE KE GO API
      // ======================================
      final response = await http
          .put(
        Uri.parse(ApiConfig.me),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'full_name': fullName.trim(),
          'email': email.trim().toLowerCase(),
          'whatsapp': whatsapp.trim(),
        }),
      )
          .timeout(_timeout);

      // ======================================
      // BACA RESPONS SERVER
      // ======================================
      final data = jsonDecode(response.body);

      if (data is! Map<String, dynamic>) {
        return const AuthResult(
          success: false,
          message: 'Respons server tidak valid',
        );
      }

      // ======================================
      // SESI TIDAK VALID
      // ======================================
      if (response.statusCode == 401) {
        await SessionStorage.clearToken();

        return AuthResult(
          success: false,
          message: data['message']?.toString() ??
              'Sesi login sudah berakhir. '
                  'Silakan login kembali.',
        );
      }

      // ======================================
      // PERIKSA HASIL UPDATE PROFIL
      // ======================================
      final bool updateBerhasil =
          response.statusCode == 200 &&
              data['success'] == true;

      // ======================================
      // KEMBALIKAN DATA TERBARU
      // ======================================
      return AuthResult(
        success: updateBerhasil,
        message: data['message']?.toString() ??
            'Tidak ada pesan dari server',
        user: data['user'] is Map<String, dynamic>
            ? data['user'] as Map<String, dynamic>
            : null,
        token: token,
      );
    } catch (_) {
      return const AuthResult(
        success: false,
        message:
        'Gagal menghubungi Go API. '
            'Periksa koneksi internet dan backend.',
      );
    }
  }

  // ==========================================
  // 5. LOGOUT PELANGGAN
  // POST /api/logout
  //
  // Flutter -> Go API -> user_sessions
  // ==========================================
  static Future<AuthResult> logout() async {
    try {
      // ======================================
      // AMBIL TOKEN LOGIN YANG TERSIMPAN
      // ======================================
      final token = await SessionStorage.getToken();

      if (token == null || token.isEmpty) {
        return const AuthResult(
          success: false,
          message: 'Tidak ada sesi login yang aktif.',
        );
      }

      // ======================================
      // KIRIM PERMINTAAN LOGOUT KE GO API
      // ======================================
      final response = await http
          .post(
        Uri.parse(ApiConfig.logout),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      )
          .timeout(_timeout);

      // ======================================
      // BACA RESPONS DARI SERVER
      // ======================================
      final data = jsonDecode(response.body);

      if (data is! Map<String, dynamic>) {
        return const AuthResult(
          success: false,
          message: 'Respons logout dari server tidak valid.',
        );
      }

      // ======================================
      // LOGOUT BERHASIL
      // ======================================
      if (response.statusCode == 200 &&
          data['success'] == true) {
        await SessionStorage.clearToken();

        return AuthResult(
          success: true,
          message: data['message']?.toString() ??
              'Logout berhasil.',
        );
      }

      // ======================================
      // TOKEN SUDAH TIDAK BERLAKU
      // ======================================
      if (response.statusCode == 401) {
        await SessionStorage.clearToken();

        return const AuthResult(
          success: true,
          message:
          'Sesi login sudah berakhir. '
              'Silakan login kembali.',
        );
      }

      // ======================================
      // LOGOUT GAGAL DI SERVER
      // ======================================
      return AuthResult(
        success: false,
        message: data['message']?.toString() ??
            'Logout gagal diproses.',
      );
    } catch (_) {
      // Jika server tidak dapat dihubungi,
      // token tetap disimpan agar logout
      // bisa dicoba kembali.
      return const AuthResult(
        success: false,
        message:
        'Gagal menghubungi server. '
            'Silakan coba logout kembali.',
      );
    }
  }

  // ==========================================
  // 6. GANTI PASSWORD PELANGGAN
  // PUT /api/password
  //
  // Flutter -> Go API -> MariaDB
  // ==========================================
  static Future<AuthResult> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      // ======================================
      // AMBIL TOKEN LOGIN
      // ======================================
      final token = await SessionStorage.getToken();

      if (token == null || token.isEmpty) {
        return const AuthResult(
          success: false,
          message:
          'Sesi login tidak ditemukan. '
              'Silakan login kembali.',
        );
      }

      // ======================================
      // VALIDASI AWAL
      // ======================================
      if (currentPassword.isEmpty || newPassword.isEmpty) {
        return const AuthResult(
          success: false,
          message: 'Password saat ini dan password baru wajib diisi.',
        );
      }

      if (newPassword.runes.length < 8) {
        return const AuthResult(
          success: false,
          message: 'Password baru minimal 8 karakter.',
        );
      }

      if (utf8.encode(newPassword).length > 72) {
        return const AuthResult(
          success: false,
          message: 'Password baru maksimal 72 byte.',
        );
      }

      if (currentPassword == newPassword) {
        return const AuthResult(
          success: false,
          message: 'Password baru harus berbeda dari password lama.',
        );
      }

      // ======================================
      // KIRIM PASSWORD KE GO API
      // ======================================
      final response = await http
          .put(
        Uri.parse('${ApiConfig.baseUrl}/api/password'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'current_password': currentPassword,
          'new_password': newPassword,
        }),
      )
          .timeout(_timeout);

      // ======================================
      // BACA RESPONS GO API
      // ======================================
      final data = jsonDecode(response.body);

      if (data is! Map<String, dynamic>) {
        return const AuthResult(
          success: false,
          message: 'Respons server tidak valid.',
        );
      }

      // ======================================
      // SESI LOGIN SUDAH TIDAK VALID
      // ======================================
      if (response.statusCode == 401) {
        await SessionStorage.clearToken();

        return AuthResult(
          success: false,
          message: data['message']?.toString() ??
              'Sesi login sudah berakhir. '
                  'Silakan login kembali.',
        );
      }

      // ======================================
      // GANTI PASSWORD BERHASIL
      // ======================================
      if (response.statusCode == 200 &&
          data['success'] == true) {
        // Backend sudah mencabut sesi akun.
        // Hapus token lokal supaya wajib login lagi.
        await SessionStorage.clearToken();

        return AuthResult(
          success: true,
          message: data['message']?.toString() ??
              'Password berhasil diganti. '
                  'Silakan login kembali.',
        );
      }

      // ======================================
      // GANTI PASSWORD GAGAL
      // ======================================
      return AuthResult(
        success: false,
        message: data['message']?.toString() ??
            'Gagal mengganti password.',
      );
    } catch (_) {
      // Jangan menghapus token jika server
      // tidak dapat dihubungi.
      return const AuthResult(
        success: false,
        message:
        'Gagal menghubungi Go API. '
            'Periksa koneksi dan coba kembali.',
      );
    }
  }
}