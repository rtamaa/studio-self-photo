import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../services/booking_service.dart';

import 'booking_screen.dart';

// ============================================
// PANDUAN BOOKING STUDIO SELF-PHOTO
// ============================================
class BookingGuideScreen extends StatefulWidget {
  const BookingGuideScreen({super.key});

  @override
  State<BookingGuideScreen> createState() =>
      _BookingGuideScreenState();
}

class _BookingGuideScreenState
    extends State<BookingGuideScreen> {

  // =========================================
  // DATA PAKET DARI LARAVEL API
  // =========================================
  late Future<PackagesResult> _packagesFuture;

  @override
  void initState() {
    super.initState();

    _packagesFuture = BookingService.getPackages();
  }

  // =========================================
  // MEMUAT ULANG DATA PAKET
  // =========================================
  void _refreshPackages() {
    setState(() {
      _packagesFuture = BookingService.getPackages();
    });
  }

  // =========================================
  // INFORMASI SATU PAKET
  // =========================================
  Widget _packageInfo(PhotoPackage package) {
    final description = package.shortDescription
        .trim()
        .isNotEmpty
        ? package.shortDescription.trim()
        : package.feature;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // NAMA DAN HARGA
          Text(
            '${package.displayName} · '
                '${package.formattedPrice}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: AppColors.black,
            ),
          ),

          const SizedBox(height: 5),

          // DURASI
          Row(
            children: [
              const Icon(
                Icons.schedule_outlined,
                size: 14,
                color: AppColors.primary,
              ),

              const SizedBox(width: 5),

              Text(
                package.formattedDuration,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.gray,
                ),
              ),
            ],
          ),

          if (description.isNotEmpty) ...[
            const SizedBox(height: 5),

            Text(
              description,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.gray,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // =========================================
  // PESAN GAGAL MEMUAT DATA
  // =========================================
  Widget _packageError(String message) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.error_outline,
              color: AppColors.primary,
              size: 20,
            ),

            const SizedBox(width: 8),

            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.gray,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        OutlinedButton.icon(
          onPressed: _refreshPackages,
          icon: const Icon(Icons.refresh),
          label: const Text('Coba Lagi'),
        ),
      ],
    );
  }

  // =========================================
  // DAFTAR PAKET DINAMIS DARI LARAVEL
  // =========================================
  Widget _buildPackageList() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: FutureBuilder<PackagesResult>(
        future: _packagesFuture,
        builder: (context, snapshot) {

          // LOADING
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(12),
                child: CircularProgressIndicator(
                  color: AppColors.primary,
                ),
              ),
            );
          }

          // ERROR
          if (snapshot.hasError) {
            return _packageError(
              'Terjadi kesalahan saat memuat paket.',
            );
          }

          final result = snapshot.data;

          if (result == null || !result.success) {
            return _packageError(
              result?.message ??
                  'Gagal mengambil daftar paket.',
            );
          }

          // DATA KOSONG
          if (result.packages.isEmpty) {
            return const Text(
              'Belum ada paket foto tersedia.',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.gray,
              ),
            );
          }

          // DAFTAR PAKET DARI DATABASE
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final package in result.packages)
                _packageInfo(package),

              const SizedBox(height: 2),

              const Text(
                'Harga dan informasi paket mengikuti '
                    'data terbaru dari studio.',
                style: TextStyle(
                  fontSize: 10,
                  color: AppColors.gray,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // =========================================
  // LANGKAH PANDUAN BOOKING
  // =========================================
  Widget _guideStep({
    required int number,
    required String title,
    required String description,
    Widget? extra,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 28,
            child: Text(
              '$number',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
          ),

          const SizedBox(width: 8),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.black,
                  ),
                ),

                const SizedBox(height: 8),

                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.gray,
                    height: 1.5,
                  ),
                ),

                if (extra != null) ...[
                  const SizedBox(height: 12),
                  extra,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =========================================
  // TOMBOL BOOKING SEKARANG
  // =========================================
  void _goToBooking(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const BookingScreen(),
      ),
    );
  }

  // =========================================
  // NAVIGASI BAWAH
  // =========================================
  void _onNavigationTapped(
      BuildContext context,
      int index,
      ) {
    if (index == 1) {
      _goToBooking(context);
      return;
    }

    if (index == 0) {
      Navigator.popUntil(
        context,
            (route) => route.isFirst,
      );
      return;
    }

    const menuNames = [
      'Beranda',
      'Booking',
      'Riwayat',
      'Profil',
    ];

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Gunakan menu ${menuNames[index]} '
              'melalui halaman utama.',
        ),
      ),
    );
  }

  // =========================================
  // TAMPILAN UTAMA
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
            onPressed: () =>
                Navigator.maybePop(context),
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
          'Panduan Booking',
          style: TextStyle(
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
      // ISI PANDUAN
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
                // BANNER PANDUAN
                // =================================
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5BDD3),
                    borderRadius: BorderRadius.circular(18),
                  ),

                  child: const Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.event_available_outlined,
                        color: AppColors.black,
                        size: 30,
                      ),

                      SizedBox(height: 22),

                      Text(
                        'Dari pilih paket\n'
                            'sampai jepret!',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: AppColors.black,
                          height: 1.2,
                        ),
                      ),

                      SizedBox(height: 12),

                      Text(
                        'Ikuti langkah sederhana ini '
                            'untuk sesi fotomu.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.gray,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                // =================================
                // 1. PILIH PAKET
                // =================================
                _guideStep(
                  number: 1,
                  title: 'Pilih paket foto',
                  description:
                  'Pilih paket yang sesuai dengan '
                      'kebutuhanmu. Ruangan akan ditetapkan '
                      'otomatis berdasarkan paket yang dipilih.',

                  // DATA PAKET DARI LARAVEL
                  extra: _buildPackageList(),
                ),

                // =================================
                // 2. PILIH TANGGAL DAN WAKTU
                // =================================
                _guideStep(
                  number: 2,
                  title: 'Pilih tanggal & waktu',
                  description:
                  'Login untuk booking. Pilih tanggal '
                      'dan slot yang tersedia. Slot akan '
                      'divalidasi ulang untuk mencegah '
                      'booking ganda. Slot ruangan yang '
                      'sedang dalam pemeliharaan diblokir.',
                ),

                // =================================
                // 3. PERMINTAAN KHUSUS
                // =================================
                _guideStep(
                  number: 3,
                  title: 'Isi Permintaan Khusus '
                      '(jika diperlukan)',
                  description:
                  'Tulis permintaan khusus bila '
                      'diperlukan. Kolom ini opsional.',
                ),

                // =================================
                // 4. BOOKING SEKARANG
                // =================================
                _guideStep(
                  number: 4,
                  title: 'Tekan Booking Sekarang',
                  description:
                  'Periksa paket, tanggal, dan jam. '
                      'Tekan Booking Sekarang; jadwal '
                      'diperiksa ulang sebelum booking dibuat.',
                ),

                // =================================
                // 5. KODE BOOKING DAN STATUS
                // =================================
                _guideStep(
                  number: 5,
                  title: 'Lihat Kode Booking & Status',
                  description:
                  'Setelah booking berhasil, simpan '
                      'kode booking unikmu. Status awal: '
                      'Menunggu Pembayaran.',
                ),

                // =================================
                // 6. TRANSFER MANUAL
                // =================================
                _guideStep(
                  number: 6,
                  title: 'Transfer ke Rekening Studio',
                  description:
                  'Buka Detail Pemesanan, pastikan '
                      'data rekening studio sudah tersedia, '
                      'lalu transfer manual sesuai total '
                      'tagihan.',
                ),

                // =================================
                // 7. BUKTI TRANSFER
                // =================================
                _guideStep(
                  number: 7,
                  title: 'Kirim Bukti Transfer '
                      'via WhatsApp Admin',
                  description:
                  'Kirim bukti transfer langsung ke '
                      'WhatsApp Admin bersama kode booking. '
                      'Verifikasi pembayaran dan '
                      'pengelolaan admin tetap melalui '
                      'dashboard web.',
                ),

                // =================================
                // 8. KONFIRMASI ADMIN
                // =================================
                _guideStep(
                  number: 8,
                  title: 'Tunggu Konfirmasi Admin',
                  description:
                  'Pantau Menunggu Pembayaran, '
                      'Menunggu Konfirmasi Admin, dan '
                      'Dikonfirmasi sesuai pembaruan '
                      'dari admin. Membuka WhatsApp '
                      'tidak mengubah status otomatis.',
                ),

                // =================================
                // 9. REVIEW PENGGUNA
                // =================================
                _guideStep(
                  number: 9,
                  title: 'Bagikan review setelah sesi',
                  description:
                  'Setelah sesi fotografi selesai '
                      'dan booking memenuhi syarat, '
                      'kirim maksimal satu review. '
                      'Review ditinjau admin sebelum '
                      'dipublikasikan.',
                ),

                // =================================
                // INFORMASI KEBIJAKAN
                // =================================
                const Row(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: AppColors.primary,
                      size: 20,
                    ),

                    SizedBox(width: 10),

                    Expanded(
                      child: Text(
                        'Booking Dikonfirmasi tidak dapat '
                            'dibatalkan melalui aplikasi '
                            'pelanggan. Status lain mengikuti '
                            'kebijakan studio. Data akun dan '
                            'riwayat booking bersifat pribadi, '
                            'akses hanya setelah login.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.black,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 28),

                // =================================
                // TOMBOL BOOKING SEKARANG
                // =================================
                SizedBox(
                  width: double.infinity,
                  height: 50,

                  child: FilledButton(
                    onPressed: () =>
                        _goToBooking(context),

                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.black,
                      foregroundColor: AppColors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                        BorderRadius.circular(11),
                      ),
                    ),

                    child: const Text(
                      'Booking Sekarang',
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

            onDestinationSelected: (index) =>
                _onNavigationTapped(context, index),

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