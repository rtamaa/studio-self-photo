import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../services/booking_service.dart';
import '../../widgets/customer_bottom_navigation.dart';

import '../home/customer_home_screen.dart';
import '../profile/customer_profile_screen.dart';

import 'package_detail_screen.dart';
import 'booking_guide_screen.dart';
import 'booking_schedule_screen.dart';
import 'booking_history_screen.dart';

class BookingScreen extends StatefulWidget {
  const BookingScreen({super.key});

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  // =========================================
  // BOTTOM NAVIGATION
  // =========================================
  final int _selectedIndex = 1;

  // =========================================
  // DATA PAKET FOTO DARI GO API
  // =========================================
  List<PhotoPackage> _packages = [];

  // =========================================
  // STATUS PENGAMBILAN DATA
  // =========================================
  bool _isLoadingPackages = true;
  String? _packagesError;

  // =========================================
  // INISIALISASI HALAMAN
  // =========================================
  @override
  void initState() {
    super.initState();

    // Ambil daftar paket ketika halaman dibuka.
    _loadPackages();
  }

  // =========================================
  // AMBIL DAFTAR PAKET DARI GO API
  // GET /api/packages
  //
  // Flutter -> Go API -> MariaDB
  // =========================================
  Future<void> _loadPackages() async {
    if (!mounted) return;

    setState(() {
      _isLoadingPackages = true;
      _packagesError = null;
    });

    // =====================================
    // KIRIM REQUEST KE GO API
    // =====================================
    final result = await BookingService.getPackages();

    if (!mounted) return;

    // =====================================
    // PERBARUI DATA PADA HALAMAN
    // =====================================
    setState(() {
      _isLoadingPackages = false;

      if (result.success) {
        _packages = result.packages;
        _packagesError = null;
      } else {
        _packages = [];
        _packagesError = result.message;
      }
    });
  }

