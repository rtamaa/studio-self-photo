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
// SERVICE AUTENTIKASI FLUTTER - LARAVEL JWT
// ============================================

class AuthService {
  AuthService._();

  static const Duration _timeout = Duration(seconds: 15);

  // ==========================================
  // HELPER - MEMBACA RESPONS JSON
  // ==========================================

  static Map<String, dynamic>? _decodeResponse(
      http.Response response,
      ) {
    try {
      final decoded = jsonDecode(response.body);

      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (_) {
      // Respons bukan JSON yang valid.
    }

    return null;
  }

  // ==========================================
  // HELPER - MEMBACA DATA USER
  // ==========================================

  static Map<String, dynamic>? _readUser(
      Map<String, dynamic> data,
      ) {
    final rawUser = data['user'];

    if (rawUser is Map<String, dynamic>) {
      return rawUser;
    }

    return null;
  }

  // ==========================================
  // HELPER - MEMBACA USER ID
  // ==========================================

  static int? _readUserId(dynamic value) {
    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.toInt();
    }

    if (value is String) {
      return int.tryParse(value);
    }

    return null;
  }

  // ==========================================
  // 1. REGISTRASI PELANGGAN
  // POST /api/register
  //
  // Registrasi masih menggunakan endpoint
  // publik Laravel yang sudah tersedia.
  //
  // Token Sanctum dari endpoint registrasi
  // tidak disimpan oleh Flutter.
  // Pelanggan login menggunakan JWT setelah
  // registrasi berhasil.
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

      final data = _decodeResponse(response);

      if (data == null) {
        return const AuthResult(
          success: false,
          message: 'Respons server tidak valid.',
        );
      }

      final registerBerhasil =
          response.statusCode == 201 &&
              data['success'] == true;

      final user = _readUser(data);

