import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../services/auth_service.dart';
import 'register_screen.dart';
import '../home/customer_home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _hidePassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // =========================================
  // LOGIN MENGGUNAKAN GO REST API
  // =========================================
  Future<void> _login() async {
    if (_isLoading) return;

    // Validasi input.
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Tutup keyboard.
    FocusScope.of(context).unfocus();

    setState(() {
      _isLoading = true;
    });

    try {
      // Kirim email dan password ke backend Go Docker.
      final result = await AuthService.login(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      if (!mounted) return;

      if (result.success) {
        // =====================================
        // AMBIL NAMA DARI DATA HASIL LOGIN
        // =====================================
        final dynamic userData = result.user;

        String? fullName;

        if (userData is Map) {
          fullName = userData['full_name']?.toString();
        }

        // =====================================
        // TAMPILKAN PESAN LOGIN BERHASIL
        // =====================================
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Login berhasil! Selamat datang kembali.',
            ),
            backgroundColor: Colors.green,
          ),
        );

        // =====================================
        // KIRIM NAMA PELANGGAN KE HOME
        // =====================================
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) => CustomerHomeScreen(
              fullName: fullName,
            ),
          ),
              (route) => false,
        );
      } else {
        // Login gagal, misalnya email/password salah.
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.message),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      // Jika server tidak dapat dihubungi.
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Gagal terhubung ke server. '
                'Periksa koneksi dan coba lagi.',
          ),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // =========================================
  // DESAIN INPUT
  // =========================================
  InputDecoration _inputStyle(
      String hint, {
        Widget? suffixIcon,
      }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        fontSize: 13,
        color: AppColors.gray,
      ),
      filled: true,
      fillColor: AppColors.white,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 15,
      ),
      suffixIcon: suffixIcon,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(
          color: AppColors.primary,
          width: 1.5,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(
          color: Colors.red,
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(
          color: Colors.red,
          width: 1.5,
        ),
      ),
    );
  }

  // =========================================
  // NAVIGASI KE REGISTRASI
  // =========================================
  void _goToRegister() {
    if (_isLoading) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => const RegisterScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,

      // =========================================
      // HEADER PUTIH
      // =========================================
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: IconButton(
            onPressed: _isLoading
                ? null
                : () => Navigator.pop(context),
            style: IconButton.styleFrom(
              backgroundColor: AppColors.lightPink,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            icon: const Icon(
              Icons.arrow_back,
              color: AppColors.black,
            ),
          ),
        ),
        title: const Text(
          'Login',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.black,
          ),
        ),
        centerTitle: false,
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 22),
            child: Icon(
              Icons.camera_alt_outlined,
              color: AppColors.black,
            ),
          ),
        ],
      ),

      // =========================================
      // BACKGROUND PINK MUDA FULL AREA
      // =========================================
      body: SafeArea(
        child: Container(
          width: double.infinity,
          height: double.infinity,
          color: AppColors.lightPink,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              20,
              44,
              20,
              36,
            ),
            keyboardDismissBehavior:
            ScrollViewKeyboardDismissBehavior.onDrag,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ===================================
                  // IKON KAMERA
                  // ===================================
                  const Icon(
                    Icons.camera_alt_outlined,
                    color: AppColors.primary,
                    size: 30,
                  ),

                  const SizedBox(height: 36),

                  // ===================================
                  // JUDUL LOGIN
                  // ===================================
                  const Text(
                    'STUDIO SELF-PHOTO',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    'Hai, selamat datang!',
                    style: TextStyle(
                      color: AppColors.black,
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    'Masuk untuk booking dan mengakses '
                        'profil serta riwayat pribadimu.',
                    style: TextStyle(
                      color: AppColors.gray,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),

                  const SizedBox(height: 28),

                  // ===================================
                  // INPUT EMAIL
                  // ===================================
                  const Text(
                    'Email',
                    style: TextStyle(
                      color: AppColors.black,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),

                  const SizedBox(height: 7),

                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    enabled: !_isLoading,
                    decoration: _inputStyle(
                      'Masukkan email kamu',
                    ),
                    validator: (value) {
                      if (value == null ||
                          value.trim().isEmpty) {
                        return 'Email wajib diisi';
                      }

                      if (!RegExp(
                        r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                      ).hasMatch(value.trim())) {
                        return 'Format email tidak valid';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 20),

                  // ===================================
                  // INPUT PASSWORD
                  // ===================================
                  const Text(
                    'Password',
                    style: TextStyle(
                      color: AppColors.black,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),

                  const SizedBox(height: 7),

                  TextFormField(
                    controller: _passwordController,
                    obscureText: _hidePassword,
                    textInputAction: TextInputAction.done,
                    enabled: !_isLoading,
                    onFieldSubmitted: (_) => _login(),
                    decoration: _inputStyle(
                      'Masukkan password',
                      suffixIcon: IconButton(
                        onPressed: _isLoading
                            ? null
                            : () {
                          setState(() {
                            _hidePassword = !_hidePassword;
                          });
                        },
                        icon: Icon(
                          _hidePassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: AppColors.gray,
                        ),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Password wajib diisi';
                      }

                      if (value.length < 8) {
                        return 'Password minimal 8 karakter';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 20),

                  // ===================================
                  // TOMBOL LOGIN
                  // ===================================
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      onPressed: _isLoading ? null : _login,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor:
                          AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                      )
                          : const Text(
                        'Login',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  // ===================================
                  // NAVIGASI KE REGISTRASI
                  // ===================================
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Belum punya akun? ',
                        style: TextStyle(
                          color: AppColors.gray,
                          fontSize: 12,
                        ),
                      ),
                      GestureDetector(
                        onTap: _goToRegister,
                        child: const Text(
                          'Registrasi',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 40),

                  // ===================================
                  // INFORMASI TAMBAHAN
                  // ===================================
                  const Icon(
                    Icons.auto_awesome_outlined,
                    color: AppColors.primary,
                    size: 24,
                  ),

                  const SizedBox(height: 10),

                  const Text(
                    'Satu akun, banyak momen seru.',
                    style: TextStyle(
                      color: AppColors.black,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    'Simpan detail booking dan bagikan '
                        'pengalaman fotomu di sini.',
                    style: TextStyle(
                      color: AppColors.gray,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}