import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../theme/app_theme.dart';
import '../../services/booking_create_service.dart';
import '../../services/booking_service.dart';
import '../../services/payment_settings_service.dart';
import '../../widgets/customer_bottom_navigation.dart';
import '../home/customer_home_screen.dart';
import '../profile/customer_profile_screen.dart';
import 'booking_screen.dart';
import 'booking_history_screen.dart';

class BookingResultScreen extends StatefulWidget {
  final CreatedPhotoBooking? booking;
  final String packageName;
  final DateTime? selectedDate;
  final String startTime;
  final String? customerName;
  final String? customerEmail;
  final String? specialRequest;

  const BookingResultScreen({
    super.key,
    this.booking,
    this.packageName = 'Gold',
    this.selectedDate,
    this.startTime = '14.00',
    this.customerName,
    this.customerEmail,
    this.specialRequest,
  });

  @override
  State<BookingResultScreen> createState() => _BookingResultScreenState();
}

class _BookingResultScreenState extends State<BookingResultScreen> {
  CreatedPhotoBooking? get booking => widget.booking;
  String get packageName => widget.packageName;
  DateTime? get selectedDate => widget.selectedDate;
  String get startTime => widget.startTime;
  String? get customerName => widget.customerName;
  String? get customerEmail => widget.customerEmail;
  String? get specialRequest => widget.specialRequest;

