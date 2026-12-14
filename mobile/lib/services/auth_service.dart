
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
// SERVICE AUTENTIKASI FLUTTER - LARAVEL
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
          'Accept': 'application/json',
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
          message: 'Respons server tidak valid.',
        );
      }

      final bool registerBerhasil =
          response.statusCode == 201 &&
              data['success'] == true;

      return AuthResult(
        success: registerBerhasil,
        message: data['message']?.toString() ??
            'Tidak ada pesan dari server.',
        userId: data['user_id'] is int
            ? data['user_id'] as int
            : null,
        user: data['user'] is Map<String, dynamic>
            ? data['user'] as Map<String, dynamic>
            : null,
      );
    } catch (_) {
      return const AuthResult(
        success: false,
        message:
        'Tidak dapat terhubung ke server Laravel. '
            'Periksa koneksi internet dan backend.',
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
          'Accept': 'application/json',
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
          message: 'Respons server tidak valid.',
        );
      }

      // Ambil token Sanctum dari respons Laravel.
      final session = data['session'];

      final bool loginBerhasil =
          response.statusCode == 200 &&
              data['success'] == true;

      final String? tokenLogin =
      session is Map<String, dynamic>
          ? session['token']?.toString()
          : null;

      // Login hanya dianggap berhasil apabila
      // token Laravel berhasil diterima.
      if (!loginBerhasil ||
          tokenLogin == null ||
          tokenLogin.isEmpty) {
        return AuthResult(
          success: false,
          message: data['message']?.toString() ??
              'Login gagal. Periksa email dan password.',
        );
      }

      // Simpan token Sanctum.
      await SessionStorage.saveToken(tokenLogin);

      return AuthResult(
        success: true,
        message: data['message']?.toString() ??
            'Login berhasil.',
        userId: data['user'] is Map<String, dynamic> &&
            data['user']['id'] is int
            ? data['user']['id'] as int
            : null,
        user: data['user'] is Map<String, dynamic>
            ? data['user'] as Map<String, dynamic>
            : null,
        token: tokenLogin,
      );
    } catch (_) {
      return const AuthResult(
        success: false,
        message:
        'Tidak dapat terhubung ke server Laravel. '
            'Periksa koneksi internet dan backend.',
      );
    }
  }

  // ==========================================
  // 3. PERIKSA SESI LOGIN
  // GET /api/me
  // ==========================================

  static Future<AuthResult> checkSession() async {
    try {
      final token = await SessionStorage.getToken();

      if (token == null || token.trim().isEmpty) {
        return const AuthResult(
          success: false,
          message: 'Belum ada sesi login.',
        );
      }

      final response = await http
          .get(
        Uri.parse(ApiConfig.me),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      )
          .timeout(_timeout);

      // Token tidak berlaku.
      if (response.statusCode == 401) {
        await SessionStorage.clearToken();

        return const AuthResult(
          success: false,
          message:
          'Sesi login sudah berakhir. '
              'Silakan login kembali.',
        );
      }

      final data = jsonDecode(response.body);

      if (data is! Map<String, dynamic>) {
        return const AuthResult(
          success: false,
          message: 'Respons server tidak valid.',
        );
      }

      // Laravel /api/me mengembalikan user
      // langsung, bukan di dalam field "user".
      if (response.statusCode == 200 &&
          data['id'] != null &&
          data['email'] != null) {
        return AuthResult(
          success: true,
          message: 'Sesi login masih aktif.',
          userId: data['id'] is int
              ? data['id'] as int
              : null,
          user: data,
          token: token,
        );
      }

      return AuthResult(
        success: false,
        message: data['message']?.toString() ??
            'Gagal memeriksa sesi login.',
      );
    } catch (_) {
      // Jangan menghapus token apabila server
      // sedang bermasalah.
      return const AuthResult(
        success: false,
        message:
        'Gagal memeriksa sesi login. '
            'Periksa koneksi ke server Laravel.',
      );
    }
  }

  // ==========================================
  // 4. UPDATE PROFIL PELANGGAN
  // PUT /api/me
  // ==========================================

  static Future<AuthResult> updateProfile({
    required String fullName,
    required String email,
    required String whatsapp,
  }) async {
    try {
      final token = await SessionStorage.getToken();

      if (token == null || token.isEmpty) {
        return const AuthResult(
          success: false,
          message:
          'Sesi login tidak ditemukan. '
              'Silakan login kembali.',
        );
      }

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

      if (response.statusCode == 401) {
        await SessionStorage.clearToken();

        return const AuthResult(
          success: false,
          message:
          'Sesi login sudah berakhir. '
              'Silakan login kembali.',
        );
      }

      final data = jsonDecode(response.body);

      if (data is! Map<String, dynamic>) {
        return const AuthResult(
          success: false,
          message: 'Respons server tidak valid.',
        );
      }

      final bool updateBerhasil =
          response.statusCode == 200 &&
              data['success'] == true;

      return AuthResult(
        success: updateBerhasil,
        message: data['message']?.toString() ??
            'Tidak ada pesan dari server.',
        userId: data['user'] is Map<String, dynamic> &&
            data['user']['id'] is int
            ? data['user']['id'] as int
            : null,
        user: data['user'] is Map<String, dynamic>
            ? data['user'] as Map<String, dynamic>
            : null,
        token: token,
      );
    } catch (_) {
      return const AuthResult(
        success: false,
        message:
        'Gagal menghubungi server Laravel. '
            'Periksa koneksi internet dan backend.',
      );
    }
  }

  // ==========================================
  // 5. LOGOUT PELANGGAN
  // POST /api/logout
  // ==========================================

  static Future<AuthResult> logout() async {
    try {
      final token = await SessionStorage.getToken();

      if (token == null || token.isEmpty) {
        return const AuthResult(
          success: false,
          message: 'Tidak ada sesi login yang aktif.',
        );
      }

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

      // Token sudah tidak aktif.
      if (response.statusCode == 401) {
        await SessionStorage.clearToken();

        return const AuthResult(
          success: true,
          message:
          'Sesi login sudah berakhir. '
              'Silakan login kembali.',
        );
      }

      final data = jsonDecode(response.body);

      if (data is! Map<String, dynamic>) {
        return const AuthResult(
          success: false,
          message: 'Respons logout dari server tidak valid.',
        );
      }

      if (response.statusCode == 200 &&
          data['success'] == true) {
        await SessionStorage.clearToken();

        return AuthResult(
          success: true,
          message: data['message']?.toString() ??
              'Logout berhasil.',
        );
      }

      return AuthResult(
        success: false,
        message: data['message']?.toString() ??
            'Logout gagal diproses.',
      );
    } catch (_) {
      // Token tetap disimpan saat server gagal,
      // sehingga logout dapat dicoba kembali.
      return const AuthResult(
        success: false,
        message:
        'Gagal menghubungi server Laravel. '
            'Silakan coba logout kembali.',
      );
    }
  }

  // ==========================================
  // 6. GANTI PASSWORD PELANGGAN
  // PUT /api/me/password
  // ==========================================

  static Future<AuthResult> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final token = await SessionStorage.getToken();

      if (token == null || token.isEmpty) {
        return const AuthResult(
          success: false,
          message:
          'Sesi login tidak ditemukan. '
              'Silakan login kembali.',
        );
      }

      // Validasi password.
      if (currentPassword.isEmpty || newPassword.isEmpty) {
        return const AuthResult(
          success: false,
          message:
          'Password saat ini dan password baru wajib diisi.',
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
          message:
          'Password baru harus berbeda dari password lama.',
        );
      }

      // Kirim ke Laravel.
      final response = await http
          .put(
        Uri.parse(ApiConfig.changePassword),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'current_password': currentPassword,
          'password': newPassword,
          'password_confirmation': newPassword,
        }),
      )
          .timeout(_timeout);

      if (response.statusCode == 401) {
        await SessionStorage.clearToken();

        return const AuthResult(
          success: false,
          message:
          'Sesi login sudah berakhir. '
              'Silakan login kembali.',
        );
      }

      final data = jsonDecode(response.body);

      if (data is! Map<String, dynamic>) {
        return const AuthResult(
          success: false,
          message: 'Respons server tidak valid.',
        );
      }

      if (response.statusCode == 200 &&
          data['success'] == true) {
        // Laravel saat ini tidak otomatis
        // menghapus token setelah ganti password.
        return AuthResult(
          success: true,
          message: data['message']?.toString() ??
              'Password berhasil diganti.',
          token: token,
        );
      }

      return AuthResult(
        success: false,
        message: data['message']?.toString() ??
            'Gagal mengganti password.',
      );
    } catch (_) {
      return const AuthResult(
        success: false,
        message:
        'Gagal menghubungi server Laravel. '
            'Periksa koneksi dan coba kembali.',
      );
    }
  }
}