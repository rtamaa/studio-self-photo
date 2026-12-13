import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../services/auth_service.dart';
import '../../widgets/customer_bottom_navigation.dart';

import '../auth/login_screen.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState
    extends State<ChangePasswordScreen> {

  // =========================================
  // TEXT CONTROLLER
  // =========================================
  final TextEditingController _currentPasswordController =
  TextEditingController();

  final TextEditingController _newPasswordController =
  TextEditingController();

  final TextEditingController _confirmPasswordController =
  TextEditingController();

  // =========================================
  // STATUS VISIBILITAS PASSWORD
  // =========================================
  bool _hideCurrentPassword = true;
  bool _hideNewPassword = true;
  bool _hideConfirmPassword = true;

  // =========================================
  // STATUS PROSES API
  // =========================================
  bool _isSavingPassword = false;

  // =========================================
  // STATUS PESAN VALIDASI
  // =========================================
  String? _validationTitle;
  String? _validationMessage;

  @override
  void initState() {
    super.initState();

    _currentPasswordController.addListener(
      _clearValidation,
    );

    _newPasswordController.addListener(
      _clearValidation,
    );

    _confirmPasswordController.addListener(
      _clearValidation,
    );
  }

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();

    super.dispose();
  }

  // =========================================
  // HAPUS NOTIFIKASI KETIKA INPUT DIUBAH
  // =========================================
  void _clearValidation() {
    if (_validationMessage == null || _isSavingPassword) {
      return;
    }

    setState(() {
      _validationTitle = null;
      _validationMessage = null;
    });
  }

  // =========================================
  // MENAMPILKAN PESAN VALIDASI
  // =========================================
  void _showValidation({
    required String title,
    required String message,
  }) {
    if (!mounted) return;

    setState(() {
      _validationTitle = title;
      _validationMessage = message;
    });
  }

  // =========================================
  // SIMPAN PASSWORD MELALUI GO API
  // PUT /api/password
  // =========================================
  Future<void> _savePassword() async {
    if (_isSavingPassword) return;

    final currentPassword =
        _currentPasswordController.text;

    final newPassword =
        _newPasswordController.text;

    final confirmPassword =
        _confirmPasswordController.text;

    // =====================================
    // VALIDASI 1: WAJIB DIISI
    // =====================================
    if (currentPassword.isEmpty ||
        newPassword.isEmpty ||
        confirmPassword.isEmpty) {
      _showValidation(
        title: 'Wajib diisi',
        message:
        'Semua kolom password harus diisi '
            'sebelum menekan tombol Simpan Password.',
      );
      return;
    }

    // =====================================
    // VALIDASI 2: MINIMAL 8 KARAKTER
    // =====================================
    if (newPassword.runes.length < 8) {
      _showValidation(
        title: 'Password terlalu pendek',
        message:
        'Password baru harus memiliki '
            'minimal 8 karakter.',
      );
      return;
    }

    // =====================================
    // VALIDASI 3: MAKSIMAL 72 BYTE BCRYPT
    // =====================================
    if (utf8.encode(newPassword).length > 72) {
      _showValidation(
        title: 'Password terlalu panjang',
        message:
        'Password baru maksimal 72 byte '
            'sesuai batas algoritma bcrypt.',
      );
      return;
    }

    // =====================================
    // VALIDASI 4: PASSWORD HARUS BERBEDA
    // =====================================
    if (currentPassword == newPassword) {
      _showValidation(
        title: 'Password harus berbeda',
        message:
        'Password baru tidak boleh sama '
            'dengan password saat ini.',
      );
      return;
    }

    // =====================================
    // VALIDASI 5: KONFIRMASI PASSWORD
    // =====================================
    if (newPassword != confirmPassword) {
      _showValidation(
        title: 'Konfirmasi tidak cocok',
        message:
        'Password baru dan konfirmasi '
            'password baru harus sama.',
      );
      return;
    }

    // =====================================
    // MULAI PROSES PENYIMPANAN
    // =====================================
    setState(() {
      _isSavingPassword = true;
      _validationTitle = null;
      _validationMessage = null;
    });

    // =====================================
    // KIRIM KE GO API
    // =====================================
    final result = await AuthService.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );

    if (!mounted) return;

    setState(() {
      _isSavingPassword = false;
    });

    // =====================================
    // JIKA API GAGAL
    // =====================================
    if (!result.success) {
      _showValidation(
        title: 'Gagal mengganti password',
        message: result.message,
      );
      return;
    }

    // =====================================
    // JIKA PASSWORD BERHASIL DIGANTI
    // =====================================

    // Bersihkan password dari input.
    _currentPasswordController.clear();
    _newPasswordController.clear();
    _confirmPasswordController.clear();

    // Reset nama sementara di navigasi.
    CustomerNavigationSession.fullName = 'Pelanggan';

    // =====================================
    // TAMPILKAN KONFIRMASI BERHASIL
    // =====================================
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return PopScope(
          canPop: false,
          child: AlertDialog(
            backgroundColor: AppColors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Text(
              'Password berhasil diganti',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.black,
              ),
            ),
            content: const Text(
              'Password akun berhasil diperbarui.\n\n'
                  'Demi keamanan, sesi login sebelumnya '
                  'telah diakhiri.\n\n'
                  'Silakan login kembali menggunakan '
                  'password baru.',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.black,
                height: 1.5,
              ),
            ),
            actions: [
              FilledButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text('Login Kembali'),
              ),
            ],
          ),
        );
      },
    );

    if (!mounted) return;

    // =====================================
    // KEMBALI KE HALAMAN LOGIN
    // =====================================
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => const LoginScreen(),
      ),
          (route) => false,
    );
  }

  // =========================================
  // INPUT PASSWORD
  // =========================================
  Widget _passwordField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required bool obscure,
    required VoidCallback onToggle,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.black,
            ),
          ),

          const SizedBox(height: 9),

          TextField(
            controller: controller,
            obscureText: obscure,
            enabled: !_isSavingPassword,
            enableSuggestions: false,
            autocorrect: false,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.black,
            ),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(
                fontSize: 12,
                color: AppColors.gray,
              ),
              filled: true,
              fillColor: AppColors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 16,
              ),
              suffixIcon: IconButton(
                onPressed:
                _isSavingPassword ? null : onToggle,
                icon: Icon(
                  obscure
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: AppColors.gray,
                ),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.3,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================
  // KARTU PESAN VALIDASI DINAMIS
  // =========================================
  Widget _validationCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFF3B7CE),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline,
            color: AppColors.primary,
            size: 21,
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _validationTitle ?? 'Periksa kembali',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.black,
                  ),
                ),

                const SizedBox(height: 7),

                Text(
                  _validationMessage ?? '',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.gray,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =========================================
  // TAMPILAN HALAMAN GANTI PASSWORD
  // =========================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,

      // =====================================
      // HEADER PUTIH
      // =====================================
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: IconButton(
            onPressed: _isSavingPassword
                ? null
                : () {
              Navigator.maybePop(context);
            },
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
          'Ganti Password',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.bold,
            color: AppColors.black,
          ),
        ),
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

      // =====================================
      // BODY PINK MUDA
      // =====================================
      body: SafeArea(
        child: Container(
          width: double.infinity,
          height: double.infinity,
          color: AppColors.lightPink,
          child: SingleChildScrollView(
            keyboardDismissBehavior:
            ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(
              20,
              34,
              20,
              30,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // =================================
                // ICON GEMBOK
                // =================================
                const Icon(
                  Icons.lock_outline,
                  color: AppColors.primary,
                  size: 33,
                ),

                const SizedBox(height: 30),

                // =================================
                // JUDUL
                // =================================
                const Text(
                  'Jaga akunmu tetap aman.',
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                    color: AppColors.black,
                  ),
                ),

                const SizedBox(height: 10),

                const Text(
                  'Masukkan password saat ini, '
                      'lalu buat password baru.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.gray,
                    height: 1.5,
                  ),
                ),

                const SizedBox(height: 25),

                // =================================
                // PASSWORD SAAT INI
                // =================================
                _passwordField(
                  label: 'Password Saat Ini',
                  hint: 'Masukkan password saat ini',
                  controller: _currentPasswordController,
                  obscure: _hideCurrentPassword,
                  onToggle: () {
                    setState(() {
                      _hideCurrentPassword =
                      !_hideCurrentPassword;
                    });
                  },
                ),

                // =================================
                // PASSWORD BARU
                // =================================
                _passwordField(
                  label: 'Password Baru',
                  hint: 'Masukkan password baru',
                  controller: _newPasswordController,
                  obscure: _hideNewPassword,
                  onToggle: () {
                    setState(() {
                      _hideNewPassword =
                      !_hideNewPassword;
                    });
                  },
                ),

                // =================================
                // KONFIRMASI PASSWORD BARU
                // =================================
                _passwordField(
                  label: 'Konfirmasi Password Baru',
                  hint: 'Ulangi password baru',
                  controller: _confirmPasswordController,
                  obscure: _hideConfirmPassword,
                  onToggle: () {
                    setState(() {
                      _hideConfirmPassword =
                      !_hideConfirmPassword;
                    });
                  },
                ),

                // =================================
                // TOMBOL SIMPAN PASSWORD
                // =================================
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton(
                    onPressed: _isSavingPassword
                        ? null
                        : _savePassword,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                        BorderRadius.circular(11),
                      ),
                    ),
                    child: _isSavingPassword
                        ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.white,
                      ),
                    )
                        : const Text(
                      'Simpan Password',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                // =================================
                // PESAN VALIDASI / ERROR API
                // =================================
                if (_validationMessage != null) ...[
                  const SizedBox(height: 18),
                  _validationCard(),
                ],
              ],
            ),
          ),
        ),
      ),

      // =====================================
      // BOTTOM NAVIGATION
      // =====================================
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.white,
          border: Border(
            top: BorderSide(
              color: AppColors.border,
              width: 1,
            ),
          ),
        ),
        child: SafeArea(
          top: false,
          child: NavigationBar(
            backgroundColor: AppColors.white,
            indicatorColor: AppColors.lightPink,
            selectedIndex: 3,
            onDestinationSelected: (index) {
              if (_isSavingPassword) return;

              if (index == 3) {
                Navigator.maybePop(context);
                return;
              }

              if (index == 0) {
                Navigator.popUntil(
                  context,
                      (route) => route.isFirst,
                );
                return;
              }

              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Kembali ke Profil untuk membuka '
                        'menu Booking atau Riwayat.',
                  ),
                ),
              );
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home),
                label: 'Beranda',
              ),
              NavigationDestination(
                icon: Icon(
                  Icons.calendar_month_outlined,
                ),
                selectedIcon: Icon(
                  Icons.calendar_month,
                ),
                label: 'Booking',
              ),
              NavigationDestination(
                icon: Icon(Icons.history),
                selectedIcon: Icon(Icons.history),
                label: 'Riwayat',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: 'Profil',
              ),
            ],
          ),
        ),
      ),
    );
  }
}