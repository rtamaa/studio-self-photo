import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

class PublicHomeBottomSections extends StatefulWidget {
  final VoidCallback onLoginPressed;
  final VoidCallback onPackagePressed;
  final VoidCallback onGuidePressed;

  const PublicHomeBottomSections({
    super.key,
    required this.onLoginPressed,
    required this.onPackagePressed,
    required this.onGuidePressed,
  });

  @override
  State<PublicHomeBottomSections> createState() =>
      _PublicHomeBottomSectionsState();
}

class _PublicHomeBottomSectionsState
    extends State<PublicHomeBottomSections> {
  // Untuk menuju bagian Kritik & Saran dari footer.
  final GlobalKey _feedbackSectionKey = GlobalKey();

  // =========================================
  // TOMBOL PINK
  // =========================================
  Widget _pinkButton({
    required String label,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 49,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  // =========================================
  // KARTU CONTOH REVIEW
  // =========================================
  Widget _reviewCard({
    required String review,
    required String author,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 13),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '★★★★★',
            style: TextStyle(
              fontSize: 19,
              letterSpacing: 1.5,
              color: AppColors.primary,
            ),
          ),

          const SizedBox(height: 10),

          Text(
            review,
            style: const TextStyle(
              color: AppColors.black,
              fontSize: 12,
              height: 1.5,
            ),
          ),

          const SizedBox(height: 10),

          Text(
            '$author · Contoh ulasan disetujui',
            style: const TextStyle(
              color: AppColors.black,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // =========================================
  // REVIEW PENGGUNA
  // UNTUK PENGUNJUNG BELUM LOGIN
  // =========================================
  Widget _buildReviews() {
    return Container(
      width: double.infinity,
      color: const Color(0xFFF5BDD3),
      padding: const EdgeInsets.fromLTRB(
        20,
        29,
        20,
        23,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Review Pengguna',
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
              color: AppColors.black,
            ),
          ),

          const SizedBox(height: 17),

          _reviewCard(
            review:
            'Bisa foto santai tanpa canggung. '
                'Hasilnya jadi kenangan manis!',
            author: 'Alya R.',
          ),

          _reviewCard(
            review:
            'Booking mudah, waktunya jelas. '
                'Seru buat foto bareng sahabat.',
            author: 'Dimas P.',
          ),
        ],
      ),
    );
  }

  // =========================================
  // KRITIK & SARAN
  // KHUSUS PUBLIC - WAJIB LOGIN
  // =========================================
  Widget _buildFeedback() {
    return Container(
      key: _feedbackSectionKey,
      width: double.infinity,
      color: AppColors.white,
      padding: const EdgeInsets.fromLTRB(
        20,
        30,
        20,
        28,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Kritik & Saran',
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
              color: AppColors.black,
            ),
          ),

          const SizedBox(height: 16),

          const Text(
            'Masuk terlebih dahulu untuk '
                'mengirim kritik atau saran.',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.gray,
              height: 1.5,
            ),
          ),

          const SizedBox(height: 18),

          const Text(
            'Pesan kamu',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.black,
            ),
          ),

          const SizedBox(height: 9),

          // =================================
          // INPUT DISABLED KARENA BELUM LOGIN
          // =================================
          TextField(
            enabled: false,
            minLines: 4,
            maxLines: 4,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.black,
            ),
            decoration: InputDecoration(
              hintText:
              'Login diperlukan untuk mengirim pesan.',
              hintStyle: const TextStyle(
                fontSize: 11,
                color: AppColors.gray,
              ),
              filled: true,
              fillColor: AppColors.white,
              contentPadding: const EdgeInsets.all(13),
              disabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(
                  color: AppColors.border,
                ),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(
                  color: AppColors.border,
                ),
              ),
            ),
          ),

          const SizedBox(height: 14),

          // =================================
          // TOMBOL MENUJU LOGIN
          // =================================
          _pinkButton(
            label: 'Login untuk Kirim',
            onPressed: widget.onLoginPressed,
          ),
        ],
      ),
    );
  }

  // =========================================
  // BANNER HITAM
  // =========================================
  Widget _buildBlackBanner() {
    return Container(
      width: double.infinity,
      color: const Color(0xFF111111),
      padding: const EdgeInsets.fromLTRB(
        23,
        34,
        23,
        35,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Senyum terbaikmu\n'
                'layak diabadikan.',
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              color: AppColors.white,
              height: 1.3,
            ),
          ),

          const SizedBox(height: 16),

          const Text(
            'Lihat paket tanpa akun. '
                'Login untuk membuat booking.',
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFFF3C1D5),
              height: 1.5,
            ),
          ),

          const SizedBox(height: 22),

          _pinkButton(
            label: 'Pilih Paket Foto',
            onPressed: widget.onPackagePressed,
          ),
        ],
      ),
    );
  }

  // =========================================
  // SCROLL KE KRITIK & SARAN
  // =========================================
  void _scrollToFeedback() {
    final feedbackContext =
        _feedbackSectionKey.currentContext;

    if (feedbackContext == null) {
      return;
    }

    Scrollable.ensureVisible(
      feedbackContext,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
      alignment: 0.05,
    );
  }

  // =========================================
  // FOOTER STUDIO SELF-PHOTO
  // =========================================
  Widget _buildFooter() {
    return Container(
      width: double.infinity,
      color: AppColors.lightPink,
      padding: const EdgeInsets.fromLTRB(
        20,
        24,
        20,
        24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.camera_alt_outlined,
                color: AppColors.black,
                size: 23,
              ),

              SizedBox(width: 9),

              Text(
                'Studio Self-Photo',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppColors.black,
                ),
              ),
            ],
          ),

          const SizedBox(height: 15),

          const Text(
            'Abadikan senyum terbaikmu!',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.black,
            ),
          ),

          const SizedBox(height: 19),

          Wrap(
            spacing: 7,
            runSpacing: 9,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              InkWell(
                onTap: widget.onPackagePressed,
                child: const Text(
                  'Paket Foto',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.black,
                  ),
                ),
              ),

              const Text(
                '·',
                style: TextStyle(
                  color: AppColors.gray,
                ),
              ),

              InkWell(
                onTap: widget.onGuidePressed,
                child: const Text(
                  'Panduan Booking',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.black,
                  ),
                ),
              ),

              const Text(
                '·',
                style: TextStyle(
                  color: AppColors.gray,
                ),
              ),

              InkWell(
                onTap: _scrollToFeedback,
                child: const Text(
                  'Kritik & Saran',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.black,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          const Divider(
            color: Color(0xFFE7B5CB),
          ),

          const SizedBox(height: 12),

          const Text(
            '© 2026 Studio Self-Photo',
            style: TextStyle(
              fontSize: 10,
              color: AppColors.gray,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildReviews(),
        _buildFeedback(),
        _buildBlackBanner(),
        _buildFooter(),
      ],
    );
  }
}