      return AuthResult(
        success: registerBerhasil,
        message: data['message']?.toString() ??
            'Tidak ada pesan dari server.',
        userId: _readUserId(data['user_id']) ??
            _readUserId(user?['id']),
        user: user,
      );
    } catch (_) {
      return const AuthResult(
        success: false,
        message: 'Tidak dapat terhubung ke server Laravel. '
            'Periksa koneksi internet dan backend.',
      );
    }
  }

  // ==========================================
  // 2. LOGIN PELANGGAN MENGGUNAKAN JWT
  // POST /api/jwt/login
  //
  // Laravel mengembalikan:
  //
  // {
  //   "success": true,
  //   "user": {...},
  //   "session": {
  //     "token": "...",
  //     "token_type": "Bearer",
  //     "expires_in": 3600
  //   }
  // }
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

      final data = _decodeResponse(response);

      if (data == null) {
        return const AuthResult(
          success: false,
          message: 'Respons login dari server tidak valid.',
        );
      }

      final loginBerhasil =
          response.statusCode == 200 &&
              data['success'] == true;

      // Ambil token JWT dari respons Laravel.
      final session = data['session'];

      final String? tokenLogin =
      session is Map<String, dynamic>
          ? session['token']?.toString().trim()
          : null;

      if (!loginBerhasil ||
          tokenLogin == null ||
          tokenLogin.isEmpty) {
        return AuthResult(
          success: false,
          message: data['message']?.toString() ??
              'Login gagal. Periksa email dan password.',
        );
      }

      // Pastikan token memiliki struktur JWT.
      // Validasi keaslian token tetap dilakukan
      // oleh Laravel pada setiap request.
      if (tokenLogin.split('.').length != 3) {
        return const AuthResult(
          success: false,
          message: 'Format JWT dari server tidak valid.',
        );
      }

      // Simpan JWT ke Flutter Secure Storage.
      await SessionStorage.saveToken(tokenLogin);

      final user = _readUser(data);

      return AuthResult(
        success: true,
        message: data['message']?.toString() ??
            'Login JWT berhasil.',
        userId: _readUserId(user?['id']),
        user: user,
        token: tokenLogin,
      );
    } catch (_) {
      return const AuthResult(
        success: false,
        message: 'Tidak dapat menyelesaikan login JWT. '
            'Periksa koneksi server dan penyimpanan sesi.',
      );
    }
  }

  // ==========================================
  // 3. PERIKSA SESI JWT
  // GET /api/jwt/me
  // ==========================================

  static Future<AuthResult> checkSession() async {
    try {
      final token = await SessionStorage.getToken();

      if (token == null || token.trim().isEmpty) {
        return const AuthResult(
          success: false,
          message: 'Belum ada sesi login JWT.',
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

      // Token JWT kedaluwarsa, ditolak,
      // atau sudah dibatalkan melalui logout.
      if (response.statusCode == 401) {
        await SessionStorage.clearToken();

        return const AuthResult(
          success: false,
          message: 'Sesi JWT sudah berakhir. '
              'Silakan login kembali.',
        );
      }

      final data = _decodeResponse(response);

      if (data == null) {
        return const AuthResult(
          success: false,
          message: 'Respons server tidak valid.',
        );
      }

      // Endpoint /api/jwt/me mengembalikan
      // data profil secara langsung.
      if (response.statusCode == 200 &&
          data['id'] != null &&
          data['email'] != null) {
        return AuthResult(
          success: true,
          message: 'Sesi JWT masih aktif.',
          userId: _readUserId(data['id']),
          user: data,
          token: token,
        );
      }

      return AuthResult(
        success: false,
        message: data['message']?.toString() ??
            'Gagal memeriksa sesi JWT.',
      );
    } catch (_) {
      // Jangan menghapus token jika server
      // sedang tidak dapat dihubungi.
      return const AuthResult(
        success: false,
        message: 'Gagal memeriksa sesi JWT. '
            'Periksa koneksi ke server Laravel.',
      );
    }
  }

  // ==========================================
  // 4. UPDATE PROFIL PELANGGAN
  // PUT /api/jwt/me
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
          message: 'Sesi JWT tidak ditemukan. '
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
          message: 'Sesi JWT sudah berakhir. '
              'Silakan login kembali.',
        );
      }

      final data = _decodeResponse(response);

      if (data == null) {
        return const AuthResult(
          success: false,
          message: 'Respons server tidak valid.',
        );
      }

      final updateBerhasil =
          response.statusCode == 200 &&
              data['success'] == true;

      final user = _readUser(data);

      return AuthResult(
        success: updateBerhasil,
        message: data['message']?.toString() ??
            'Tidak ada pesan dari server.',
        userId: _readUserId(user?['id']),
        user: user,
        token: token,
      );
    } catch (_) {
      return const AuthResult(
        success: false,
        message: 'Gagal menghubungi server Laravel. '
            'Periksa koneksi internet dan backend.',
      );
    }
  }

  // ==========================================
  // 5. LOGOUT PELANGGAN MENGGUNAKAN JWT
  // POST /api/jwt/logout
  // ==========================================

  static Future<AuthResult> logout() async {
    try {
      final token = await SessionStorage.getToken();

      if (token == null || token.isEmpty) {
        // Bersihkan penyimpanan jika tidak ada
        // token login yang aktif.
        await SessionStorage.clearToken();

        return const AuthResult(
          success: true,
          message: 'Tidak ada sesi JWT yang aktif.',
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

      // JWT sudah kedaluwarsa atau tidak berlaku.
      if (response.statusCode == 401) {
        await SessionStorage.clearToken();

        return const AuthResult(
          success: true,
          message: 'Sesi JWT sudah berakhir.',
        );
      }

      final data = _decodeResponse(response);

      if (data == null) {
        return const AuthResult(
          success: false,
          message: 'Respons logout dari server tidak valid.',
        );
      }

      if (response.statusCode == 200 &&
          data['success'] == true) {
        // Laravel telah menginvalidasi JWT.
        // Hapus token dari penyimpanan Flutter.
        await SessionStorage.clearToken();

        return AuthResult(
          success: true,
          message: data['message']?.toString() ??
              'Logout JWT berhasil.',
        );
      }

      return AuthResult(
        success: false,
        message: data['message']?.toString() ??
            'Logout JWT gagal diproses.',
      );
    } catch (_) {
      // Token tetap disimpan jika logout server
      // gagal karena masalah koneksi.
      return const AuthResult(
        success: false,
        message: 'Gagal menghubungi server Laravel. '
            'Silakan coba logout kembali.',
      );
    }
  }

  // ==========================================
  // 6. GANTI PASSWORD PELANGGAN
  // PUT /api/jwt/me/password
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
          message: 'Sesi JWT tidak ditemukan. '
              'Silakan login kembali.',
        );
      }

      // Validasi password di Flutter.
      if (currentPassword.isEmpty ||
          newPassword.isEmpty) {
        return const AuthResult(
          success: false,
          message: 'Password saat ini dan password '
              'baru wajib diisi.',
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
          message: 'Password baru harus berbeda '
              'dari password lama.',
        );
      }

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
          message: 'Sesi JWT sudah berakhir. '
              'Silakan login kembali.',
        );
      }

      final data = _decodeResponse(response);

      if (data == null) {
        return const AuthResult(
          success: false,
          message: 'Respons server tidak valid.',
        );
      }

      if (response.statusCode == 200 &&
          data['success'] == true) {
        // Token tidak otomatis diganti oleh
        // endpoint perubahan password saat ini.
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
        message: 'Gagal menghubungi server Laravel. '
            'Periksa koneksi dan coba kembali.',
      );
    }
  }
}