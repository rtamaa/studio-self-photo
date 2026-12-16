import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../services/booking_service.dart';
import '../../widgets/customer_bottom_navigation.dart';

import '../auth/login_screen.dart';
import '../home/customer_home_screen.dart';
import '../profile/customer_profile_screen.dart';

import 'booking_screen.dart';
import 'booking_history_screen.dart';
import 'booking_schedule_screen.dart';

// ============================================
// DETAIL PAKET FOTO
// DATA DIAMBIL DARI LARAVEL API
// ============================================
class PackageDetailScreen extends StatefulWidget {
  final String packageName;

  // true  = pengunjung belum login
  // false = pelanggan sudah login
  final bool isPublicVisitor;

  const PackageDetailScreen({
    super.key,
    required this.packageName,
    this.isPublicVisitor = false,
  });

  @override
  State<PackageDetailScreen> createState() =>
      _PackageDetailScreenState();
}

class _PackageDetailScreenState
    extends State<PackageDetailScreen> {

  late Future<PackagesResult> _packagesFuture;

  @override
  void initState() {
    super.initState();
    _packagesFuture = BookingService.getPackages();
  }

  // =========================================
  // CARI PAKET BERDASARKAN NAMA / SLUG
  // =========================================
  PhotoPackage? _findPackage(
      List<PhotoPackage> packages,
      ) {
    final requested = widget.packageName
        .trim()
        .toLowerCase()
        .replaceFirst(RegExp(r'^paket\s+'), '');

    for (final package in packages) {
      final displayName =
      package.displayName.trim().toLowerCase();

      final fullName =
      package.name.trim().toLowerCase();

      final slug = package.slug
          .trim()
          .toLowerCase()
          .replaceFirst(RegExp(r'^paket-'), '');

      if (displayName == requested ||
          fullName == requested ||
          slug == requested) {
        return package;
      }
    }

    return null;
  }

  // =========================================
  // REFRESH DATA
  // =========================================
  void _refreshPackage() {
    setState(() {
      _packagesFuture = BookingService.getPackages();
    });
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
  void _onBookingPressed(
      BuildContext context,
      PhotoPackage package,
      ) {
    if (widget.isPublicVisitor) {
      _openLogin(context);
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BookingScheduleScreen(
          initialPackage: package.displayName,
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
    // PENGUNJUNG BELUM LOGIN
    if (widget.isPublicVisitor) {
      if (index == 0) {
        Navigator.popUntil(
          context,
              (route) => route.isFirst,
        );
        return;
      }

      _openLogin(context);
      return;
    }

    // PELANGGAN SUDAH LOGIN

    // BERANDA
    if (index == 0) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => CustomerHomeScreen(
            fullName:
            CustomerNavigationSession.fullName,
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
          builder: (_) =>
          const BookingHistoryScreen(),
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
            fullName:
            CustomerNavigationSession.fullName,
          ),
        ),
      );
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
        crossAxisAlignment:
        CrossAxisAlignment.start,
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

  // =========================================
  // GAMBAR FOTO PAKET
  // =========================================
  Widget _buildPackageImage(String? imageUrl) {
    final hasImage =
        imageUrl != null && imageUrl.trim().isNotEmpty;

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        width: double.infinity,
        height: 210,
        child: hasImage
            ? Image.network(
          imageUrl,
          fit: BoxFit.cover,
          loadingBuilder:
              (context, child, progress) {
            if (progress == null) {
              return child;
            }

            return const Center(
              child: CircularProgressIndicator(
                color: AppColors.primary,
              ),
            );
          },
          errorBuilder:
              (context, error, stackTrace) {
            return _buildImagePlaceholder();
          },
        )
            : _buildImagePlaceholder(),
      ),
    );
  }

  // =========================================
  // GAMBAR DEFAULT
  // =========================================
  Widget _buildImagePlaceholder() {
    return Container(
      color: const Color(0xFFF5BDD3),
      child: const Center(
        child: Icon(
          Icons.photo_camera_outlined,
          size: 60,
          color: AppColors.primary,
        ),
      ),
    );
  }

  // =========================================
  // MEMBERSIHKAN HTML DESKRIPSI LARAVEL
  // =========================================
  String _cleanDescription(String description) {
    return description
        .replaceAll(
      RegExp(r'</(p|div|li|br|h[1-6])>',
          caseSensitive: false),
      ' ',
    )
        .replaceAll(
      RegExp(r'<[^>]*>'),
      ' ',
    )
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  // =========================================
  // TAMPILAN PESAN ERROR
  // =========================================
  Widget _buildMessage(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.info_outline,
              size: 46,
              color: AppColors.primary,
            ),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.black,
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _refreshPackage,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================
  // KONTEN DETAIL PAKET
  // =========================================
  Widget _buildPackageContent(
      BuildContext context,
      PhotoPackage package,
      ) {
    final name = package.displayName;
    final price = package.formattedPrice;
    final duration = package.formattedDuration;

    final description = _cleanDescription(
      package.description.isNotEmpty
          ? package.description
          : package.shortDescription,
    );

    final roomName = package.roomName.trim();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        20,
        20,
        20,
        32,
      ),
      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: [
          // =================================
          // FOTO PAKET DARI ADMIN
          // =================================
          _buildPackageImage(package.imageUrl),

          const SizedBox(height: 18),

          // =================================
          // KARTU PINK DETAIL PAKET
          // =================================
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: const Color(0xFFF5BDD3),
              borderRadius:
              BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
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

                // NAMA PAKET DARI API
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    color: AppColors.black,
                  ),
                ),

                const SizedBox(height: 20),

                // HARGA DARI API
                Text(
                  price,
                  style: const TextStyle(
                    fontSize: 29,
                    fontWeight: FontWeight.bold,
                    color: AppColors.black,
                  ),
                ),

                const SizedBox(height: 20),

                // DESKRIPSI DARI ADMIN
                Text(
                  description.isNotEmpty
                      ? description
                      : 'Informasi paket foto.',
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
          // KARTU PUTIH INFORMASI PAKET
          // =================================
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius:
              BorderRadius.circular(17),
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

                // DURASI ASLI DARI DATABASE
                _buildFeature(
                  icon: Icons.access_time_outlined,
                  text: '$duration sesi foto',
                ),

                // RINGKASAN PAKET DARI ADMIN
                if (package.shortDescription
                    .trim()
                    .isNotEmpty)
                  _buildFeature(
                    icon: Icons.photo_library_outlined,
                    text: package.shortDescription,
                  ),

                const Divider(
                  color: AppColors.border,
                  height: 25,
                ),

                // INFORMASI RUANGAN
                Row(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Penempatan',
                      style: TextStyle(
                        color: AppColors.gray,
                        fontSize: 12,
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: Text(
                        roomName.isNotEmpty
                            ? roomName
                            : 'Ruangan sesuai paket',
                        textAlign: TextAlign.right,
                        style: const TextStyle(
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
                  'Ruangan ditentukan sesuai '
                      'paket yang dipilih. '
                      'Silakan memilih tanggal '
                      'dan jam sesi foto.',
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
                _onBookingPressed(
                  context,
                  package,
                );
              },
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.black,
                foregroundColor: AppColors.white,
                shape: RoundedRectangleBorder(
                  borderRadius:
                  BorderRadius.circular(11),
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

          Center(
            child: Text(
              widget.isPublicVisitor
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
    );
  }

  // =========================================
  // BUILD HALAMAN DETAIL
  // =========================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,

      // =====================================
      // HEADER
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
                borderRadius:
                BorderRadius.circular(10),
              ),
            ),
            icon: const Icon(
              Icons.arrow_back,
              color: AppColors.black,
            ),
          ),
        ),

        title: Text(
          'Detail Paket ${widget.packageName}',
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
      // BODY
      // =====================================
      body: SafeArea(
        child: Container(
          width: double.infinity,
          height: double.infinity,
          color: AppColors.lightPink,

          child: FutureBuilder<PackagesResult>(
            future: _packagesFuture,
            builder: (context, snapshot) {
              // LOADING
              if (snapshot.connectionState ==
                  ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.primary,
                  ),
                );
              }

              // ERROR
              if (snapshot.hasError) {
                return _buildMessage(
                  'Terjadi kesalahan saat '
                      'mengambil detail paket.',
                );
              }

              final result = snapshot.data;

              if (result == null || !result.success) {
                return _buildMessage(
                  result?.message ??
                      'Gagal mengambil detail paket.',
                );
              }

              final package = _findPackage(
                result.packages,
              );

              if (package == null) {
                return _buildMessage(
                  'Paket ${widget.packageName} '
                      'tidak ditemukan.',
                );
              }

              return _buildPackageContent(
                context,
                package,
              );
            },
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
              _onNavigationTapped(
                context,
                index,
              );
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(
                  Icons.home_outlined,
                ),
                selectedIcon: Icon(
                  Icons.home,
                ),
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
                icon: Icon(
                  Icons.history,
                ),
                selectedIcon: Icon(
                  Icons.history,
                ),
                label: 'Riwayat',
              ),
              NavigationDestination(
                icon: Icon(
                  Icons.person_outline,
                ),
                selectedIcon: Icon(
                  Icons.person,
                ),
                label: 'Profil',
              ),
            ],
          ),
        ),
      ),
    );
  }
}