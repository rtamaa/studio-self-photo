import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../widgets/customer_bottom_navigation.dart';
import '../booking/booking_history_screen.dart';

// =========================================
// REVIEW GANDA DITOLAK - SIMULASI FRONTEND
// Sesuai Figma "Review ganda ditolak"
// =========================================
class ReviewAlreadySubmittedScreen extends StatelessWidget {
  final String bookingCode;
  final String packageName;
  final String bookingDetail;

  const ReviewAlreadySubmittedScreen({
    super.key,
    required this.bookingCode,
    required this.packageName,
    required this.bookingDetail,
  });

  void _openBookingHistory(BuildContext context) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => const BookingHistoryScreen(),
      ),
    );
  }

  Widget _buildPreviousReviewCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 19),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFFE7F6EE),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'Sudah direview',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: Color(0xFF237D62),
              ),
            ),
          ),
          const SizedBox(height: 17),
          Text(
            '$bookingCode · $packageName',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: AppColors.black,
            ),
          ),
          const SizedBox(height: 13),
          Text(
            bookingDetail,
            style: const TextStyle(
              fontSize: 11,
              height: 1.5,
              color: AppColors.gray,
            ),
          ),
          const SizedBox(height: 15),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 17),
          const Text(
            'Review sebelumnya tetap tersimpan',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.black,
            ),
          ),
          const SizedBox(height: 11),
          const Text(
            'Tidak ada perubahan atau penimpaan pada review '
                'yang sudah kamu kirim.',
            style: TextStyle(
              fontSize: 11,
              height: 1.6,
              color: AppColors.gray,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFEAB3C9)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: AppColors.primary, size: 20),
          SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ingin berbagi cerita sesi lain?',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.black,
                  ),
                ),
                SizedBox(height: 7),
                Text(
                  'Pilih booking selesai lain yang memenuhi syarat '
                      'dan belum direview dari Riwayat Booking.',
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.6,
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

  Widget _buildButton({
    required String title,
    required VoidCallback onPressed,
    required bool primary,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: primary ? AppColors.primary : AppColors.white,
          foregroundColor: primary ? AppColors.white : AppColors.black,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
        ),
        child: Text(
          title,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: IconButton(
            onPressed: () => _openBookingHistory(context),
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
            child: Icon(Icons.camera_alt_outlined, color: AppColors.black),
          ),
        ],
      ),
      body: SafeArea(
        child: Container(
          width: double.infinity,
          height: double.infinity,
          color: AppColors.lightPink,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 34, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 74,
                  height: 74,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(21),
                  ),
                  child: const Icon(
                    Icons.error_outline,
                    size: 39,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 23),
                const Text(
                  'Booking ini sudah direview',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppColors.black,
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Review kedua tidak dikirim. Satu review saja untuk '
                      'setiap booking yang memenuhi syarat.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.6,
                    color: AppColors.gray,
                  ),
                ),
                const SizedBox(height: 30),
                _buildPreviousReviewCard(),
                const SizedBox(height: 19),
                _buildInfoCard(),
                const SizedBox(height: 19),
                _buildButton(
                  title: 'Pilih Booking Lain',
                  primary: true,
                  onPressed: () => _openBookingHistory(context),
                ),
                const SizedBox(height: 17),
                _buildButton(
                  title: 'Kembali ke Riwayat Booking',
                  primary: false,
                  onPressed: () => _openBookingHistory(context),
                ),
              ],
            ),
          ),
        ),
      ),
      // Tab Riwayat aktif, sesuai Figma.
      bottomNavigationBar: const CustomerBottomNavigation(selectedIndex: 2),
    );
  }
}