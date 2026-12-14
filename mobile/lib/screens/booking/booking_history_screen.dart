import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../theme/app_theme.dart';
import '../../widgets/customer_bottom_navigation.dart';
import '../home/customer_home_screen.dart';
import '../profile/customer_profile_screen.dart';
import 'booking_screen.dart';

import '../../services/booking_history_service.dart';
import '../../services/booking_cancel_service.dart';
import '../../services/payment_settings_service.dart';

class BookingHistoryScreen extends StatefulWidget {
  const BookingHistoryScreen({super.key});

  @override
  State<BookingHistoryScreen> createState() =>
      _BookingHistoryScreenState();
}

class _BookingHistoryScreenState
    extends State<BookingHistoryScreen> {
  // =========================================
  // WARNA SESUAI FIGMA
  // =========================================
  static const Color _pink = AppColors.primary;

  static const Color _background =
  Color(0xFFFBE8F0);

  bool _loading = true;
  String? _loadError;
  List<CustomerBookingHistory> _bookings = [];
  int _requestVersion = 0;
  final Set<int> _cancellingBookingIds = <int>{};

  @override
  void initState() {
    super.initState();
    _loadBookings();
  }

  @override
  void dispose() {
    _requestVersion++;
    super.dispose();
  }

  Future<void> _loadBookings() async {
    final request = ++_requestVersion;
    setState(() {
      _loading = true;
      _loadError = null;
    });
    final result = await BookingHistoryService.getMyBookings();
    if (!mounted || request != _requestVersion) return;
    setState(() {
      _loading = false;
      if (result.success) {
        _bookings = result.bookings;
      } else {
        _loadError = result.message;
      }
    });
  }

  // =========================================
  // KONFIRMASI PEMBATALAN BOOKING ASLI
  // =========================================
  Future<void> _confirmCancelBooking(CustomerBookingHistory booking) async {
    if (booking.bookingStatus != 'pending' ||
        _cancellingBookingIds.contains(booking.id)) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: const Text(
          'Batalkan Booking?',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: AppColors.black,
          ),
        ),
        content: Text(
          'Yakin ingin membatalkan booking ${booking.code}?\n\n'
              '${booking.displayPackageName} · ${booking.dateText}\n'
              '${booking.timeText}\n\n'
              'Pembatalan akan tersimpan di MariaDB dan jadwal dapat '
              'dipesan lagi oleh pelanggan lain.',
          style: const TextStyle(fontSize: 13, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Kembali',
                style: TextStyle(color: AppColors.black)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: _pink,
              foregroundColor: AppColors.white,
            ),
            child: const Text('Ya, Batalkan'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true ||
        _cancellingBookingIds.contains(booking.id)) {
      return;
    }

    setState(() {
      _cancellingBookingIds.add(booking.id);
    });

    try {
      final result = await BookingCancelService.cancelBooking(booking.id);
      if (!mounted) return;

      if (result.success) {
        setState(() {
          _selectedFilter = 'Dibatalkan';
        });
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message)),
      );

      // Selalu ambil status terbaru dari API, jangan ubah status secara lokal.
      await _loadBookings();
    } finally {
      if (mounted) {
        setState(() {
          _cancellingBookingIds.remove(booking.id);
        });
      }
    }
  }

  // =========================================
  // FILTER RIWAYAT
  // =========================================
  String _selectedFilter = 'Semua';

  static const List<String> _filters = [
    'Semua',
    'Dikonfirmasi',
    'Menunggu',
    'Dibatalkan',
  ];

  // =========================================
  // FILTER BERDASARKAN STATUS DARI API
  // =========================================
  List<CustomerBookingHistory> get _filteredBookings {
    if (_selectedFilter == 'Semua') return _bookings;
    return _bookings.where((booking) {
      if (_selectedFilter == 'Menunggu') {
        return booking.bookingStatus == 'pending' ||
            booking.bookingStatus == 'waiting_confirmation' ||
            booking.bookingStatus == 'draft';
      }
      if (_selectedFilter == 'Dikonfirmasi') {
        return booking.bookingStatus == 'confirmed';
      }
      return booking.bookingStatus == 'cancelled';
    }).toList();
  }

  // =========================================
  // WARNA STATUS
  // =========================================
  Color _statusBackground(String status) {
    switch (status) {
      case 'Dikonfirmasi':
        return const Color(0xFFE8F7F1);

      case 'Menunggu Pembayaran':
        return const Color(0xFFFFF3D6);

      case 'Menunggu Konfirmasi Admin':
        return const Color(0xFFFFEAD8);

      case 'Dibatalkan':
        return const Color(0xFFF1F1F1);

      default:
        return AppColors.lightPink;
    }
  }

  Color _statusTextColor(String status) {
    switch (status) {
      case 'Dikonfirmasi':
        return const Color(0xFF26846A);

      case 'Menunggu Pembayaran':
        return const Color(0xFF966A12);

      case 'Menunggu Konfirmasi Admin':
        return const Color(0xFF9A5C18);

      case 'Dibatalkan':
        return const Color(0xFF777777);

      default:
        return AppColors.primary;
    }
  }

  // =========================================
  // BADGE STATUS
  // =========================================
  Widget _buildStatusBadge(String status) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: _statusBackground(status),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: _statusTextColor(status),
        ),
      ),
    );
  }

  // =========================================
  // INFORMASI DETAIL
  // =========================================
  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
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

          const SizedBox(width: 10),

          Expanded(
            flex: 3,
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
  // DETAIL BOOKING ASLI DARI API
  // =========================================
  void _showBookingDetail(CustomerBookingHistory booking) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) => SafeArea(
        child: FractionallySizedBox(
          heightFactor: 0.80,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Detail Pemesanan',
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold,
                        color: AppColors.black)),
                const SizedBox(height: 7),
                const Text('Data booking dari MariaDB',
                    style: TextStyle(fontSize: 11, color: AppColors.gray)),
                const SizedBox(height: 18),
                _buildStatusBadge(booking.statusText),
                const SizedBox(height: 23),
                _detailRow('Kode Booking', booking.code),
                _detailRow('Paket', booking.packageName),
                _detailRow('Ruangan', booking.roomName.isEmpty ? '-' : booking.roomName),
                _detailRow('Tanggal', booking.dateText),
                _detailRow('Waktu', booking.timeText),
                _detailRow('Durasi', booking.durationText),
                _detailRow('Harga booking', booking.priceText),
                _detailRow('Status', booking.statusText),
                _detailRow('Permintaan Khusus', booking.specialRequest.isEmpty
                    ? 'Tidak ada' : booking.specialRequest),
                _detailRow('Dibuat pada', booking.createdAt.isEmpty
                    ? '-' : booking.createdAt),
                const Divider(color: AppColors.border, height: 28),
                const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, color: AppColors.primary, size: 19),
                    SizedBox(width: 9),
                    Expanded(child: Text(
                      'Status booking mengikuti server. Booking pending dapat '
                          'dibatalkan melalui tombol Batalkan pada kartu riwayat. '
                          'Review belum tersedia. Harga yang ditampilkan adalah '
                          'nominal dari booking.',
                      style: TextStyle(fontSize: 11, color: AppColors.gray, height: 1.5),
                    )),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    style: FilledButton.styleFrom(
                      backgroundColor: _pink,
                      foregroundColor: AppColors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text('Tutup'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // =========================================
  // REKENING PEMBAYARAN UNTUK BOOKING PENDING
  // Mengambil pengaturan aktif dari Laravel, tanpa POST booking baru.
  // =========================================
  void _showPaymentDetails(CustomerBookingHistory booking) {
    if (booking.bookingStatus != 'pending') return;

    // Future dibuat sekali agar rebuild modal tidak memanggil API berulang.
    final settingsFuture = PaymentSettingsService.getSettings();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) => SafeArea(
        child: FractionallySizedBox(
          heightFactor: 0.80,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pembayaran Manual',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: AppColors.black,
                  ),
                ),
                const SizedBox(height: 7),
                const Text(
                  'Gunakan rekening resmi yang disediakan studio.',
                  style: TextStyle(fontSize: 12, color: AppColors.gray),
                ),
                const SizedBox(height: 20),
                _buildStatusBadge(booking.statusText),
                const SizedBox(height: 20),
                _detailRow('Kode Booking', booking.code),
                _detailRow('Paket', booking.packageName),
                _detailRow('Tanggal', booking.dateText),
                _detailRow('Total pembayaran', booking.priceText),
                const Divider(color: AppColors.border, height: 28),
                FutureBuilder<PaymentSettingsResult>(
                  future: settingsFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(18),
                          child: CircularProgressIndicator(),
                        ),
                      );
                    }

                    final result = snapshot.data;
                    if (snapshot.hasError || result == null ||
                        !result.success || !result.configured ||
                        result.settings == null) {
                      return Text(
                        'Informasi rekening belum tersedia. Jangan melakukan '
                            'transfer sebelum rekening resmi ditampilkan. '
                            '${result?.message ?? ''}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.gray,
                          height: 1.5,
                        ),
                      );
                    }

                    final settings = result.settings!;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Transfer Bank',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.black,
                          ),
                        ),
                        const SizedBox(height: 15),
                        _detailRow('Bank', settings.bankName),
                        _detailRow('Nomor rekening', settings.accountNumber),
                        _detailRow('Atas nama', settings.accountHolder),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              await Clipboard.setData(
                                ClipboardData(text: settings.accountNumber),
                              );
                              if (!sheetContext.mounted) return;
                              ScaffoldMessenger.of(sheetContext).showSnackBar(
                                const SnackBar(
                                  content: Text('Nomor rekening disalin.'),
                                ),
                              );
                            },
                            icon: const Icon(Icons.copy_outlined),
                            label: const Text('Salin Nomor Rekening'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: () => _openPaymentWhatsApp(
                              sheetContext,
                              settings.whatsappNumber,
                              booking,
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: _pink,
                              foregroundColor: AppColors.white,
                            ),
                            icon: const Icon(Icons.chat_bubble_outline),
                            label: const Text('Kirim Bukti via WhatsApp'),
                          ),
                        ),
                        const SizedBox(height: 13),
                        const Text(
                          'Pastikan rekening sesuai informasi studio. '
                              'Mengirim bukti pembayaran tidak otomatis '
                              'mengubah status booking; tunggu konfirmasi admin.',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.gray,
                            height: 1.5,
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 45,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    style: FilledButton.styleFrom(
                      backgroundColor: _pink,
                      foregroundColor: AppColors.white,
                    ),
                    child: const Text('Tutup'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openPaymentWhatsApp(
      BuildContext context,
      String whatsappNumber,
      CustomerBookingHistory booking,
      ) async {
    final digits = whatsappNumber.replaceAll(RegExp(r'[^0-9]'), '');
    final number = digits.startsWith('0')
        ? '62${digits.substring(1)}'
        : digits;

    if (!RegExp(r'^62[0-9]{8,13}$').hasMatch(number)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nomor WhatsApp admin tidak valid.')),
      );
      return;
    }

    final message = 'Halo Admin Studio Self-Photo, saya ingin konfirmasi '
        'pembayaran booking ${booking.code}.\n'
        'Paket: ${booking.displayPackageName}\n'
        'Jadwal: ${booking.dateText}, ${booking.timeText}\n'
        'Total: ${booking.priceText}\n\n'
        'Saya akan mengirimkan bukti transfer di chat ini.';
    final url = Uri.https('wa.me', '/$number', {'text': message});

    bool opened = false;
    try {
      opened = await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (_) {
      // Coba cara alternatif.
    }
    if (!opened) {
      try {
        opened = await launchUrl(url, mode: LaunchMode.platformDefault);
      } catch (_) {
        // Bila emulator tidak memiliki browser, salin link.
      }
    }
    if (opened || !context.mounted) return;
    await Clipboard.setData(ClipboardData(text: url.toString()));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Tautan WhatsApp disalin.')),
    );
  }

  // =========================================
  // KARTU RIWAYAT - DESAIN FIGMA
  // =========================================
  Widget _buildBookingCard(CustomerBookingHistory booking) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 17),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(17),
        boxShadow: [BoxShadow(
          color: Colors.black.withValues(alpha: 0.035),
          blurRadius: 12,
          offset: const Offset(0, 4),
        )],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(child: Text(booking.code,
                  style: const TextStyle(fontSize: 11, color: AppColors.gray))),
              const SizedBox(width: 8),
              _buildStatusBadge(booking.statusText),
            ],
          ),
          const SizedBox(height: 18),
          Row(children: [
            Expanded(child: Text(booking.displayPackageName,
                style: const TextStyle(fontSize: 20,
                    fontWeight: FontWeight.bold, color: AppColors.black))),
            const SizedBox(width: 8),
            Text(booking.priceText, style: const TextStyle(
                fontSize: 17, fontWeight: FontWeight.bold,
                color: AppColors.black)),
          ]),
          const SizedBox(height: 20),
          Row(children: [
            const Icon(Icons.calendar_month_outlined, color: _pink, size: 18),
            const SizedBox(width: 9),
            Expanded(child: Text(booking.dateText,
                style: const TextStyle(fontSize: 12, color: AppColors.black))),
          ]),
          const SizedBox(height: 9),
          Row(children: [
            const Icon(Icons.access_time_outlined, color: _pink, size: 18),
            const SizedBox(width: 9),
            Expanded(child: Text('${booking.timeText} · ${booking.durationText}',
                style: const TextStyle(fontSize: 12, color: AppColors.black))),
          ]),
          const Divider(color: AppColors.border, height: 29),
          if (booking.bookingStatus == 'cancelled') ...[
            const Text('Pemesanan ini telah dibatalkan.',
                style: TextStyle(fontSize: 11, color: AppColors.gray)),
            const SizedBox(height: 13),
          ],
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 43,
                  child: OutlinedButton(
                    onPressed: () => _showBookingDetail(booking),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.black,
                      backgroundColor: AppColors.white,
                      side: const BorderSide(color: AppColors.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                    child: const Text(
                      'Lihat Detail',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ),
              if (booking.bookingStatus == 'pending') ...[
                const SizedBox(width: 9),
                Expanded(
                  child: SizedBox(
                    height: 43,
                    child: FilledButton(
                      onPressed: _cancellingBookingIds.contains(booking.id)
                          ? null
                          : () => _confirmCancelBooking(booking),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFF9E1EC),
                        foregroundColor: AppColors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
                      ),
                      child: _cancellingBookingIds.contains(booking.id)
                          ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                          : const Text(
                        'Batalkan',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (booking.bookingStatus == 'pending') ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 43,
              child: FilledButton.icon(
                onPressed: () => _showPaymentDetails(booking),
                style: FilledButton.styleFrom(
                  backgroundColor: _pink,
                  foregroundColor: AppColors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
                icon: const Icon(Icons.account_balance_outlined, size: 18),
                label: const Text('Lihat Pembayaran'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // =========================================
  // FILTER SESUAI FIGMA
  // =========================================
  Widget _buildFilters() {
    return Row(
      children: [
        for (final filter in _filters)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 6),
              child: SizedBox(
                height: 39,
                child: FilledButton(
                  onPressed: () {
                    setState(() {
                      _selectedFilter = filter;
                    });
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor:
                    _selectedFilter == filter
                        ? _pink
                        : AppColors.white,
                    foregroundColor:
                    _selectedFilter == filter
                        ? AppColors.white
                        : AppColors.gray,
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius:
                      BorderRadius.circular(25),
                    ),
                  ),
                  child: Text(
                    filter,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  // =========================================
  // KONDISI TIDAK ADA BOOKING
  // =========================================
  Widget _buildEmptyState() {
    String title;
    String description;

    switch (_selectedFilter) {
      case 'Menunggu':
        title = 'Tidak Ada Booking Menunggu';
        description =
        'Saat ini tidak ada booking yang '
            'menunggu pembayaran atau konfirmasi.';
        break;

      case 'Dikonfirmasi':
        title = 'Tidak Ada Booking Dikonfirmasi';
        description =
        'Belum ada pemesanan dengan '
            'status dikonfirmasi.';
        break;

      case 'Dibatalkan':
        title = 'Tidak Ada Booking Dibatalkan';
        description =
        'Saat ini tidak ada booking '
            'yang dibatalkan.';
        break;

      default:
        title = 'Belum Ada Booking';
        description =
        'Belum ada pemesanan untuk akun ini.';
    }

    return Padding(
      padding: const EdgeInsets.only(top: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.gray,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            description,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.gray,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  // =========================================
  // BOTTOM NAVIGATION
  // =========================================
  void _onNavigationTapped(int index) {
    // RIWAYAT - HALAMAN AKTIF
    if (index == 2) return;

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

  // =========================================
  // HALAMAN UTAMA
  // =========================================
  @override
  Widget build(BuildContext context) {
    final bookings = _filteredBookings;

    return Scaffold(
      backgroundColor: _background,

      // =====================================
      // HEADER GRADASI PINK
      // =====================================
      appBar: AppBar(
        backgroundColor: _pink,
        elevation: 0,
        toolbarHeight: 78,
        flexibleSpace: const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFFF6BED4),
                Color(0xFFEF3B92),
              ],
            ),
          ),
        ),
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: IconButton(
            onPressed: () {
              // Panah kembali pada header selalu menuju Beranda Pelanggan.
              _onNavigationTapped(0);
            },
            style: IconButton.styleFrom(
              backgroundColor:
              const Color(0xFFF8C5DA),
              shape: RoundedRectangleBorder(
                borderRadius:
                BorderRadius.circular(11),
              ),
            ),
            icon: const Icon(
              Icons.arrow_back,
              color: AppColors.black,
            ),
          ),
        ),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Riwayat Booking',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.black,
              ),
            ),

            SizedBox(height: 4),

            Text(
              'Riwayat pribadi akunmu.',
              style: TextStyle(
                fontSize: 11,
                color: AppColors.black,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Perbarui riwayat',
            onPressed: _loading ? null : _loadBookings,
            icon: const Icon(Icons.refresh, color: AppColors.black),
          ),
          const Padding(
            padding: EdgeInsets.only(right: 20),
            child: Icon(
              Icons.camera_alt_outlined,
              color: AppColors.black,
              size: 24,
            ),
          ),
        ],
      ),

      // =====================================
      // BODY PINK MUDA
      // =====================================
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            20,
            22,
            20,
            32,
          ),
          child: Column(
            crossAxisAlignment:
            CrossAxisAlignment.start,
            children: [
              // =================================
              // FILTER
              // =================================
              _buildFilters(),

              const SizedBox(height: 22),

              // =================================
              // JUDUL BOOKING KAMU
              // =================================
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Booking kamu',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppColors.black,
                      ),
                    ),
                  ),

                  Text(
                    '${bookings.length} booking',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.gray,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // =================================
              // DATA DARI LARAVEL API
              // =================================
              const Text(
                'Data dari Laravel / MariaDB · Nominal sesuai booking',
                style: TextStyle(
                  fontSize: 10,
                  color: AppColors.gray,
                ),
              ),

              const SizedBox(height: 13),

              // =================================
              // KARTU ATAU EMPTY STATE
              // =================================
              if (_loading)
                const Center(child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: CircularProgressIndicator(color: AppColors.primary),
                ))
              else if (_loadError != null)
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_loadError!, style: const TextStyle(
                      fontSize: 12, color: AppColors.black)),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _loadBookings,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Coba Lagi'),
                  ),
                ])
              else if (bookings.isEmpty)
                  _buildEmptyState()
                else
                  for (final booking in bookings)
                    _buildBookingCard(booking),
            ],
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
            selectedIndex: 2,
            onDestinationSelected:
            _onNavigationTapped,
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
                icon: Icon(
                  Icons.history_outlined,
                ),
                selectedIcon: Icon(
                  Icons.history,
                ),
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