import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../widgets/customer_bottom_navigation.dart';
import 'booking_history_screen.dart';
import 'booking_connection_restored_dialog.dart';
import 'booking_connection_failed_dialog.dart';

// =========================================
// TAHAP 5 - HALAMAN GANGGUAN JARINGAN
// SESUAI DESAIN FIGMA STUDIO SELF-PHOTO
// =========================================
// Halaman ini adalah simulasi frontend.
// Tidak memeriksa koneksi sungguhan, dan
// tidak mengirim ulang booking pelanggan.
class BookingConnectionScreen extends StatelessWidget {
  // =========================================
  // MODE TES SIMULASI KONEKSI
  // true  = overlay Koneksi Masih Bermasalah (Tahap 7)
  // false = overlay Koneksi Kembali Tersedia (Tahap 6)
  // Tidak melakukan pengecekan jaringan sungguhan.
  // =========================================
  static const bool testKoneksiMasihGagal = true;

  final String packageName;
  final String price;
  final String date;
  final String time;

  const BookingConnectionScreen({
    super.key,
    this.packageName = 'Gold',
    this.price = 'Rp250.000',
    this.date = 'Sabtu, 14 Nov 2026',
    this.time = '14.00–14.40',
  });

  // =========================================
  // NAVIGASI MENUJU RIWAYAT BOOKING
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
  // TAHAP 6 & 7 - OVERLAY HASIL SIMULASI KONEKSI
  // =========================================
  // Gunakan testKoneksiMasihGagal untuk memilih
  // overlay yang hendak dilihat di emulator.
  // Tidak memeriksa server atau mengirim booking.
  void _retryConnection(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => testKoneksiMasihGagal
          ? const BookingConnectionFailedDialog()
          : const BookingConnectionRestoredDialog(),
    );
  }

  // =========================================
  // BARIS INFORMASI PILIHAN TERAKHIR
  // =========================================
  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 76,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.gray,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================
  // TOMBOL SESUAI FIGMA
  // =========================================
  Widget _actionButton({
    required String label,
    required VoidCallback onPressed,
    bool primary = false,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 51,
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
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
          ),
        ),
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
            onPressed: () => Navigator.maybePop(context),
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
          'Booking',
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
            padding: const EdgeInsets.fromLTRB(20, 32, 20, 30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // IKON KONEKSI TERPUTUS
                Container(
                  width: 74,
                  height: 74,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(21),
                  ),
                  child: const Icon(
                    Icons.wifi_off,
                    size: 36,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 23),

                const Text(
                  'Koneksi terputus',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                    color: AppColors.black,
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Kami belum dapat memastikan apakah booking '
                      'kamu sudah dibuat. Jangan langsung mengirim '
                      'ulang, ya.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.6,
                    color: AppColors.gray,
                  ),
                ),
                const SizedBox(height: 30),

                // KARTU PILIHAN TERAKHIR
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Pilihan terakhirmu',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.black,
                        ),
                      ),
                      const SizedBox(height: 20),
                      _summaryRow('Paket', '$packageName · $price'),
                      _summaryRow('Tanggal', date),
                      _summaryRow('Waktu', time),
                      const Divider(
                        color: AppColors.border,
                        height: 20,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Ini ringkasan pilihan, bukan bukti '
                            'pemesanan. Status dan kode booking '
                            'belum dapat dimuat.',
                        style: TextStyle(
                          fontSize: 11,
                          height: 1.5,
                          color: AppColors.gray,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 19),

                // INFORMASI PENCEGAHAN DUPLIKASI
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFFF1B9D0),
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
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Cek riwayat sebelum mencoba lagi',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppColors.black,
                              ),
                            ),
                            SizedBox(height: 7),
                            Text(
                              'Setelah koneksi pulih, periksa '
                                  'Riwayat Booking. Jika pesanan '
                                  'sudah ada, buka detailnya. '
                                  'Ulangi booking hanya jika belum tercatat.',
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
                ),
                const SizedBox(height: 20),

                _actionButton(
                  label: 'Cek Riwayat Booking',
                  onPressed: () => _openBookingHistory(context),
                ),
                const SizedBox(height: 15),
                _actionButton(
                  label: 'Coba Sambungkan Lagi',
                  primary: true,
                  onPressed: () => _retryConnection(context),
                ),
                const SizedBox(height: 15),
                const Text(
                  'Menyambungkan ulang tidak mengirim booking baru. '
                      'Simulasi kondisi jaringan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    height: 1.5,
                    color: AppColors.gray,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),

      // =====================================
      // BOTTOM NAVIGATION PELANGGAN
      // =====================================
      bottomNavigationBar: const CustomerBottomNavigation(
        selectedIndex: 1,
      ),
    );
  }
}