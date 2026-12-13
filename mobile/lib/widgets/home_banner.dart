 import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

class HomeBanner extends StatelessWidget {
  const HomeBanner({super.key, required this.onBookingPressed});

  final VoidCallback onBookingPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 24,
        vertical: 36,
      ),
      decoration: const BoxDecoration(
        color: AppColors.heroPink,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Abadikan senyum terbaikmu!',
            style: TextStyle(
              fontSize: 29,
              fontWeight: FontWeight.bold,
              color: AppColors.black,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Buat momen spesialmu lebih berkesan bersama '
                'Studio Self-Photo.',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.black,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: onBookingPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.black,
              foregroundColor: AppColors.white,
              padding: const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 14,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Booking Sekarang'),
          ),
        ],
      ),
    );
  }
}