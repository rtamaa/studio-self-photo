import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';

// =========================================
// TAHAP 7 - OVERLAY KONEKSI MASIH BERMASALAH
// SESUAI FIGMA STUDIO SELF-PHOTO
// =========================================
// Simulasi tampilan frontend: tombol Coba Lagi
// TIDAK melakukan pengecekan server sebenarnya
// dan TIDAK mengirim ulang booking pelanggan.
class BookingConnectionFailedDialog extends StatefulWidget {
  const BookingConnectionFailedDialog({super.key});

  @override
  State<BookingConnectionFailedDialog> createState() =>
      _BookingConnectionFailedDialogState();
}

class _BookingConnectionFailedDialogState
    extends State<BookingConnectionFailedDialog> {
  bool _hasRetried = false;

  // =========================================
  // SIMULASI COBA KONEKSI LAGI
  // =========================================
  void _retry() {
    setState(() {
      _hasRetried = true;
    });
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
              // =====================================
              // IKON KONEKSI TERPUTUS
              // =====================================
              Container(
                width: 56,
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.lightPink,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.wifi_off,
                  size: 31,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 18),

              // =====================================
              // JUDUL DAN DESKRIPSI SESUAI FIGMA
              // =====================================
              const Text(
                'Koneksi Masih Bermasalah',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: AppColors.black,
                ),
              ),
              const SizedBox(height: 13),
              const Text(
                'Kami masih belum dapat terhubung ke server. '
                    'Status booking kamu belum dapat dipastikan.',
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

              // =====================================
              // PERINGATAN DUPLIKASI BOOKING
              // =====================================
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: AppColors.lightPink,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: const Color(0xFFF1B9D0),
                  ),
                ),
                child: const Text(
                  'Jangan mengirim booking ulang dulu. '
                      'Setelah koneksi pulih, periksa Riwayat '
                      'Booking untuk memastikan apakah pesanan '
                      'sudah tercatat.',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.55,
                    color: AppColors.black,
                  ),
                ),
              ),

              // Muncul hanya setelah tombol Coba Lagi ditekan.
              // Tidak mengubah tampilan Figma awal.
              if (_hasRetried) ...[
                const SizedBox(height: 10),
                const Text(
                  'Percobaan simulasi: koneksi masih bermasalah. '
                      'Tidak ada booking baru yang dikirim.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.4,
                    color: AppColors.gray,
                  ),
                ),
              ],
              const SizedBox(height: 16),

              // =====================================
              // TOMBOL PINK COBA LAGI
              // =====================================
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: _retry,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                  child: const Text(
                    'Coba Lagi',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // =====================================
              // TOMBOL PUTIH TUTUP
              // =====================================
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