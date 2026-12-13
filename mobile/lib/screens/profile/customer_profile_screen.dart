import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../widgets/customer_bottom_navigation.dart';
import '../../services/auth_service.dart';

import '../booking/booking_guide_screen.dart';
import '../auth/login_screen.dart';

import 'change_password_screen.dart';
import 'feedback_screen.dart';

class CustomerProfileScreen extends StatefulWidget {
  final String? fullName;
  final String? email;
  final String? whatsappNumber;

  const CustomerProfileScreen({
    super.key,
    this.fullName,
    this.email,
    this.whatsappNumber,
  });

  @override
  State<CustomerProfileScreen> createState() =>
      _CustomerProfileScreenState();
}

class _CustomerProfileScreenState
    extends State<CustomerProfileScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _whatsappController;

  String _displayName = 'Pelanggan';

  bool _profileUpdated = false;
  bool _isLoadingProfile = true;
  bool _isUpdatingProfile = false;
  bool _isLoggingOut = false;

  String? _profileError;

  // =========================================
  // INISIALISASI HALAMAN PROFIL
  // =========================================
  @override
  void initState() {
    super.initState();

    final name = widget.fullName?.trim() ?? '';
    final email = widget.email?.trim() ?? '';
    final whatsapp = widget.whatsappNumber?.trim() ?? '';

    if (name.isNotEmpty) {
      CustomerNavigationSession.fullName = name;
    }

    _displayName = name.isEmpty
        ? CustomerNavigationSession.fullName
        : name;

    _nameController = TextEditingController(
      text: _displayName,
    );

    _emailController = TextEditingController(
      text: email,
    );

    _whatsappController = TextEditingController(
      text: whatsapp,
    );

    _loadProfile();
  }

  // =========================================
  // AMBIL DATA PROFIL DARI GO API
  // GET /api/me
  // =========================================
  Future<void> _loadProfile() async {
    if (_isUpdatingProfile) return;

    setState(() {
      _isLoadingProfile = true;
      _profileError = null;
    });

    final result = await AuthService.checkSession();

    if (!mounted) return;

    if (result.success && result.user != null) {
      final user = result.user!;

      final name = (
          user['full_name'] ??
              user['name'] ??
              ''
      ).toString().trim();

      final email = (
          user['email'] ?? ''
      ).toString().trim();

      final whatsapp = (
          user['whatsapp'] ??
              user['whatsapp_number'] ??
              ''
      ).toString().trim();

      setState(() {
        if (name.isNotEmpty) {
          _displayName = name;
          _nameController.text = name;
          CustomerNavigationSession.fullName = name;
        }

        _emailController.text = email;
        _whatsappController.text = whatsapp;

        _isLoadingProfile = false;
        _profileError = null;
        _profileUpdated = false;
      });
    } else {
      setState(() {
        _isLoadingProfile = false;
        _profileError = result.message;
      });
    }
  }

  // =========================================
  // MEMBERSIHKAN CONTROLLER
  // =========================================
  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _whatsappController.dispose();
    super.dispose();
  }

  // =========================================
  // INISIAL NAMA PELANGGAN
  // =========================================
  String get _initials {
    final words = _displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();

    if (words.isEmpty) {
      return 'P';
    }

    if (words.length == 1) {
      return words.first.substring(0, 1).toUpperCase();
    }

    return (
        words.first.substring(0, 1) +
            words.last.substring(0, 1)
    ).toUpperCase();
  }

  // =========================================
  // UPDATE PROFIL KE GO API
  // PUT /api/me
  // =========================================
  Future<void> _updateProfile() async {
    if (_isUpdatingProfile || _isLoadingProfile) return;

    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final whatsapp = _whatsappController.text.trim();

    // =====================================
    // VALIDASI NAMA DAN EMAIL
    // =====================================
    if (name.isEmpty || email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Nama dan email wajib diisi.',
          ),
        ),
      );
      return;
    }

    // =====================================
    // VALIDASI FORMAT EMAIL
    // =====================================
    final validEmail = RegExp(
      r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
    ).hasMatch(email);

    if (!validEmail) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Format email tidak valid.',
          ),
        ),
      );
      return;
    }

    // =====================================
    // VALIDASI NOMOR WHATSAPP
    // =====================================
    if (whatsapp.isNotEmpty &&
        !RegExp(r'^\+?[0-9]{9,15}$').hasMatch(whatsapp)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Nomor WhatsApp harus berisi 9-15 digit.',
          ),
        ),
      );
      return;
    }

    // =====================================
    // MULAI PROSES PENYIMPANAN
    // =====================================
    setState(() {
      _isUpdatingProfile = true;
      _profileUpdated = false;
    });

    // =====================================
    // KIRIM DATA KE GO API
    // =====================================
    final result = await AuthService.updateProfile(
      fullName: name,
      email: email,
      whatsapp: whatsapp,
    );

    if (!mounted) return;

    // =====================================
    // UPDATE TAMPILAN JIKA API BERHASIL
    // =====================================
    setState(() {
      _isUpdatingProfile = false;

      if (result.success) {
        final savedName = (
            result.user?['full_name'] ??
                result.user?['name'] ??
                name
        ).toString().trim();

        final savedEmail = (
            result.user?['email'] ??
                email
        ).toString().trim();

        final savedWhatsApp = (
            result.user?['whatsapp'] ??
                result.user?['whatsapp_number'] ??
                whatsapp
        ).toString().trim();

        _displayName = savedName;

        _nameController.text = savedName;
        _emailController.text = savedEmail;
        _whatsappController.text = savedWhatsApp;

        CustomerNavigationSession.fullName = savedName;

        _profileUpdated = true;
        _profileError = null;
      }
    });

    // =====================================
    // TAMPILKAN RESPONS SERVER
    // =====================================
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result.message),
        backgroundColor:
        result.success ? AppColors.primary : null,
      ),
    );
  }

  // =========================================
  // MEMBUKA HALAMAN GANTI PASSWORD
  // =========================================
  void _openChangePassword() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const ChangePasswordScreen(),
      ),
    );
  }

  // =========================================
  // MEMBUKA PANDUAN BOOKING
  // =========================================
  void _openBookingGuide() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const BookingGuideScreen(),
      ),
    );
  }

  // =========================================
  // MEMBUKA HALAMAN KRITIK & SARAN
  // =========================================
  void _openFeedback() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FeedbackScreen(
          customerName: _displayName,
        ),
      ),
    );
  }

  // =========================================
  // LOGOUT MELALUI GO API
  // POST /api/logout
  // =========================================
  Future<void> _showLogoutInfo() async {
    if (_isLoggingOut) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.white,
          title: const Text('Keluar dari akun?'),
          content: const Text(
            'Apakah kamu yakin ingin keluar dari akun ini?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.white,
              ),
              child: const Text('Keluar'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) return;

    setState(() {
      _isLoggingOut = true;
    });

    final result = await AuthService.logout();

    if (!mounted) return;

    if (result.success) {
      // Kosongkan nama sementara dan hapus riwayat halaman.
      CustomerNavigationSession.fullName = 'Pelanggan';
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const LoginScreen(),
        ),
            (route) => false,
      );
    } else {
      setState(() {
        _isLoggingOut = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message)),
      );
    }
  }

  // =========================================
  // KOLOM INPUT PROFIL
  // =========================================
  Widget _profileField({
    required String label,
    required TextEditingController controller,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 17),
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
            keyboardType: keyboardType,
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
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================
  // TOMBOL UTAMA PINK
  // =========================================
  Widget _pinkButton({
    required String text,
    required VoidCallback onPressed,
    bool isLoading = false,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: FilledButton(
        onPressed: isLoading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.white,
          disabledBackgroundColor:
          AppColors.primary.withValues(alpha: 0.6),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
        ),
        child: isLoading
            ? const SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.white,
          ),
        )
            : Text(
          text,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  // =========================================
  // TAMPILAN HALAMAN PROFIL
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
            onPressed: () {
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
          'Profil Saya',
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
              22,
              20,
              30,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // =================================
                // STATUS PENGAMBILAN PROFIL
                // =================================
                if (_isLoadingProfile) ...[
                  const LinearProgressIndicator(
                    color: AppColors.primary,
                  ),
                  const SizedBox(height: 16),
                ],

                if (_profileError != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Text(
                          _profileError!,
                          style: const TextStyle(
                            color: AppColors.black,
                            fontSize: 12,
                          ),
                        ),

                        const SizedBox(height: 8),

                        TextButton(
                          onPressed: _isUpdatingProfile
                              ? null
                              : _loadProfile,
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // =================================
                // KARTU IDENTITAS
                // =================================
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5BDD3),
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: AppColors.white,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          _initials,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppColors.black,
                          ),
                        ),
                      ),

                      const SizedBox(height: 14, width: 14),

                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            Text(
                              _displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.black,
                              ),
                            ),

                            const SizedBox(height: 4),

                            const Text(
                              'Data pribadi untuk akunmu saja.',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.black,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // =================================
                // NOTIFIKASI UPDATE PROFIL
                // =================================
                if (_profileUpdated) ...[
                  const SizedBox(height: 18),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFF3B7CE),
                      ),
                    ),
                    child: const Row(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.check_circle_outline,
                          color: AppColors.primary,
                          size: 23,
                        ),

                        SizedBox(width: 10),

                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Profil berhasil diperbarui',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.black,
                                ),
                              ),

                              SizedBox(height: 5),

                              Text(
                                'Perubahan data akun berhasil '
                                    'disimpan ke database.',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.gray,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 27),

                // =================================
                // DATA AKUN
                // =================================
                const Text(
                  'Data akun',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.black,
                  ),
                ),

                const SizedBox(height: 18),

                _profileField(
                  label: 'Nama',
                  controller: _nameController,
                  hint: 'Masukkan nama lengkap',
                ),

                _profileField(
                  label: 'Email',
                  controller: _emailController,
                  hint: 'Masukkan email',
                  keyboardType: TextInputType.emailAddress,
                ),

                _profileField(
                  label: 'Nomor WhatsApp',
                  controller: _whatsappController,
                  hint: 'Masukkan nomor WhatsApp',
                  keyboardType: TextInputType.phone,
                ),

                // =================================
                // TOMBOL UPDATE PROFIL
                // =================================
                _pinkButton(
                  text: 'Update Profil',
                  onPressed: _updateProfile,
                  isLoading:
                  _isUpdatingProfile || _isLoadingProfile,
                ),

                const SizedBox(height: 37),

                // =================================
                // KEAMANAN AKUN
                // =================================
                const Row(
                  children: [
                    Icon(
                      Icons.lock_outline,
                      color: AppColors.primary,
                      size: 21,
                    ),

                    SizedBox(width: 9),

                    Text(
                      'Keamanan akun',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.black,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                const Text(
                  'Data akun dan riwayat booking '
                      'tidak ditampilkan kepada pelanggan lain. '
                      'Kelola password agar akun tetap aman.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.gray,
                    height: 1.5,
                  ),
                ),

                const SizedBox(height: 18),

                _pinkButton(
                  text: 'Ganti Password',
                  onPressed: _openChangePassword,
                ),

                const SizedBox(height: 20),

                // =================================
                // MENU TAMBAHAN
                // =================================
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Panduan Booking →',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onTap: _openBookingGuide,
                      ),

                      const Divider(
                        height: 1,
                        color: AppColors.border,
                      ),

                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Kritik & Saran →',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onTap: _openFeedback,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // =================================
                // TOMBOL KELUAR
                // =================================
                SizedBox(
                  width: double.infinity,
                  height: 49,
                  child: FilledButton(
                    onPressed: _isLoggingOut ? null : _showLogoutInfo,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.white,
                      foregroundColor: AppColors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                    child: _isLoggingOut
                        ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary,
                      ),
                    )
                        : const Text(
                      'Keluar',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),

      // =====================================
      // BOTTOM NAVIGATION PUTIH
      // =====================================
      bottomNavigationBar: const CustomerBottomNavigation(
        selectedIndex: 3,
      ),
    );
  }
}