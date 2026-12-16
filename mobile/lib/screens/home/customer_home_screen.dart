import 'package:material_ui/material_ui.dart';

import '../../services/auth_service.dart';
import '../../services/booking_service.dart';
import '../../services/booking_history_service.dart';
import '../../services/review_service.dart';
import '../../services/feedback_service.dart';
import 'public_home_screen.dart';

import '../../theme/app_theme.dart';
import '../../widgets/home_banner.dart';
import '../../widgets/package_card.dart';
import '../../widgets/booking_steps_section.dart';

import '../booking/booking_screen.dart';
import '../booking/booking_guide_screen.dart';
import '../booking/package_detail_screen.dart';
import '../booking/booking_history_screen.dart';
import '../profile/customer_profile_screen.dart';
import '../profile/feedback_screen.dart';
import '../profile/feedback_result_screen.dart';
import '../review/review_success_screen.dart';
import '../../widgets/customer_bottom_navigation.dart';

class CustomerHomeScreen extends StatefulWidget {
  final String? fullName;

  const CustomerHomeScreen({
    super.key,
    this.fullName,
  });

  @override
  State<CustomerHomeScreen> createState() =>
      _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  final int _selectedIndex = 0;

  // Paket foto diambil satu kali saat halaman dibuka.
  late Future<PackagesResult> _packagesFuture;

  // Data review dan kritik/saran terhubung ke Laravel.
  final TextEditingController _reviewController = TextEditingController();
  final TextEditingController _feedbackController = TextEditingController();

  int _reviewRating = 5;
  int? _selectedReviewBookingId;
  List<CustomerBookingHistory> _reviewableBookings = [];
  bool _reviewLoading = true;
  bool _reviewSending = false;
  bool _feedbackSending = false;
  String? _reviewLoadError;

  // =========================================
  // KEY UNTUK SCROLL KE PAKET FOTO
  // =========================================
  final GlobalKey _packagesKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _packagesFuture = BookingService.getPackages();
    _loadReviewableBookings();

