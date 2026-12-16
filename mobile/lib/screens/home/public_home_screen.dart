import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';

// SERVICES
import '../../services/booking_service.dart';

// WIDGETS
import '../../widgets/home_banner.dart';
import '../../widgets/package_card.dart';
import '../../widgets/booking_steps_section.dart';
import '../../widgets/public_home_bottom_sections.dart';

// SCREENS
import '../auth/login_screen.dart';
import '../auth/register_screen.dart';
import '../booking/booking_guide_screen.dart';
import '../booking/package_detail_screen.dart';

// ============================================
// PUBLIC HOME SCREEN
// ============================================
class PublicHomeScreen extends StatefulWidget {
  const PublicHomeScreen({super.key});

  @override
  State<PublicHomeScreen> createState() =>
      _PublicHomeScreenState();
}

class _PublicHomeScreenState extends State<PublicHomeScreen> {
  // =========================================
  // KEY UNTUK SCROLL KE PAKET FOTO
  // =========================================
  final GlobalKey _packagesKey = GlobalKey();

  // =========================================
  // DATA PAKET DARI LARAVEL API
  // =========================================
  late Future<PackagesResult> _packagesFuture;

  @override
  void initState() {
    super.initState();
    _loadPackages();
  }

  // =========================================
  // MENGAMBIL DATA PAKET
  // =========================================
  void _loadPackages() {
    _packagesFuture = BookingService.getPackages();
  }

  // =========================================
  // REFRESH DATA PAKET
  // =========================================
  Future<void> _refreshPackages() async {
    setState(() {
      _loadPackages();
    });

    await _packagesFuture;
  }

