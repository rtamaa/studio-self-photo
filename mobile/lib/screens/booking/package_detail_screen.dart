import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../widgets/customer_bottom_navigation.dart';

import '../auth/login_screen.dart';
import '../home/customer_home_screen.dart';
import '../profile/customer_profile_screen.dart';

import 'booking_screen.dart';
import 'booking_history_screen.dart';
import 'booking_schedule_screen.dart';

class PackageDetailScreen extends StatelessWidget {
  final String packageName;

  // true  = dibuka pengunjung sebelum login
  // false = dibuka pelanggan yang sudah login
  final bool isPublicVisitor;

  const PackageDetailScreen({
    super.key,
    required this.packageName,
    this.isPublicVisitor = false,
  });

  // =========================================
  // DATA DETAIL PAKET SEMENTARA
  // =========================================
  Map<String, dynamic> get _packageData {
    switch (packageName.toLowerCase()) {
      case 'silver':
        return {
          'name': 'Silver',
          'price': 'Rp150.000',
          'duration': '20 menit',
          'description':
          'Paket Silver untuk mengabadikan momen spesial '
              'bersama orang tersayang.',
          'features': [
            '5 hasil edit terbaik',
          ],
        };

      case 'platinum':
        return {
          'name': 'Platinum',
          'price': 'Rp350.000',
          'duration': '60 menit',
          'description':
          'Paket Platinum untuk pengalaman self-photo '
              'yang lebih lengkap dan istimewa.',
          'features': [
            '15 hasil edit',
            'Album + 2 frame',
          ],
        };

      case 'gold':
      default:
        return {
          'name': 'Gold',
          'price': 'Rp250.000',
          'duration': '40 menit sesi foto',
          'description':
          'Waktu lebih leluasa untuk berekspresi '
              'dan memilih momen favoritmu.',
          'features': [
            '10 hasil edit + 1 frame',
          ],
        };
    }
  }

  // =========================================
  // MEMBUKA HALAMAN LOGIN
  // =========================================
  void _openLogin(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const LoginScreen(),
      ),
    );
  }

  // =========================================
  // PESAN SEKARANG
  // =========================================
  void _onBookingPressed(BuildContext context) {
    // Jika datang dari Beranda Publik,
    // pengguna harus login terlebih dahulu.
    if (isPublicVisitor) {
      _openLogin(context);
      return;
    }

    // Pelanggan yang sudah login dapat
    // melanjutkan ke pemilihan jadwal.
    final String selectedPackage =
    _packageData['name'] as String;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BookingScheduleScreen(
          initialPackage: selectedPackage,
        ),
      ),
    );
  }

  // =========================================
  // BOTTOM NAVIGATION
  // =========================================
  void _onNavigationTapped(
      BuildContext context,
      int index,
      ) {
    // =====================================
    // PENGUNJUNG PUBLIK
    // =====================================
    if (isPublicVisitor) {
      // BERANDA:
      // Kembali ke halaman publik sebelumnya.
      if (index == 0) {
        Navigator.popUntil(
          context,
              (route) => route.isFirst,
        );
        return;
      }

      // BOOKING, RIWAYAT, PROFIL:
      // Pengunjung harus login dahulu.
      _openLogin(context);
      return;
    }

    // =====================================
    // PELANGGAN SUDAH LOGIN
    // =====================================

    // BERANDA
    if (index == 0) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => CustomerHomeScreen(
            fullName: CustomerNavigationSession.fullName,
          ),
        ),
      );
      return;
    }

    // BOOKING
    if (index == 1) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const BookingScreen(),
        ),
      );
      return;
    }

    // RIWAYAT
    if (index == 2) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const BookingHistoryScreen(),
        ),
      );
      return;
    }

    // PROFIL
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
  // WIDGET INFORMASI FASILITAS
  // =========================================
  Widget _buildFeature({
    required IconData icon,
    required String text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 21,
            color: AppColors.primary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.black,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = _packageData;

    final String name = data['name'] as String;
    final String price = data['price'] as String;
    final String duration = data['duration'] as String;
    final String description =
    data['description'] as String;

    final List<String> features =
    List<String>.from(data['features'] as List);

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
        title: Text(
          'Detail Paket $name',
          style: const TextStyle(
            fontSize: 18,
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
      // BACKGROUND PINK MUDA
      // =====================================
      body: SafeArea(
        child: Container(
          width: double.infinity,
          height: double.infinity,
          color: AppColors.lightPink,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              20,
              20,
              20,
              32,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // =================================
                // KARTU PINK DETAIL PAKET
                // =================================
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5BDD3),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      // LABEL PAKET
                      const Row(
                        mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'PAKET SELF-PHOTO',
                            style: TextStyle(
                              color: AppColors.black,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                          Icon(
                            Icons.auto_awesome_outlined,
                            size: 25,
                            color: AppColors.black,
                          ),
                        ],
                      ),

                      const SizedBox(height: 26),

                      // NAMA PAKET
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                          color: AppColors.black,
                        ),
                      ),

                      const SizedBox(height: 20),

                      // HARGA
                      Text(
                        price,
                        style: const TextStyle(
                          fontSize: 29,
                          fontWeight: FontWeight.bold,
                          color: AppColors.black,
                        ),
                      ),

                      const SizedBox(height: 20),

                      // DESKRIPSI
                      Text(
                        description,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.black,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                // =================================
                // KARTU PUTIH FASILITAS
                // =================================
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(17),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: 0.03,
                        ),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Yang kamu dapatkan',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.black,
                        ),
                      ),

                      const SizedBox(height: 18),

                      // DURASI
                      _buildFeature(
                        icon: Icons.access_time_outlined,
                        text: duration,
                      ),

                      // FASILITAS
                      for (final feature in features)
                        _buildFeature(
                          icon: Icons.photo_library_outlined,
                          text: feature,
                        ),

                      const Divider(
                        color: AppColors.border,
                        height: 25,
                      ),

                      // PENEMPATAN RUANGAN
                      const Row(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Penempatan',
                            style: TextStyle(
                              color: AppColors.gray,
                              fontSize: 12,
                            ),
                          ),

                          SizedBox(width: 12),

                          Expanded(
                            child: Text(
                              'Ruangan sesuai paket '
                                  '(data contoh)',
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                color: AppColors.black,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 25),

                // =================================
                // INFORMASI RUANGAN
                // =================================
                const Row(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.camera_alt_outlined,
                      color: AppColors.primary,
                      size: 20,
                    ),

                    SizedBox(width: 10),

                    Expanded(
                      child: Text(
                        'Ruangan akan ditentukan sesuai '
                            'paket. Kamu hanya perlu memilih '
                            'tanggal dan jam sesi.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.black,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 30),

                // =================================
                // TOMBOL PESAN SEKARANG
                // =================================
                SizedBox(
                  width: double.infinity,
                  height: 51,
                  child: FilledButton(
                    onPressed: () {
                      _onBookingPressed(context);
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.black,
                      foregroundColor: AppColors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                    child: const Text(
                      'Pesan Sekarang',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // =================================
                // INFORMASI LANJUT BOOKING
                // =================================
                Center(
                  child: Text(
                    isPublicVisitor
                        ? 'Login terlebih dahulu untuk '
                        'memilih tanggal dan jam sesi foto.'
                        : 'Lanjutkan untuk memilih tanggal '
                        'dan jam sesi foto.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.gray,
                      fontSize: 12,
                    ),
                  ),
                ),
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
            selectedIndex: 1,
            onDestinationSelected: (index) {
              _onNavigationTapped(context, index);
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