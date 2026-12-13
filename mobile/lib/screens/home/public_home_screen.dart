import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../widgets/home_banner.dart';
import '../../widgets/package_card.dart';
import '../../widgets/booking_steps_section.dart';
import '../../widgets/public_home_bottom_sections.dart';

import '../auth/login_screen.dart';
import '../auth/register_screen.dart';
import '../booking/booking_guide_screen.dart';
import '../booking/package_detail_screen.dart';

class PublicHomeScreen extends StatelessWidget {
  const PublicHomeScreen({super.key});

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
  // DETAIL PAKET BISA DILIHAT TANPA LOGIN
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

          // PENTING:
          // Pengunjung publik wajib login
          // sebelum memilih jadwal booking.
          isPublicVisitor: true,
        ),
      ),
    );
  }

  // =========================================
  // PANDUAN BISA DILIHAT TANPA LOGIN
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
  // SCROLL MENUJU BAGIAN PAKET FOTO
  // =========================================
  void _scrollToPackages(GlobalKey packagesKey) {
    final targetContext = packagesKey.currentContext;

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

  @override
  Widget build(BuildContext context) {
    // Key untuk tombol "Pilih Paket Foto"
    // pada banner hitam dan footer.
    final GlobalKey packagesKey = GlobalKey();

    return Scaffold(
      backgroundColor: AppColors.white,

      // =====================================
      // BODY BERANDA PUBLIK
      // =====================================
      body: SafeArea(
        child: SingleChildScrollView(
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
              // 3. PAKET FOTO
              // =====================================
              Container(
                key: packagesKey,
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
                    // PAKET SILVER
                    // =================================
                    PackageCard(
                      name: 'Silver',
                      price: 'Rp150.000',
                      duration: '20 menit',
                      features: const [
                        '5 hasil edit terbaik',
                      ],
                      onDetailPressed: () {
                        _openPackageDetail(
                          context,
                          'Silver',
                        );
                      },
                      onBookingPressed: () {
                        _goToBooking(context);
                      },
                    ),

                    // =================================
                    // PAKET GOLD
                    // =================================
                    PackageCard(
                      name: 'Gold',
                      price: 'Rp250.000',
                      duration: '40 menit',
                      features: const [
                        '10 hasil edit terbaik',
                        '1 frame foto',
                      ],
                      onDetailPressed: () {
                        _openPackageDetail(
                          context,
                          'Gold',
                        );
                      },
                      onBookingPressed: () {
                        _goToBooking(context);
                      },
                    ),

                    // =================================
                    // PAKET PLATINUM
                    // =================================
                    PackageCard(
                      name: 'Platinum',
                      price: 'Rp350.000',
                      duration: '60 menit',
                      features: const [
                        '15 hasil edit terbaik',
                        '1 album foto',
                        '2 frame foto',
                      ],
                      onDetailPressed: () {
                        _openPackageDetail(
                          context,
                          'Platinum',
                        );
                      },
                      onBookingPressed: () {
                        _goToBooking(context);
                      },
                    ),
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
                // Tombol Login untuk Kirim
                onLoginPressed: () {
                  _goToLogin(context);
                },

                // Tombol Pilih Paket Foto
                // scroll ke daftar paket.
                onPackagePressed: () {
                  _scrollToPackages(packagesKey);
                },

                // Tombol Panduan Booking
                onGuidePressed: () {
                  _openBookingGuide(context);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}