  // =========================================
  // NAVIGASI LOGIN
  // =========================================
  void _goToLogin(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const LoginScreen(),
      ),
    );
  }

  // =========================================
  // NAVIGASI REGISTRASI
  // =========================================
  void _goToRegister(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const RegisterScreen(),
      ),
    );
  }

  // =========================================
  // BOOKING MEMERLUKAN LOGIN
  // =========================================
  void _goToBooking(BuildContext context) {
    _goToLogin(context);
  }

  // =========================================
  // DETAIL PAKET TANPA LOGIN
  // =========================================
  void _openPackageDetail(
      BuildContext context,
      String packageName,
      ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PackageDetailScreen(
          packageName: packageName,
          isPublicVisitor: true,
        ),
      ),
    );
  }

  // =========================================
  // PANDUAN BOOKING
  // =========================================
  void _openBookingGuide(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const BookingGuideScreen(),
      ),
    );
  }

  // =========================================
  // SCROLL KE BAGIAN PAKET FOTO
  // =========================================
  void _scrollToPackages() {
    final targetContext = _packagesKey.currentContext;

    if (targetContext == null) {
      return;
    }

    Scrollable.ensureVisible(
      targetContext,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeInOut,
      alignment: 0.05,
    );
  }

  // =========================================
  // WIDGET DAFTAR PAKET DARI API
  // =========================================
  Widget _buildPackages() {
    return FutureBuilder<PackagesResult>(
      future: _packagesFuture,
      builder: (context, snapshot) {
        // =====================================
        // LOADING
        // =====================================
        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(
              child: CircularProgressIndicator(
                color: AppColors.primary,
              ),
            ),
          );
        }

        // =====================================
        // ERROR
        // =====================================
        if (snapshot.hasError) {
          return _buildPackageMessage(
            'Gagal memuat paket foto.',
          );
        }

        final result = snapshot.data;

        if (result == null || !result.success) {
          return _buildPackageMessage(
            result?.message ??
                'Gagal mengambil daftar paket.',
          );
        }

        // =====================================
        // PAKET KOSONG
        // =====================================
        if (result.packages.isEmpty) {
          return _buildPackageMessage(
            'Belum ada paket foto yang tersedia.',
          );
        }

        // =====================================
        // DATA PAKET BERHASIL DIMUAT
        // =====================================
        return Column(
          children: result.packages.map((package) {
            return PackageCard(
              // NAMA PAKET DARI DATABASE
              name: package.displayName,

              // HARGA DARI DATABASE
              price: package.formattedPrice,

              // DURASI DARI DATABASE
              duration: package.formattedDuration,

              // DESKRIPSI DARI DATABASE
              features: [
                package.feature,
              ],

              // FOTO YANG DIUNGGAH ADMIN
              imageUrl: package.imageUrl,

              // DETAIL PAKET
              onDetailPressed: () {
                _openPackageDetail(
                  context,
                  package.displayName,
                );
              },

              // BOOKING MEMERLUKAN LOGIN
              onBookingPressed: () {
                _goToBooking(context);
              },
            );
          }).toList(),
        );
      },
    );
  }

  // =========================================
  // PESAN ERROR / DATA KOSONG
  // =========================================
  Widget _buildPackageMessage(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.border,
        ),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.photo_camera_outlined,
            size: 42,
            color: AppColors.primary,
          ),

          const SizedBox(height: 12),

          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.gray,
            ),
          ),

          const SizedBox(height: 16),

          OutlinedButton.icon(
            onPressed: _refreshPackages,
            icon: const Icon(Icons.refresh),
            label: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }

  // =========================================
  // BUILD HALAMAN
  // =========================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,

      // =====================================
      // BODY BERANDA PUBLIK
      // =====================================
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refreshPackages,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // =====================================
                // 1. HEADER PUTIH
                // =====================================
                Container(
                  width: double.infinity,
                  color: AppColors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.camera_alt_outlined,
                        color: AppColors.primary,
                        size: 26,
                      ),

                      const SizedBox(width: 8),

                      const Expanded(
                        child: Text(
                          'Studio\nSelf-Photo',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.black,
                            height: 1.3,
                          ),
                        ),
                      ),

                      // =================================
                      // TOMBOL MASUK
                      // =================================
                      TextButton(
                        onPressed: () {
                          _goToLogin(context);
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.black,
                        ),
                        child: const Text(
                          'Masuk',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),

                      const SizedBox(width: 4),

                      // =================================
                      // TOMBOL DAFTAR
                      // =================================
                      FilledButton(
                        onPressed: () {
                          _goToRegister(context);
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 15,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(9),
                          ),
                        ),
                        child: const Text(
                          'Daftar',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // =====================================
                // 2. BANNER UTAMA
                // =====================================
                Container(
                  width: double.infinity,
                  color: AppColors.heroPink,
                  child: HomeBanner(
                    onBookingPressed: () {
                      _goToBooking(context);
                    },
                  ),
                ),

                // =====================================
                // 3. PAKET FOTO DARI LARAVEL
                // =====================================
                Container(
                  key: _packagesKey,
                  width: double.infinity,
                  color: AppColors.lightPink,
                  padding: const EdgeInsets.fromLTRB(
                    20,
                    30,
                    20,
                    32,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // =================================
                      // JUDUL PAKET FOTO
                      // =================================
                      const Row(
                        mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Paket Foto',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: AppColors.black,
                            ),
                          ),
                          Icon(
                            Icons.auto_awesome_outlined,
                            color: AppColors.primary,
                            size: 24,
                          ),
                        ],
                      ),

                      const SizedBox(height: 18),

                      const Text(
                        'Pilih waktu dan hasil foto '
                            'yang pas untukmu.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.gray,
                        ),
                      ),

                      const SizedBox(height: 16),

                      // =================================
                      // DAFTAR PAKET DINAMIS
                      // =================================
                      _buildPackages(),
                    ],
                  ),
                ),

                // =====================================
                // 4. CARA MUDAH BOOKING
                // =====================================
                BookingStepsSection(
                  onGuidePressed: () {
                    _openBookingGuide(context);
                  },
                ),

                // =====================================
                // 5. REVIEW, KRITIK & SARAN,
                // BANNER HITAM, DAN FOOTER
                // =====================================
                PublicHomeBottomSections(
                  onLoginPressed: () {
                    _goToLogin(context);
                  },

                  // SCROLL KE PAKET FOTO
                  onPackagePressed: () {
                    _scrollToPackages();
                  },

                  // PANDUAN BOOKING
                  onGuidePressed: () {
                    _openBookingGuide(context);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}