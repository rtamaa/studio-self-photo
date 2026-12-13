import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../booking/booking_screen.dart';
import '../booking/booking_history_screen.dart';

class FeedbackScreen extends StatefulWidget {
  final String? customerName;

  const FeedbackScreen({
    super.key,
    this.customerName,
  });

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  // =========================================
  // CONTROLLER KRITIK DAN SARAN
  // =========================================
  final TextEditingController _feedbackController =
  TextEditingController();

  String? _errorMessage;
  bool _showSuccess = false;

  // =========================================
  // NAMA PELANGGAN
  // =========================================
  String get _customerName {
    final name = widget.customerName?.trim() ?? '';

    return name.isEmpty ? 'Pelanggan' : name;
  }

  @override
  void initState() {
    super.initState();

    _feedbackController.addListener(_onFeedbackChanged);
  }

  @override
  void dispose() {
    _feedbackController.removeListener(_onFeedbackChanged);
    _feedbackController.dispose();
    super.dispose();
  }

  // =========================================
  // HAPUS PESAN SAAT INPUT BERUBAH
  // =========================================
  void _onFeedbackChanged() {
    if (_errorMessage == null && !_showSuccess) {
      return;
    }

    setState(() {
      _errorMessage = null;
      _showSuccess = false;
    });
  }

  // =========================================
  // KIRIM MASUKAN - SIMULASI FRONTEND
  // =========================================
  void _sendFeedback() {
    final message = _feedbackController.text.trim();

    // Kolom tidak boleh kosong.
    if (message.isEmpty) {
      setState(() {
        _errorMessage =
        'Silakan tulis kritik atau saran terlebih dahulu.';
        _showSuccess = false;
      });
      return;
    }

    // Tidak memanggil API atau database.
    // Ini hanya simulasi validasi frontend.
    FocusScope.of(context).unfocus();

    setState(() {
      _errorMessage = null;
      _showSuccess = true;
    });

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Row(
            children: [
              Icon(
                Icons.check_circle_outline,
                color: AppColors.primary,
                size: 24,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Masukan siap dikirim',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: AppColors.black,
                  ),
                ),
              ),
            ],
          ),
          content: const Text(
            'Terima kasih sudah menuliskan kritik '
                'dan saranmu!\n\n'
                'Saat ini fitur Kirim masih berupa '
                'simulasi frontend. Masukan belum '
                'tersimpan atau terkirim ke admin.',
            style: TextStyle(
              fontSize: 13,
              color: AppColors.black,
              height: 1.5,
            ),
          ),
          actions: [
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text('Mengerti'),
            ),
          ],
        );
      },
    );
  }

  // =========================================
  // NAVIGASI BOOKING
  // =========================================
  void _openBooking() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const BookingScreen(),
      ),
    );
  }

  // =========================================
  // NAVIGASI RIWAYAT
  // =========================================
  void _openHistory() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const BookingHistoryScreen(),
      ),
    );
  }

  // =========================================
  // BOTTOM NAVIGATION
  // =========================================
  void _onNavigationTapped(int index) {
    if (index == 0) {
      Navigator.popUntil(
        context,
            (route) => route.isFirst,
      );
      return;
    }

    if (index == 1) {
      _openBooking();
      return;
    }

    if (index == 2) {
      _openHistory();
      return;
    }

    if (index == 3) {
      Navigator.maybePop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,

      // =====================================
      // HEADER PUTIH
      // =====================================
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: IconButton(
            onPressed: () {
              Navigator.maybePop(context);
            },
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

        // Judul dan nama sesuai Figma.
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Kritik & Saran',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: AppColors.black,
              ),
            ),
            const SizedBox(height: 3),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 9,
                vertical: 3,
              ),
              decoration: BoxDecoration(
                color: AppColors.lightPink,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _customerName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10,
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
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
            keyboardDismissBehavior:
            ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(
              20,
              22,
              20,
              30,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // =================================
                // KARTU PINK UTAMA
                // =================================
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(23),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5BDD3),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      // IKON PESAN
                      Container(
                        width: 54,
                        height: 54,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: const Icon(
                          Icons.sms_outlined,
                          color: AppColors.primary,
                          size: 29,
                        ),
                      ),

                      const SizedBox(height: 19),

                      // JUDUL KARTU
                      const Text(
                        'Kami mau dengar\nceritamu.',
                        style: TextStyle(
                          fontSize: 25,
                          height: 1.12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.black,
                        ),
                      ),

                      const SizedBox(height: 12),

                      const Text(
                        'Ada yang bisa kami perbaiki? '
                            'Setiap masukanmu berarti '
                            'untuk studio ini.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.gray,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 23),

                // =================================
                // LABEL KRITIK & SARAN
                // =================================
                const Text(
                  'Kritik & Saran',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.black,
                  ),
                ),

                const SizedBox(height: 9),

                // =================================
                // TEXTAREA MASUKAN
                // =================================
                TextField(
                  controller: _feedbackController,
                  maxLines: 5,
                  minLines: 5,
                  textCapitalization:
                  TextCapitalization.sentences,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.black,
                    height: 1.5,
                  ),
                  decoration: InputDecoration(
                    hintText:
                    'Tulis pengalaman, ide, atau '
                        'saranmu di sini...',
                    hintStyle: const TextStyle(
                      fontSize: 12,
                      color: AppColors.gray,
                    ),
                    filled: true,
                    fillColor: AppColors.white,
                    contentPadding:
                    const EdgeInsets.all(14),
                    border: OutlineInputBorder(
                      borderRadius:
                      BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius:
                      BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius:
                      BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AppColors.primary,
                        width: 1.2,
                      ),
                    ),
                  ),
                ),

                // =================================
                // PESAN ERROR JIKA KOSONG
                // =================================
                if (_errorMessage != null) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(
                        Icons.info_outline,
                        size: 17,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 14),

                // =================================
                // PETUNJUK KEAMANAN
                // =================================
                const Text(
                  'Sampaikan dengan jelas dan sopan. '
                      'Jangan sertakan password atau '
                      'informasi pembayaran pribadi.',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.gray,
                    height: 1.6,
                  ),
                ),

                const SizedBox(height: 17),

                // =================================
                // TOMBOL KIRIM
                // =================================
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton(
                    onPressed: _sendFeedback,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                        BorderRadius.circular(11),
                      ),
                    ),
                    child: const Text(
                      'Kirim',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                // =================================
                // NOTIFIKASI SIMULASI
                // =================================
                if (_showSuccess) ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius:
                      BorderRadius.circular(12),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.check_circle_outline,
                          color: AppColors.primary,
                          size: 21,
                        ),
                        SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            'Masukan sudah lolos validasi '
                                'frontend, tetapi belum '
                                'terkirim ke admin.',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.black,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 25),

                // =================================
                // INFORMASI WHATSAPP ADMIN
                // =================================
                const Row(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: AppColors.primary,
                      size: 20,
                    ),

                    SizedBox(width: 10),

                    Expanded(
                      child: Text(
                        'Untuk pertanyaan tentang jadwal '
                            'atau pembayaran, hubungi '
                            'WhatsApp Admin dari detail booking. '
                            'Form ini untuk masukan layanan.',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.black,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 36),

                // =================================
                // PENUTUP
                // =================================
                const Center(
                  child: Text(
                    'Terima kasih sudah ikut membuat '
                        'studio lebih baik ♡',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.gray,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),

      // =====================================
      // BOTTOM NAVIGATION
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
            selectedIndex: 3,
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