import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../widgets/customer_bottom_navigation.dart';
import '../home/customer_home_screen.dart';
import 'customer_profile_screen.dart';

// =========================================
// HASIL KRITIK & SARAN - SIMULASI FRONTEND
// Tampilan mengikuti Figma "Saran terkirim".
// Belum menyimpan atau mengirim data ke API.
// =========================================
class FeedbackResultScreen extends StatelessWidget {
  final String customerName;
  final String message;

  const FeedbackResultScreen({
    super.key,
    required this.customerName,
    required this.message,
  });

  void _backToHome(BuildContext context) {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => CustomerHomeScreen(
          fullName: CustomerNavigationSession.fullName,
        ),
      ),
          (route) => false,
    );
  }

  void _backToProfile(BuildContext context) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => CustomerProfileScreen(
          fullName: CustomerNavigationSession.fullName,
        ),
      ),
    );
  }

  Widget _infoCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: const Color(0xFFF2B7CD)),
        borderRadius: BorderRadius.circular(13),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: AppColors.primary, size: 21),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Untuk masukan layanan',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.black,
                  ),
                ),
                SizedBox(height: 7),
                Text(
                  'Butuh bantuan jadwal atau pembayaran? '
                      'Lihat informasi WhatsApp Admin dari Detail Pemesanan.',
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

  Widget _actionButton({
    required String text,
    required VoidCallback onPressed,
    required bool primary,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 49,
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
          text,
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
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: IconButton(
            onPressed: () => _backToProfile(context),
            style: IconButton.styleFrom(
              backgroundColor: AppColors.lightPink,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
            ),
            icon: const Icon(Icons.arrow_back, color: AppColors.black),
          ),
        ),
        title: const Text(
          'Kritik & Saran',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.bold,
            color: AppColors.black,
          ),
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 21),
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
            padding: const EdgeInsets.fromLTRB(20, 32, 20, 28),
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
                    Icons.sms_outlined,
                    size: 38,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 23),
                const Text(
                  'Masukanmu sudah\nterkirim!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                    color: AppColors.black,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 21),
                Text(
                  'Terima kasih, $customerName. Kritik dan saranmu '
                      'membantu kami membuat studio lebih baik.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.6,
                    color: AppColors.gray,
                  ),
                ),
                const SizedBox(height: 29),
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
                        'Kritik & Saran',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.black,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Dari $customerName',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.gray,
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Divider(height: 1, color: AppColors.border),
                      const SizedBox(height: 15),
                      Text(
                        message,
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.5,
                          color: AppColors.black,
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        '✓ Berhasil dikirim',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 19),
                _infoCard(),
                const SizedBox(height: 20),
                _actionButton(
                  text: 'Kembali ke Beranda',
                  primary: true,
                  onPressed: () => _backToHome(context),
                ),
                const SizedBox(height: 15),
                _actionButton(
                  text: 'Kembali ke Profil',
                  primary: false,
                  onPressed: () => _backToProfile(context),
                ),
                const SizedBox(height: 22),
                const Text(
                  'Terima kasih sudah ikut membuat studio lebih baik ♡',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 10, color: AppColors.gray),
                ),
                const SizedBox(height: 10),
                const Text(
                  'SIMULASI FRONTEND · Masukan belum dikirim ke server.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 10, color: AppColors.gray),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: const CustomerBottomNavigation(selectedIndex: 3),
    );
  }
}