  PhotoPackage? _currentPackage;
  bool _packageInfoLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCurrentPackage();
  }

  // Informasi katalog paket adalah informasi TERKINI.
  // Jangan gunakan untuk mengganti nominal transaksi yang sudah tersimpan.
  Future<void> _loadCurrentPackage() async {
    final result = await BookingService.getPackages();
    if (!mounted) return;

    final sought = packageName.trim().toLowerCase()
        .replaceFirst(RegExp(r'^paket\s+'), '');
    PhotoPackage? found;
    if (result.success) {
      for (final item in result.packages) {
        if (item.displayName.trim().toLowerCase() == sought ||
            item.slug.toLowerCase() == 'paket-$sought' ||
            item.name.trim().toLowerCase() == sought) {
          found = item;
          break;
        }
      }
    }
    setState(() {
      _currentPackage = found;
      _packageInfoLoading = false;
    });
  }

  String get _package => _currentPackage?.displayName ??
      packageName.trim().replaceFirst(RegExp(r'^Paket\s+', caseSensitive: false), '');

  // Jumlah tagihan berasal dari data booking, BUKAN harga katalog saat ini.
  String get _price => booking?.formattedGrossAmount ?? 'Belum tersedia';

  // Utamakan waktu mulai/akhir yang benar-benar tercatat untuk durasi booking.
  int? get _durationMinutes {
    if (booking != null) {
      int? timeInMinutes(String time) {
        final parts = time.replaceAll('.', ':').split(':');
        if (parts.length < 2) return null;
        final h = int.tryParse(parts[0]);
        final m = int.tryParse(parts[1]);
        if (h == null || m == null) return null;
        return h * 60 + m;
      }
      final start = timeInMinutes(booking!.startTime);
      final end = timeInMinutes(booking!.endTime);
      if (start != null && end != null && end > start) {
        return end - start;
      }
    }
    return _currentPackage?.duration;
  }

  String get _durationText => _durationMinutes == null
      ? 'Durasi belum tersedia'
      : '${_durationMinutes!} menit';

  // Deskripsi katalog mengikuti konten pada Home dan Detail Paket.
  // Ini BUKAN snapshot fasilitas yang dijanjikan saat transaksi dibuat.
  String get _facilities {
    if (_packageInfoLoading) return 'Memuat informasi paket...';
    final info = _currentPackage?.feature.trim() ?? '';
    return info.isNotEmpty ? info : 'Informasi paket tidak tersedia';
  }

  // Kode pesanan asli dari data booking.
  String get _bookingCode => booking?.orderId ?? 'Belum ada pesanan';

  String get _bookingStatus {
    switch (booking?.bookingStatus) {
      case 'pending':
        return 'Menunggu Pembayaran';
      case 'waiting_confirmation':
        return 'Menunggu Konfirmasi Admin';
      case 'confirmed':
        return 'Dikonfirmasi';
      case 'cancelled':
        return 'Dibatalkan';
      default:
        return 'Belum ada booking';
    }
  }

  static const List<String> _months = [
    '',
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const List<String> _days = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  // =========================================
  // FORMAT TANGGAL
  // =========================================
  String get _formattedDate {
    final date = selectedDate ?? DateTime.tryParse(booking?.date ?? '');

    if (date == null) {
      return 'Belum ada tanggal';
    }

    return '${_days[date.weekday - 1]}, '
        '${date.day} ${_months[date.month]} ${date.year}';
  }

  // =========================================
  // PERHITUNGAN JAM SESI
  // =========================================
  String get _sessionTime {
    if (booking != null) {
      return '${booking!.startTime.replaceAll(':', '.')}–${booking!.endTime.replaceAll(':', '.')}';
    }
    final parts = startTime.replaceAll(':', '.').split('.');

    if (parts.length != 2) {
      return startTime;
    }

    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);

    if (hour == null ||
        minute == null ||
        hour < 0 ||
        hour > 23 ||
        minute < 0 ||
        minute > 59) {
      return startTime;
    }

    if (_durationMinutes == null) return startTime;

    final totalEnd =
        hour * 60 + minute + _durationMinutes!;

    final endHour =
    ((totalEnd ~/ 60) % 24).toString().padLeft(2, '0');

    final endMinute =
    (totalEnd % 60).toString().padLeft(2, '0');

    return '${startTime.replaceAll(':', '.')}–$endHour.$endMinute';
  }

  // =========================================
  // INFORMASI PEMESAN
  // =========================================
  String get _displayName {
    final name = customerName?.trim() ?? '';

    return name.isEmpty ? 'Pelanggan' : name;
  }

  String get _displayEmail {
    final email = customerEmail?.trim() ?? '';

    return email.isEmpty
        ? 'Email belum tersedia'
        : email;
  }

  // =========================================
  // BARIS DETAIL PEMESANAN
  // =========================================
  Widget _detailRow(
      String label,
      String value, {
        bool bold = false,
      }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.gray,
              ),
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 12,
                fontWeight:
                bold ? FontWeight.bold : FontWeight.w500,
                color: AppColors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================
  // LANGKAH PEMBAYARAN
  // =========================================
  Widget _paymentStep(
      int number,
      String text,
      ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 23,
            height: 23,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(7),
            ),
            child: Text(
              '$number',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                text,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.black,
                  height: 1.4,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================
  // DETAIL PEMESANAN
  // =========================================
  void _showBookingDetails(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(22),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              22,
              24,
              22,
              24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                // =================================
                // JUDUL DETAIL
                // =================================
                const Text(
                  'Detail Pemesanan',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.black,
                  ),
                ),

                const SizedBox(height: 8),

                Text(
                  booking == null ? 'Pratinjau — belum tersimpan.' : 'Data booking telah tercatat di sistem.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.gray,
                  ),
                ),

                const SizedBox(height: 22),

                // =================================
                // INFORMASI BOOKING
                // =================================
                _detailRow(
                  'Kode Booking',
                  _bookingCode,
                  bold: true,
                ),

                _detailRow(
                  'Paket',
                  _package,
                ),

                _detailRow(
                  'Tanggal',
                  _formattedDate,
                ),

                _detailRow(
                  'Waktu',
                  '$_sessionTime WIB',
                ),

                _detailRow(
                  'Durasi',
                  _durationText,
                ),

                _detailRow(
                  'Harga',
                  _price,
                ),

                _detailRow(
                  'Info paket saat ini',
                  _facilities,
                ),

                _detailRow(
                  'Status',
                  _bookingStatus,
                ),

                _detailRow(
                  'Pemesan',
                  _displayName,
                ),

                _detailRow(
                  'Email',
                  _displayEmail,
                ),

                _detailRow(
                  'Permintaan khusus',
                  (booking?.specialRequest ?? specialRequest ?? '').trim().isNotEmpty
                      ? (booking?.specialRequest ?? specialRequest ?? '').trim()
                      : 'Tidak ada',
                ),

                const SizedBox(height: 15),

                // =================================
                // TOMBOL TUTUP DETAIL
                // =================================
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: FilledButton(
                    onPressed: () {
                      Navigator.pop(sheetContext);
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                        BorderRadius.circular(11),
                      ),
                    ),
                    child: const Text(
                      'Tutup',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // =========================================
  // INFORMASI PEMBAYARAN DARI LARAVEL
  // =========================================
  Widget _paymentInfoCard(BuildContext context) {
    if (booking == null || booking!.bookingStatus != 'pending') {
      return _paymentNotice(
        booking == null
            ? 'Informasi pembayaran tersedia setelah booking dibuat.'
            : 'Status booking bukan Menunggu Pembayaran. Periksa riwayat untuk status terkini.',
      );
    }

    return FutureBuilder<PaymentSettingsResult>(
      future: PaymentSettingsService.getSettings(),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return _paymentNotice('Memuat rekening studio dari server...');
        }

        final result = snapshot.data;
        if (result == null ||
            !result.success ||
            !result.configured ||
            result.settings == null) {
          return _paymentNotice(
            'Informasi rekening belum tersedia. Jangan transfer sebelum rekening resmi dapat ditampilkan. '
                '${result?.message ?? 'Silakan coba lagi nanti.'}',
          );
        }

        final settings = result.settings!;
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.account_balance_outlined,
                      color: AppColors.primary, size: 21),
                  SizedBox(width: 9),
                  Text('Transfer Bank Manual',
                      style: TextStyle(fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.black)),
                ],
              ),
              const SizedBox(height: 14),
              _detailRow('Bank', settings.bankName),
              _detailRow('Nomor rekening', settings.accountNumber, bold: true),
              _detailRow('Atas nama', settings.accountHolder),
              _detailRow('Kode pesanan', _bookingCode),
              _detailRow('Total transfer', _price, bold: true),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(
                      ClipboardData(text: settings.accountNumber),
                    );
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Nomor rekening berhasil disalin.')),
                    );
                  },
                  icon: const Icon(Icons.copy_outlined, size: 17),
                  label: const Text('Salin Nomor Rekening'),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => _openPaymentWhatsApp(
                    context,
                    settings.whatsappNumber,
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.white,
                  ),
                  icon: const Icon(Icons.chat_bubble_outline, size: 18),
                  label: const Text('Kirim Bukti via WhatsApp Admin'),
                ),
              ),
              const SizedBox(height: 9),
              const Text(
                'Periksa nama pemilik dan nomor rekening sebelum transfer. '
                    'Lampirkan foto bukti pembayaran di percakapan WhatsApp. '
                    'Menghubungi admin tidak otomatis mengubah status booking.',
                style: TextStyle(fontSize: 11, color: AppColors.gray, height: 1.5),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _paymentNotice(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: AppColors.primary, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message,
                style: const TextStyle(
                    fontSize: 11, color: AppColors.gray, height: 1.5)),
          ),
        ],
      ),
    );
  }

  Future<void> _openPaymentWhatsApp(
      BuildContext context,
      String whatsappNumber,
      ) async {
    // Nomor resmi berasal dari pengaturan Laravel Filament.
    final digits = whatsappNumber.replaceAll(RegExp(r'[^0-9]'), '');
    final number = digits.startsWith('0')
        ? '62${digits.substring(1)}'
        : digits;

    if (!RegExp(r'^62[0-9]{8,13}$').hasMatch(number)) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nomor WhatsApp Admin tidak valid.')),
      );
      return;
    }

    final message = 'Halo Admin Studio Self-Photo, saya ingin konfirmasi '
        'pembayaran booking $_bookingCode.\n'
        'Paket: $_package\n'
        'Tanggal: $_formattedDate\n'
        'Waktu: $_sessionTime WIB\n'
        'Total transfer: $_price\n\n'
        'Saya akan melampirkan bukti transfer pada chat ini.';

    final url = Uri.https('wa.me', '/$number', {'text': message});

    // Coba membuka WhatsApp atau browser melalui sistem Android.
    // Pada emulator tanpa aplikasi penangan URL, kedua mode bisa gagal.
    bool opened = false;
    try {
      opened = await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (_) {
      // Coba mode alternatif di bawah.
    }

    if (!opened) {
      try {
        opened = await launchUrl(url, mode: LaunchMode.platformDefault);
      } catch (_) {
        // Salin tautan sebagai alternatif.
      }
    }

    if (opened || !context.mounted) return;

    try {
      await Clipboard.setData(ClipboardData(text: url.toString()));
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'WhatsApp/browser tidak tersedia. Tautan chat disalin; '
                'tempel di browser atau WhatsApp.',
          ),
          duration: Duration(seconds: 5),
        ),
      );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak dapat membuka atau menyalin tautan WhatsApp.'),
        ),
      );
    }
  }

  // =========================================
  // MEMBUKA HALAMAN RIWAYAT BOOKING
  // =========================================
  void _openHistory(BuildContext context) {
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
  void _onNavigationTapped(
      BuildContext context,
      int index,
      ) {
    // BERANDA PELANGGAN
    if (index == 0) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => CustomerHomeScreen(
            fullName: CustomerNavigationSession.fullName,
          ),
        ),
      );
      return;
    }

    // BOOKING
    if (index == 1) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const BookingScreen(),
        ),
      );
      return;
    }

    // RIWAYAT BOOKING
    if (index == 2) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const BookingHistoryScreen(),
        ),
      );
      return;
    }

    // PROFIL PELANGGAN
    if (index == 3) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => CustomerProfileScreen(
            fullName: CustomerNavigationSession.fullName,
          ),
        ),
      );
      return;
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
        title: const Text(
          'Booking Berhasil',
          style: TextStyle(
            fontSize: 18,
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
            padding: const EdgeInsets.fromLTRB(
              20,
              20,
              20,
              30,
            ),
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                // =================================
                // JUDUL BERHASIL
                // =================================
                Row(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      color: AppColors.primary,
                      size: 26,
                    ),

                    SizedBox(width: 11),

                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          Text(
                            booking == null ? 'Pratinjau pemesanan' : 'Sesi fotomu terpesan!',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                              color: AppColors.black,
                            ),
                          ),

                          SizedBox(height: 4),

                          Text(
                            'Lanjutkan pembayaran manual sesuai petunjuk studio.',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.gray,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // =================================
                // KARTU PINK BOOKING
                // =================================
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(19),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5BDD3),
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      // KODE BOOKING
                      Text(
                        _bookingCode,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.black,
                        ),
                      ),

                      const SizedBox(height: 9),

                      // STATUS PEMBAYARAN
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF0C2),
                          borderRadius:
                          BorderRadius.circular(20),
                        ),
                        child: Text(
                          _bookingStatus,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF866108),
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      const Text(
                        'Total transfer manual',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.black,
                        ),
                      ),

                      const SizedBox(height: 5),

                      // HARGA
                      Text(
                        _price,
                        style: const TextStyle(
                          fontSize: 31,
                          fontWeight: FontWeight.bold,
                          color: AppColors.black,
                        ),
                      ),

                      const SizedBox(height: 15),

                      // PAKET DAN DURASI
                      Text(
                        '$_package · $_durationText',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.black,
                        ),
                      ),

                      const SizedBox(height: 5),

                      const Text(
                        'Informasi paket saat ini',
                        style: TextStyle(fontSize: 10, color: AppColors.gray),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _facilities,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.black,
                        ),
                      ),

                      const Divider(
                        height: 28,
                        color: Color(0xFFE49EBB),
                      ),

                      // TANGGAL
                      _detailRow(
                        'Tanggal',
                        _formattedDate,
                      ),

                      // WAKTU
                      _detailRow(
                        'Waktu',
                        '$_sessionTime WIB',
                      ),

                      const Text(
                        'Ruangan ditetapkan otomatis '
                            'sesuai paket.',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.black,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 15),

                // =================================
                // KARTU INFORMASI PEMESAN
                // =================================
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(17),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius:
                    BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Pemesan',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.black,
                        ),
                      ),

                      const SizedBox(height: 9),

                      Text(
                        _displayName,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.black,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        _displayEmail,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.gray,
                        ),
                      ),

                      const SizedBox(height: 8),

                      const Text(
                        'Permintaan khusus: '
                            'lihat detail pemesanan.',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.gray,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 22),

                // =================================
                // LANGKAH SELANJUTNYA
                // =================================
                const Text(
                  'Langkah selanjutnya',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: AppColors.black,
                  ),
                ),

                const SizedBox(height: 15),

                _paymentStep(
                  1,
                  'Transfer ke rekening studio',
                ),

                _paymentStep(
                  2,
                  'Kirim bukti transfer via WhatsApp Admin',
                ),

                _paymentStep(
                  3,
                  'Tunggu konfirmasi admin',
                ),

                const SizedBox(height: 9),

                const Text(
                  'Sertakan kode booking saat '
                      'mengirim bukti pembayaran. '
                      'Hanya admin yang memverifikasi '
                      'pembayaran; membuka WhatsApp '
                      'tidak otomatis mengubah status.',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.gray,
                    height: 1.5,
                  ),
                ),

                const SizedBox(height: 18),

                // =================================
                // REKENING DAN WHATSAPP DARI FILAMENT
                // =================================
                _paymentInfoCard(context),

                const SizedBox(height: 20),

                // =================================
                // TOMBOL LIHAT DETAIL PEMESANAN
                // =================================
                SizedBox(
                  width: double.infinity,
                  height: 47,
                  child: FilledButton(
                    onPressed: () {
                      _showBookingDetails(context);
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.white,
                      foregroundColor: AppColors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                        BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Lihat Detail Pemesanan',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 11),

                // =================================
                // TOMBOL LIHAT RIWAYAT BOOKING
                // =================================
                SizedBox(
                  width: double.infinity,
                  height: 47,
                  child: FilledButton(
                    onPressed: () {
                      _openHistory(context);
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.white,
                      foregroundColor: AppColors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                        BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Lihat Riwayat Booking',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 15),

                // =================================
                // PENANDA SIMULASI
                // =================================
                Center(
                  child: Text(
                    booking == null
                        ? 'PRATINJAU — belum ada booking tersimpan.'
                        : 'Booking tersimpan. Pembayaran diverifikasi manual oleh admin.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10,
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
            selectedIndex: 1,
            onDestinationSelected: (index) {
              _onNavigationTapped(context, index);
            },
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