  // =========================================
  // PILIH PAKET -> BUKA HALAMAN JADWAL FOTO
  // =========================================
  void _selectPackage(PhotoPackage package) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            BookingScheduleScreen(initialPackage: package.displayName),
      ),
    );
  }

  // =========================================
  // BUKA HALAMAN DETAIL PAKET
  // =========================================
  void _showPackageDetail(PhotoPackage package) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PackageDetailScreen(packageName: package.displayName),
      ),
    );
  }

  // =========================================
  // BUKA HALAMAN PANDUAN BOOKING
  // =========================================
  void _openBookingGuide() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const BookingGuideScreen()),
    );
  }

  // =========================================
  // BOTTOM NAVIGATION
  // =========================================
  void _onNavigationTapped(int index) {
    // =====================================
    // BOOKING - HALAMAN AKTIF
    // =====================================
    if (index == 1) {
      return;
    }

    // =====================================
    // BERANDA PELANGGAN
    // =====================================
    if (index == 0) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) =>
              CustomerHomeScreen(fullName: CustomerNavigationSession.fullName),
        ),
      );
      return;
    }

    // =====================================
    // RIWAYAT BOOKING
    // =====================================
    if (index == 2) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const BookingHistoryScreen()),
      );
      return;
    }

    // =====================================
    // PROFIL PELANGGAN
    // =====================================
    if (index == 3) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => CustomerProfileScreen(
            fullName: CustomerNavigationSession.fullName,
          ),
        ),
      );
      return;
    }
  }

  // =========================================
  // KARTU PAKET FOTO
  // DATA BERASAL DARI MARIADB
  // =========================================
  Widget _buildPackageCard(PhotoPackage package, {bool highlighted = false}) {
    final String name = package.displayName;
    final String price = package.formattedPrice;
    final String duration = package.formattedDuration;
    final String feature = package.feature;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: highlighted ? AppColors.primary : Colors.transparent,
          width: highlighted ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // =====================================
          // NAMA PAKET DAN DURASI
          // =====================================
          Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.black,
                  ),
                ),
              ),

              const Icon(
                Icons.access_time_outlined,
                size: 16,
                color: AppColors.primary,
              ),

              const SizedBox(width: 5),

              Text(
                duration,
                style: const TextStyle(fontSize: 12, color: AppColors.black),
              ),
            ],
          ),

          const SizedBox(height: 18),

          // =====================================
          // HARGA PAKET DARI DATABASE
          // =====================================
          Text(
            price,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.black,
            ),
          ),

          const SizedBox(height: 15),

          // =====================================
          // FASILITAS PAKET
          // =====================================
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.check, size: 17, color: AppColors.primary),

              const SizedBox(width: 8),

              Expanded(
                child: Text(
                  feature,
                  style: const TextStyle(fontSize: 12, color: AppColors.black),
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          // =====================================
          // TOMBOL LIHAT DETAIL DAN PILIH PAKET
          // =====================================
          Row(
            children: [
              // =================================
              // LIHAT DETAIL PAKET
              // =================================
              Expanded(
                child: SizedBox(
                  height: 43,
                  child: OutlinedButton(
                    onPressed: () => _showPackageDetail(package),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.black,
                      side: const BorderSide(color: AppColors.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                    child: const Text(
                      'Lihat Detail',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 10),

              // =================================
              // PILIH PAKET
              // =================================
              Expanded(
                child: SizedBox(
                  height: 43,
                  child: FilledButton(
                    onPressed: () => _selectPackage(package),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                    child: const Text(
                      'Pilih Paket',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // =========================================
  // STATUS LOADING DAFTAR PAKET
  // =========================================
  Widget _buildLoadingPackages() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 35),
        child: Column(
          children: [
            CircularProgressIndicator(color: AppColors.primary),

            SizedBox(height: 15),

            Text(
              'Mengambil daftar paket foto...',
              style: TextStyle(fontSize: 12, color: AppColors.gray),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================
  // PESAN ERROR GO API
  // =========================================
  Widget _buildPackagesError() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.wifi_off_outlined,
            color: AppColors.primary,
            size: 30,
          ),

          const SizedBox(height: 12),

          Text(
            _packagesError ?? 'Gagal mengambil daftar paket foto.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: AppColors.black),
          ),

          const SizedBox(height: 12),

          TextButton(
            onPressed: _loadPackages,
            child: const Text(
              'Coba Lagi',
              style: TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================
  // KONDISI PAKET KOSONG
  // =========================================
  Widget _buildEmptyPackages() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Text(
        'Belum ada paket foto yang tersedia.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 13, color: AppColors.gray),
      ),
    );
  }

  // =========================================
  // MENAMPILKAN PAKET DARI GO API
  // =========================================
  Widget _buildPackagesSection() {
    // =====================================
    // LOADING
    // =====================================
    if (_isLoadingPackages) {
      return _buildLoadingPackages();
    }

    // =====================================
    // ERROR
    // =====================================
    if (_packagesError != null) {
      return _buildPackagesError();
    }

    // =====================================
    // TIDAK ADA PAKET
    // =====================================
    if (_packages.isEmpty) {
      return _buildEmptyPackages();
    }

    // =====================================
    // DAFTAR PAKET ASLI DARI DATABASE
    // =====================================
    return Column(
      children: [
        for (final package in _packages)
          _buildPackageCard(
            package,
            highlighted:
                package.isPopular ||
                package.displayName.toLowerCase() == 'gold',
          ),
      ],
    );
  }

  // =========================================
  // TAMPILAN HALAMAN PAKET FOTO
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
            onPressed: () => Navigator.maybePop(context),
            style: IconButton.styleFrom(
              backgroundColor: AppColors.lightPink,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            icon: const Icon(Icons.arrow_back, color: AppColors.black),
          ),
        ),
        title: const Text(
          'Paket Foto',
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
            child: Icon(Icons.camera_alt_outlined, color: AppColors.black),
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
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 30),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ===================================
                // JUDUL HALAMAN
                // ===================================
                const Text(
                  'Satu sesi, banyak cerita.',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppColors.black,
                  ),
                ),

                const SizedBox(height: 10),

                // ===================================
                // DESKRIPSI HALAMAN
                // ===================================
                const Text(
                  'Pilih paket sesuai momen yang ingin kamu abadikan. '
                  'Siapa pun bisa melihat paket, tetapi login '
                  'diperlukan untuk melakukan booking.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.gray,
                    height: 1.4,
                  ),
                ),

                const SizedBox(height: 20),

                // ===================================
                // DAFTAR PAKET DARI GO API
                // ===================================
                _buildPackagesSection(),

                const SizedBox(height: 12),

                // ===================================
                // TOMBOL PANDUAN BOOKING
                // ===================================
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: _openBookingGuide,
                    icon: const Icon(
                      Icons.menu_book_outlined,
                      color: AppColors.primary,
                    ),
                    label: const Text(
                      'Lihat Panduan Booking',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.primary),
                      backgroundColor: AppColors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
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
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.white,
          border: Border(top: BorderSide(color: AppColors.border, width: 1)),
        ),
        child: SafeArea(
          top: false,
          child: NavigationBar(
            backgroundColor: AppColors.white,
            indicatorColor: AppColors.lightPink,
            selectedIndex: _selectedIndex,
            onDestinationSelected: _onNavigationTapped,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home),
                label: 'Beranda',
              ),
              NavigationDestination(
                icon: Icon(Icons.calendar_month_outlined),
                selectedIcon: Icon(Icons.calendar_month),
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