    final name = widget.fullName?.trim() ?? '';
    if (name.isNotEmpty) {
      CustomerNavigationSession.fullName = name;
    }
  }

  @override
  void dispose() {
    _reviewController.dispose();
    _feedbackController.dispose();
    super.dispose();
  }

  // =========================================
  // PAKET FOTO DINAMIS DARI LARAVEL
  // =========================================
  Future<void> _refreshPackages() async {
    final next = BookingService.getPackages();
    setState(() {
      _packagesFuture = next;
    });
    await next;
  }

  Widget _buildPackageMessage(String message, {bool canRetry = true}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.photo_camera_outlined,
            size: 38,
            color: AppColors.primary,
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: AppColors.gray),
          ),
          if (canRetry) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () { _refreshPackages(); },
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDynamicPackages() {
    return FutureBuilder<PackagesResult>(
      future: _packagesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          );
        }

        if (snapshot.hasError) {
          return _buildPackageMessage('Gagal memuat paket foto.');
        }

        final result = snapshot.data;
        if (result == null || !result.success) {
          return _buildPackageMessage(
            result?.message ?? 'Gagal mengambil paket dari server.',
          );
        }

        if (result.packages.isEmpty) {
          return _buildPackageMessage(
            'Belum ada paket foto yang tersedia.',
            canRetry: false,
          );
        }

        return Column(
          children: result.packages.map((package) {
            return PackageCard(
              name: package.displayName,
              price: package.formattedPrice,
              duration: package.formattedDuration,
              features: [package.feature],
              imageUrl: package.imageUrl,
              onDetailPressed: () {
                _openPackageDetail(package.displayName);
              },
              onBookingPressed: _openBooking,
            );
          }).toList(),
        );
      },
    );
  }

  // =========================================
  // INFORMASI PELANGGAN
  // =========================================
  String get _customerName {
    final name = widget.fullName?.trim() ?? '';

    return name.isEmpty ? CustomerNavigationSession.fullName : name;
  }

  String get _customerInitials {
    final words = _customerName
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();

    if (words.isEmpty) {
      return 'P';
    }

    if (words.length == 1) {
      return words.first[0].toUpperCase();
    }

    return (
        words.first[0] +
            words.last[0]
    ).toUpperCase();
  }

  // =========================================
  // NAVIGASI BOOKING
  // =========================================
  // =========================================
  // LOGOUT PELANGGAN
  // =========================================
  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text(
          'Kamu perlu login kembali untuk mengakses akun pelanggan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    // Logout menggunakan Laravel Sanctum melalui AuthService.
    // Token lokal dibersihkan oleh service hanya jika logout berhasil
    // atau token telah dinyatakan tidak berlaku oleh server.
    final result = await AuthService.logout();

    if (!mounted) return;

    if (!result.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message)),
      );
      return;
    }

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const PublicHomeScreen()),
          (route) => false,
    );
  }

  void _openBooking() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const BookingScreen(),
      ),
    );
  }

  // =========================================
  // NAVIGASI RIWAYAT BOOKING
  // =========================================
  void _openBookingHistory() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => const BookingHistoryScreen(),
      ),
    );
  }

  // =========================================
  // NAVIGASI PROFIL PELANGGAN
  // =========================================
  void _openCustomerProfile() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => CustomerProfileScreen(
          fullName: _customerName,
        ),
      ),
    );
  }

  // =========================================
  // NAVIGASI DETAIL PAKET
  // PELANGGAN SUDAH LOGIN
  // =========================================
  void _openPackageDetail(String packageName) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PackageDetailScreen(
          packageName: packageName,

          // PENTING:
          // Pelanggan sudah login sehingga
          // bisa langsung memilih jadwal foto.
          isPublicVisitor: false,
        ),
      ),
    );
  }

  // =========================================
  // NAVIGASI PANDUAN BOOKING
  // =========================================
  void _openBookingGuide() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const BookingGuideScreen(),
      ),
    );
  }

  // =========================================
  // NAVIGASI HALAMAN KRITIK & SARAN
  // =========================================
  void _openFeedbackPage() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FeedbackScreen(
          customerName: _customerName,
        ),
      ),
    );
  }

  // =========================================
  // SCROLL MENUJU PAKET FOTO
  // =========================================
  void _scrollToPackages() {
    final targetContext = _packagesKey.currentContext;

    if (targetContext == null) {
      return;
    }

    Scrollable.ensureVisible(
      targetContext,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeInOut,
      alignment: 0.05,
    );
  }

  // =========================================
  // BOTTOM NAVIGATION
  // =========================================
  void _onNavigationTapped(int index) {
    if (index == 0) {
      return;
    }

    if (index == 1) {
      // Navigasi tab mengganti halaman aktif.
      // Tombol CTA Booking di Beranda tetap memakai _openBooking().
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const BookingScreen(),
        ),
      );
      return;
    }

    if (index == 2) {
      _openBookingHistory();
      return;
    }

    if (index == 3) {
      _openCustomerProfile();
    }
  }

  // =========================================
  // BOOKING ASLI YANG BOLEH DIREVIEW
  // =========================================
  Future<void> _loadReviewableBookings() async {
    setState(() {
      _reviewLoading = true;
      _reviewLoadError = null;
    });

    final history = await BookingHistoryService.getMyBookings();
    if (!mounted) return;
    if (!history.success) {
      setState(() {
        _reviewLoading = false;
        _reviewLoadError = history.message;
        _reviewableBookings = [];
      });
      return;
    }

    final reviews = await ReviewService.getMyReviews();
    if (!mounted) return;
    if (!reviews.success) {
      setState(() {
        _reviewLoading = false;
        _reviewLoadError = reviews.message;
        _reviewableBookings = [];
      });
      return;
    }

    final alreadyReviewed = reviews.reviewedBookingIds.toSet();
    final now = DateTime.now();
    final eligible = history.bookings.where((booking) {
      if (booking.bookingStatus != 'confirmed' || alreadyReviewed.contains(booking.id)) {
        return false;
      }
      final date = DateTime.tryParse(booking.bookingDate);
      final parts = booking.endTime.split(':');
      if (date == null || parts.length < 2) return false;
      final hour = int.tryParse(parts[0]);
      final minute = int.tryParse(parts[1]);
      if (hour == null || minute == null) return false;
      final sessionEnd = DateTime(date.year, date.month, date.day, hour, minute);
      return !sessionEnd.isAfter(now);
    }).toList();

    setState(() {
      _reviewableBookings = eligible;
      _reviewLoading = false;
      if (!eligible.any((booking) => booking.id == _selectedReviewBookingId)) {
        _selectedReviewBookingId = eligible.isEmpty ? null : eligible.first.id;
      }
    });
  }

  // =========================================
  // KIRIM REVIEW KE LARAVEL
  // =========================================
  Future<void> _sendReview() async {
    if (_reviewSending) return;
    final bookingId = _selectedReviewBookingId;
    final booking = _reviewableBookings.where((b) => b.id == bookingId).firstOrNull;
    if (booking == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Belum ada booking selesai yang bisa direview.')),
      );
      return;
    }
    final review = _reviewController.text.trim();
    if (review.length < 10 || review.length > 1000) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Review harus berisi 10–1000 karakter.')),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _reviewSending = true);
    final result = await ReviewService.sendReview(
      bookingId: booking.id,
      rating: _reviewRating,
      comment: review,
    );
    if (!mounted) return;
    setState(() => _reviewSending = false);
    if (!result.success) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result.message)));
      await _loadReviewableBookings();
      return;
    }
    _reviewController.clear();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReviewSuccessScreen(
          bookingCode: booking.code,
          packageName: booking.displayPackageName,
          bookingDetail: '${booking.dateText} · ${booking.timeText}',
          rating: _reviewRating,
          reviewText: review,
        ),
      ),
    );
    await _loadReviewableBookings();
  }

  // =========================================
  // KIRIM KRITIK & SARAN KE LARAVEL
  // =========================================
  Future<void> _sendFeedback() async {
    if (_feedbackSending) return;
    final feedback = _feedbackController.text.trim();
    if (feedback.isEmpty || feedback.length > 1000) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pesan wajib diisi, maksimal 1000 karakter.')),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _feedbackSending = true);
    final result = await FeedbackService.sendFeedback(feedback);
    if (!mounted) return;
    setState(() => _feedbackSending = false);
    if (!result.success) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result.message)));
      return;
    }
    _feedbackController.clear();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FeedbackResultScreen(
          customerName: _customerName,
          message: feedback,
        ),
      ),
    );
  }

  // =========================================
  // TOMBOL PINK
  // =========================================
  Widget _pinkButton({
    required String label,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 47,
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
            fontSize: 13,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  // =========================================
  // KARTU REVIEW PELANGGAN CONTOH
  // =========================================
  Widget _testimonialCard({
    required String review,
    required String name,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      margin: const EdgeInsets.only(bottom: 13),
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
              fontSize: 20,
              letterSpacing: 2,
              color: AppColors.primary,
            ),
          ),

          const SizedBox(height: 9),

          Text(
            review,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.black,
              height: 1.5,
            ),
          ),

          const SizedBox(height: 11),

          Text(
            '$name · Contoh ulasan disetujui',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.black,
            ),
          ),
        ],
      ),
    );
  }

  // =========================================
  // REVIEW PENGGUNA - KARTU PINK
  // =========================================
  Widget _buildTestimonialsSection() {
    return Container(
      width: double.infinity,
      color: const Color(0xFFF5BDD3),
      padding: const EdgeInsets.fromLTRB(
        20,
        27,
        20,
        27,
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

          const SizedBox(height: 16),

          _testimonialCard(
            review:
            'Bisa foto santai tanpa canggung. '
                'Hasilnya jadi kenangan manis!',
            name: 'Alya R.',
          ),

          _testimonialCard(
            review:
            'Booking mudah, waktunya jelas. '
                'Seru buat foto bareng sahabat.',
            name: 'Dimas P.',
          ),

          const Text(
            'Ulasan di atas adalah contoh tampilan frontend.',
            style: TextStyle(
              fontSize: 10,
              color: AppColors.black,
            ),
          ),
        ],
      ),
    );
  }

  // =========================================
  // FORM REVIEW PENGGUNA
  // =========================================
  Widget _buildReviewForm() {
    return Container(
      width: double.infinity,
      color: AppColors.white,
      padding: const EdgeInsets.fromLTRB(
        20,
        30,
        20,
        25,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Review Pengguna',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.black,
            ),
          ),

          const SizedBox(height: 14),

          const Text(
            'Satu review untuk setiap booking '
                'yang memenuhi syarat.',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.gray,
              height: 1.5,
            ),
          ),

          const SizedBox(height: 18),

          const Text(
            'Pilih booking selesai',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.black,
            ),
          ),

          const SizedBox(height: 9),

          if (_reviewLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: CircularProgressIndicator(),
            )
          else if (_reviewLoadError != null) ...[
            Text(_reviewLoadError!, style: const TextStyle(fontSize: 12, color: AppColors.gray)),
            TextButton.icon(
              onPressed: _loadReviewableBookings,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          ] else if (_reviewableBookings.isEmpty) ...[
            const Text(
              'Belum ada booking dikonfirmasi yang sesinya sudah selesai dan belum direview.',
              style: TextStyle(fontSize: 12, color: AppColors.gray),
            ),
            TextButton.icon(
              onPressed: _loadReviewableBookings,
              icon: const Icon(Icons.refresh),
              label: const Text('Perbarui daftar booking'),
            ),
          ] else ...[
            DropdownButtonFormField<int>(
              key: ValueKey(_selectedReviewBookingId),
              initialValue: _selectedReviewBookingId,
              isExpanded: true,
              decoration: InputDecoration(
                filled: true,
                fillColor: AppColors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(11)),
              ),
              items: _reviewableBookings.map((booking) => DropdownMenuItem<int>(
                value: booking.id,
                child: Text(
                  '${booking.code} · ${booking.displayPackageName} · ${booking.dateText}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: AppColors.black),
                ),
              )).toList(),
              onChanged: (value) => setState(() => _selectedReviewBookingId = value),
            ),
            const SizedBox(height: 9),
            const Text(
              'Booking asli dari Laravel. Hanya sesi yang sudah selesai dan belum direview.',
              style: TextStyle(fontSize: 10, color: AppColors.gray),
            ),
          ],

          const SizedBox(height: 20),

          const Text(
            'Nilai pengalamanmu',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.black,
            ),
          ),

          const SizedBox(height: 10),

          // =================================
          // PILIH RATING 1 - 5
          // =================================
          Row(
            children: List.generate(5, (index) {
              final starNumber = index + 1;

              return Padding(
                padding: const EdgeInsets.only(right: 9),
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () {
                    setState(() {
                      _reviewRating = starNumber;
                    });
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: Icon(
                      starNumber <= _reviewRating
                          ? Icons.star
                          : Icons.star_border,
                      color: AppColors.primary,
                      size: 30,
                    ),
                  ),
                ),
              );
            }),
          ),

          const SizedBox(height: 8),

          Text(
            '$_reviewRating dari 5 · '
                '${_reviewRating == 5 ? 'Sangat puas' : 'Rating pilihanmu'}',
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.gray,
            ),
          ),

          const SizedBox(height: 18),

          const Text(
            'Review kamu',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.black,
            ),
          ),

          const SizedBox(height: 9),

          TextField(
            controller: _reviewController,
            maxLines: 3,
            minLines: 3,
            textCapitalization:
            TextCapitalization.sentences,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.black,
            ),
            decoration: InputDecoration(
              hintText: 'Tulis pengalaman sesi fotomu...',
              hintStyle: const TextStyle(
                fontSize: 11,
                color: AppColors.gray,
              ),
              filled: true,
              fillColor: AppColors.white,
              contentPadding: const EdgeInsets.all(12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(
                  color: AppColors.border,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(
                  color: AppColors.border,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                ),
              ),
            ),
          ),

          const SizedBox(height: 13),

          _pinkButton(
            label: _reviewSending ? 'Mengirim Review...' : 'Kirim Review',
            onPressed: (_reviewSending || _reviewLoading || _selectedReviewBookingId == null)
                ? () {}
                : _sendReview,
          ),

          const SizedBox(height: 12),

          const Text(
            'Review yang dikirim nantinya '
                'menunggu moderasi admin.',
            style: TextStyle(
              fontSize: 11,
              color: AppColors.gray,
            ),
          ),

          const SizedBox(height: 11),

          const Text(
            'Review dikirim ke Laravel dan menunggu moderasi admin.',
            style: TextStyle(
              fontSize: 10,
              color: AppColors.gray,
            ),
          ),
        ],
      ),
    );
  }

  // =========================================
  // FORM KRITIK & SARAN
  // =========================================
  Widget _buildFeedbackSection() {
    return Container(
      width: double.infinity,
      color: AppColors.white,
      padding: const EdgeInsets.fromLTRB(
        20,
        28,
        20,
        32,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Kritik & Saran',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.black,
            ),
          ),

          const SizedBox(height: 14),

          const Text(
            'Bantu kami membuat pengalaman '
                'fotomu lebih baik.',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.gray,
            ),
          ),

          const SizedBox(height: 17),

          const Text(
            'Pesan kamu',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.black,
            ),
          ),

          const SizedBox(height: 9),

          TextField(
            controller: _feedbackController,
            maxLines: 4,
            minLines: 4,
            textCapitalization:
            TextCapitalization.sentences,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.black,
            ),
            decoration: InputDecoration(
              hintText: 'Tulis kritik atau saran di sini...',
              hintStyle: const TextStyle(
                fontSize: 11,
                color: AppColors.gray,
              ),
              filled: true,
              fillColor: AppColors.white,
              contentPadding: const EdgeInsets.all(12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(
                  color: AppColors.border,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(
                  color: AppColors.border,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                ),
              ),
            ),
          ),

          const SizedBox(height: 14),

          _pinkButton(
            label: _feedbackSending ? 'Mengirim...' : 'Kirim',
            onPressed: _feedbackSending ? () {} : _sendFeedback,
          ),

          const SizedBox(height: 14),

          const Text(
            'Jangan sertakan password atau '
                'informasi pembayaran pribadi.',
            style: TextStyle(
              fontSize: 10,
              color: AppColors.gray,
            ),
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
      color: const Color(0xFF101010),
      padding: const EdgeInsets.fromLTRB(
        23,
        34,
        23,
        34,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Senyum terbaikmu\n'
                'layak diabadikan.',
            style: TextStyle(
              fontSize: 26,
              height: 1.35,
              fontWeight: FontWeight.bold,
              color: AppColors.white,
            ),
          ),

          const SizedBox(height: 15),

          const Text(
            'Pilih paketmu dan buat momenmu sendiri.',
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFFF1C5D6),
            ),
          ),

          const SizedBox(height: 20),

          _pinkButton(
            label: 'Pilih Paket Foto',
            onPressed: _scrollToPackages,
          ),
        ],
      ),
    );
  }

  // =========================================
  // FOOTER STUDIO
  // =========================================
  Widget _buildFooter() {
    return Container(
      width: double.infinity,
      color: AppColors.lightPink,
      padding: const EdgeInsets.fromLTRB(
        20,
        24,
        20,
        25,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.camera_alt_outlined,
                size: 23,
                color: AppColors.black,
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

          const SizedBox(height: 14),

          const Text(
            'Abadikan senyum terbaikmu!',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.black,
            ),
          ),

          const SizedBox(height: 15),

          // =================================
          // MENU FOOTER
          // =================================
          Wrap(
            spacing: 7,
            runSpacing: 9,
            children: [
              InkWell(
                onTap: _scrollToPackages,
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
                onTap: _openBookingGuide,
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
                onTap: _openFeedbackPage,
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

  // =========================================
  // HEADER BERANDA
  // =========================================
  Widget _buildHomeHeader() {
    return Container(
      width: double.infinity,
      color: AppColors.white,
      padding: const EdgeInsets.fromLTRB(
        18,
        14,
        18,
        14,
      ),
      child: Row(
        children: [
          const Icon(
            Icons.camera_alt_outlined,
            color: AppColors.primary,
            size: 25,
          ),

          const SizedBox(width: 8),

          const Text(
            'Studio\nSelf-Photo',
            style: TextStyle(
              fontSize: 12,
              height: 1.1,
              fontWeight: FontWeight.bold,
              color: AppColors.black,
            ),
          ),

          const Spacer(),

          Flexible(
            child: Text(
              'Hai, $_customerName!',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.black,
              ),
            ),
          ),

          const SizedBox(width: 10),

          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.lightPink,
              shape: BoxShape.circle,
            ),
            child: Text(
              _customerInitials,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.black,
              ),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            onPressed: _logout,
            tooltip: 'Keluar dari akun',
            icon: const Icon(
              Icons.logout_rounded,
              color: AppColors.primary,
              size: 22,
            ),
          ),
        ],
      ),
    );
  }

  // =========================================
  // TAMPILAN UTAMA BERANDA PELANGGAN
  // =========================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,

      // =====================================
      // BODY BERANDA
      // =====================================
      body: SafeArea(
        child: Column(
          children: [
            // HEADER TETAP DI ATAS
            _buildHomeHeader(),

            // GARIS PINK SESUAI FIGMA
            Container(
              width: double.infinity,
              height: 6,
              color: const Color(0xFFF5BDD3),
            ),

            // KONTEN SCROLL
            Expanded(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                ScrollViewKeyboardDismissBehavior.onDrag,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // =================================
                    // BANNER UTAMA
                    // =================================
                    HomeBanner(
                      onBookingPressed: _openBooking,
                    ),

                    // =================================
                    // AREA PAKET FOTO
                    // =================================
                    Container(
                      key: _packagesKey,
                      width: double.infinity,
                      color: AppColors.lightPink,
                      padding: const EdgeInsets.fromLTRB(
                        20,
                        28,
                        20,
                        32,
                      ),
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          const Row(
                            mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Paket Foto',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.black,
                                ),
                              ),
                              Icon(
                                Icons.auto_awesome_outlined,
                                color: AppColors.primary,
                                size: 24,
                              ),
                            ],
                          ),

                          const SizedBox(height: 14),

                          const Text(
                            'Pilih waktu dan hasil foto '
                                'yang pas untukmu.',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.gray,
                            ),
                          ),

                          const SizedBox(height: 18),

                          // =================================
                          // DAFTAR PAKET DARI LARAVEL API
                          // =================================
                          _buildDynamicPackages(),
                        ],
                      ),
                    ),

                    // =================================
                    // CARA MUDAH BOOKING
                    // =================================
                    BookingStepsSection(
                      onGuidePressed: _openBookingGuide,
                    ),

                    // =================================
                    // REVIEW PENGGUNA - KARTU PINK
                    // =================================
                    _buildTestimonialsSection(),

                    // =================================
                    // FORM REVIEW PENGGUNA
                    // =================================
                    _buildReviewForm(),

                    // =================================
                    // FORM KRITIK & SARAN
                    // =================================
                    _buildFeedbackSection(),

                    // =================================
                    // BANNER HITAM
                    // =================================
                    _buildBlackBanner(),

                    // =================================
                    // FOOTER
                    // =================================
                    _buildFooter(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),

      // =====================================
      // BOTTOM NAVIGATION PUTIH
      // =====================================
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.white,
          border: Border(
            top: BorderSide(
              color: AppColors.border,
              width: 1,
            ),
          ),
        ),
        child: SafeArea(
          top: false,
          child: NavigationBar(
            backgroundColor: AppColors.white,
            indicatorColor: AppColors.lightPink,
            selectedIndex: _selectedIndex,
            onDestinationSelected: _onNavigationTapped,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home),
                label: 'Beranda',
              ),
              NavigationDestination(
                icon: Icon(
                  Icons.calendar_month_outlined,
                ),
                selectedIcon: Icon(
                  Icons.calendar_month,
                ),
                label: 'Booking',
              ),
              NavigationDestination(
                icon: Icon(Icons.history),
                selectedIcon: Icon(Icons.history),
                label: 'Riwayat',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: 'Profil',
              ),
            ],
          ),
        ),
      ),
    );
  }
}