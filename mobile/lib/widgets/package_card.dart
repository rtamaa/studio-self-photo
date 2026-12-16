
import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

class PackageCard extends StatelessWidget {
  const PackageCard({
    super.key,
    required this.name,
    required this.price,
    required this.duration,
    required this.features,
    required this.onDetailPressed,
    required this.onBookingPressed,
    this.imageUrl,
  });

  final String name;
  final String price;
  final String duration;
  final List<String> features;

  // URL foto paket dari Laravel API.
  final String? imageUrl;

  final VoidCallback onDetailPressed;
  final VoidCallback onBookingPressed;

  @override
  Widget build(BuildContext context) {
    final hasImage = imageUrl != null &&
        imageUrl!.trim().isNotEmpty;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // =====================================
          // FOTO PAKET
          // =====================================
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: double.infinity,
              height: 180,
              child: hasImage
                  ? Image.network(
                imageUrl!,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return _buildPlaceholder();
                },
                loadingBuilder: (context, child, progress) {
                  if (progress == null) {
                    return child;
                  }

                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                },
              )
                  : _buildPlaceholder(),
            ),
          ),

          const SizedBox(height: 16),

          // =====================================
          // NAMA PAKET
          // =====================================
          Text(
            name,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.black,
            ),
          ),

          const SizedBox(height: 8),

          // =====================================
          // HARGA
          // =====================================
          Text(
            price,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),

          const SizedBox(height: 8),

          // =====================================
          // DURASI
          // =====================================
          Row(
            children: [
              const Icon(
                Icons.schedule,
                size: 17,
                color: AppColors.gray,
              ),
              const SizedBox(width: 6),
              Text(
                duration,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.gray,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // =====================================
          // FASILITAS
          // =====================================
          ...features.map(
                (feature) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.check_circle,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      feature,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.black,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // =====================================
          // TOMBOL
          // =====================================
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onDetailPressed,
                  child: const Text('Detail'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: onBookingPressed,
                  child: const Text('Booking'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Tampilan ketika paket belum memiliki foto
  // atau gambar gagal dimuat.
  Widget _buildPlaceholder() {
    return Container(
      color: AppColors.lightPink,
      child: const Center(
        child: Icon(
          Icons.photo_camera_outlined,
          size: 48,
          color: AppColors.primary,
        ),
      ),
    );
  }
}