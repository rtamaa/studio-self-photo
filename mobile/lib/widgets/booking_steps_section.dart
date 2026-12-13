import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

class BookingStepsSection extends StatelessWidget {
  final VoidCallback onGuidePressed;

  const BookingStepsSection({
    super.key,
    required this.onGuidePressed,
  });

  Widget _step({
    required int number,
    required String title,
    required String description,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 23),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.lightPink,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$number',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.black,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.gray,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.white,
      padding: const EdgeInsets.fromLTRB(
        20,
        30,
        20,
        30,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Cara Mudah Booking',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.black,
            ),
          ),

          const SizedBox(height: 25),

          _step(
            number: 1,
            title: 'Pilih paket favorit',
            description: 'Silver, Gold, atau Platinum.',
          ),

          _step(
            number: 2,
            title: 'Tentukan jadwal',
            description: 'Pilih tanggal dan jam yang tersedia.',
          ),

          _step(
            number: 3,
            title: 'Booking & transfer manual',
            description:
            'Permintaan khusus opsional. '
                'Cek ringkasan, buat booking, '
                'lalu transfer dan kirim bukti '
                'langsung ke WhatsApp Admin.',
          ),

          _step(
            number: 4,
            title: 'Datang & berekspresi',
            description:
            'Cek konfirmasi di Riwayat Booking.',
          ),

          // =================================
          // LINK PANDUAN LENGKAP
          // =================================
          InkWell(
            onTap: onGuidePressed,
            borderRadius: BorderRadius.circular(8),
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Lihat panduan lengkap',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  SizedBox(width: 6),
                  Icon(
                    Icons.arrow_forward,
                    color: AppColors.primary,
                    size: 17,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}