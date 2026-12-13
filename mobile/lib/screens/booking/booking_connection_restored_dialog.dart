import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import 'booking_history_screen.dart';

// =========================================
// TAHAP 6 - OVERLAY KONEKSI KEMBALI TERSEDIA
// SESUAI FIGMA STUDIO SELF-PHOTO
// =========================================
// Hanya simulasi tampilan; bukan hasil
// pemeriksaan jaringan atau server sungguhan.
class BookingConnectionRestoredDialog extends StatelessWidget {
  const BookingConnectionRestoredDialog({super.key});

  void _openBookingHistory(BuildContext context) {
    final navigator = Navigator.of(context, rootNavigator: true);
    navigator.pop();
    navigator.pushReplacement(
      MaterialPageRoute(
        builder: (_) => const BookingHistoryScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      backgroundColor: AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Ikon Wi-Fi pink di dalam kotak rounded.
              Container(
                width: 56,
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.lightPink,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.wifi,
                  size: 31,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 18),

              const Text(
                'Koneksi Kembali Tersedia',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: AppColors.black,
                ),
              ),
              const SizedBox(height: 13),

              const Text(
                'Koneksi berhasil dipulihkan. Silakan periksa '
                    'Riwayat Booking untuk memastikan apakah '
                    'pemesanan sudah tercatat.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.55,
                  color: AppColors.gray,
                ),
              ),
              const SizedBox(height: 15),

              const Text(
                'Simulasi – bukan pemeriksaan koneksi aktual.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.gray,
                ),
              ),
              const SizedBox(height: 18),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: () => _openBookingHistory(context),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                  child: const Text(
                    'Cek Riwayat Booking',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.white,
                    foregroundColor: AppColors.black,
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                  child: const Text(
                    'Tutup',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}