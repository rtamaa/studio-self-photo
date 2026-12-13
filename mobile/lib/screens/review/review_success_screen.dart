import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../widgets/customer_bottom_navigation.dart';

import '../booking/booking_history_screen.dart';

// =========================================
// HALAMAN REVIEW BERHASIL
// SIMULASI FRONTEND
// =========================================
class ReviewSuccessScreen extends StatelessWidget {
  final String bookingCode;
  final String packageName;
  final String bookingDetail;
  final int rating;
  final String reviewText;

  const ReviewSuccessScreen({
    super.key,
    this.bookingCode = 'SS-261024-012',
    this.packageName = 'Silver',
    this.bookingDetail =
    '24 Okt 2026 · 11.00–11.20 · Sesi selesai',
    this.rating = 5,
    this.reviewText =
    'Sesi fotonya seru! Bisa bebas berekspresi '
        'bersama sahabat.',
  });

  // =========================================
  // KEMBALI KE RIWAYAT BOOKING
  // =========================================
  void _openBookingHistory(BuildContext context) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => const BookingHistoryScreen(),
      ),
    );
  }

  // =========================================
  // KARTU INFORMASI
  // =========================================
  Widget _buildInformationCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: const Color(0xFFF2B7CD),
        ),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline,
            size: 21,
            color: AppColors.primary,
          ),

          SizedBox(width: 10),

          Expanded(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Text(
                  'Satu booking, satu review',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.black,
                  ),
                ),

                SizedBox(height: 6),

                Text(
                  'Review untuk sesi ini sudah '
                      'dicatat dalam simulasi dan '
                      'tidak perlu dikirim lagi.',
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.5,
                    color: AppColors.gray,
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
  // KARTU REVIEW PENGGUNA
  // =========================================
  Widget _buildReviewCard() {
    final safeRating = rating.clamp(1, 5).toInt();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(17),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: [
          // =====================================
          // STATUS MODERASI
          // =====================================
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 11,
              vertical: 7,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF2D6),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'Menunggu Moderasi',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: Color(0xFF9A741C),
              ),
            ),
          ),

          const SizedBox(height: 18),

          // =====================================
          // KODE DAN PAKET BOOKING
          // =====================================
          Text(
            '$bookingCode · $packageName',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: AppColors.black,
            ),
          ),

          const SizedBox(height: 12),

          Text(
            bookingDetail,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.gray,
              height: 1.5,
            ),
          ),

          const SizedBox(height: 17),

          const Divider(
            color: AppColors.border,
            height: 1,
          ),

          const SizedBox(height: 18),

          // =====================================
          // RATING BINTANG
          // =====================================
          Wrap(
            spacing: 2,
            children: List.generate(5, (index) {
              return Icon(
                index < safeRating
                    ? Icons.star
                    : Icons.star_border,
                color: AppColors.primary,
                size: 29,
              );
            }),
          ),

          const SizedBox(height: 10),

          Text(
            '$safeRating dari 5 · '
                '${safeRating == 5 ? 'Sangat puas' : 'Rating pilihanmu'}',
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.gray,
            ),
          ),

          const SizedBox(height: 17),

          // =====================================
          // ISI REVIEW
          // =====================================
          Text(
            reviewText,
            style: const TextStyle(
              fontSize: 12,
              height: 1.6,
              color: AppColors.black,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,

      // =====================================
      // HEADER PUTIH SESUAI FIGMA
      // =====================================
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: IconButton(
            onPressed: () {
              _openBookingHistory(context);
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
          'Review Pengguna',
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
            padding: const EdgeInsets.fromLTRB(
              20,
              32,
              20,
              28,
            ),
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.center,
              children: [
                // =================================
                // IKON CENTANG PINK
                // =================================
                Container(
                  width: 74,
                  height: 74,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius:
                    BorderRadius.circular(21),
                  ),
                  child: const Icon(
                    Icons.check_circle_outline,
                    size: 39,
                    color: AppColors.primary,
                  ),
                ),

                const SizedBox(height: 23),

                // =================================
                // JUDUL BERHASIL
                // =================================
                const Text(
                  'Terima kasih ceritanya!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppColors.black,
                  ),
                ),

                const SizedBox(height: 18),

                // =================================
                // DESKRIPSI
                // =================================
                const Text(
                  'Review kamu berhasil dikirim. '
                      'Admin akan meninjaunya '
                      'sebelum ditayangkan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.gray,
                    height: 1.6,
                  ),
                ),

                const SizedBox(height: 28),

                // =================================
                // KARTU DETAIL REVIEW
                // =================================
                _buildReviewCard(),

                const SizedBox(height: 20),

                // =================================
                // INFORMASI SATU REVIEW
                // =================================
                _buildInformationCard(),

                const SizedBox(height: 20),

                // =================================
                // KEMBALI KE RIWAYAT
                // =================================
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton(
                    onPressed: () {
                      _openBookingHistory(context);
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.white,
                      foregroundColor: AppColors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                        BorderRadius.circular(11),
                      ),
                    ),
                    child: const Text(
                      'Kembali ke Riwayat Booking',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 17),

                // =================================
                // PENANDA SIMULASI FRONTEND
                // =================================
                const Text(
                  'SIMULASI FRONTEND · '
                      'Review belum dikirim ke server.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    color: AppColors.gray,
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
      // Indeks Booking mengikuti screenshot
      // Figma untuk halaman Review Terkirim.
      bottomNavigationBar:
      const CustomerBottomNavigation(
        selectedIndex: 1,
      ),
    );
  }
}