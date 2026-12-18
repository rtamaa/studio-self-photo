import 'package:material_ui/material_ui.dart';

import '../../services/booking_service.dart';
import '../../services/booking_availability_service.dart';
import '../../services/booking_create_service.dart';
import '../../services/auth_service.dart';

import '../../theme/app_theme.dart';
import '../../widgets/customer_bottom_navigation.dart';
import '../home/customer_home_screen.dart';
import '../profile/customer_profile_screen.dart';
import 'booking_screen.dart';
import 'booking_history_screen.dart';
import 'booking_result_screen.dart';

class BookingScheduleScreen extends StatefulWidget {
  final String initialPackage;

  const BookingScheduleScreen({super.key, this.initialPackage = 'Gold'});

  @override
  State<BookingScheduleScreen> createState() => _BookingScheduleScreenState();
}

class _BookingScheduleScreenState extends State<BookingScheduleScreen> {
  static const Color _pink = AppColors.primary;

  // Jam dan status slot diambil dari Laravel API, bukan daftar statis.
  static const List<String> _monthNames = [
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

  static const List<String> _dayNames = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  // =========================================
  // STATE HALAMAN
  // =========================================
  late String _selectedPackage;
  late DateTime _displayedMonth;

  DateTime? _selectedDate;
  String? _selectedTime;

  // =========================================
  // DATA LIVE DARI LARAVEL API / MARIADB
  // =========================================
  List<PhotoPackage> _apiPackages = [];
  List<AvailabilitySlot> _apiSlots = [];
  bool _loadingPackages = true;
  bool _loadingSlots = false;
  bool _isCreatingBooking = false;
  String? _packageError;
  String? _slotError;
  int _availabilityRequestId = 0;

  PhotoPackage? get _activePackage {
    for (final item in _apiPackages) {
      if (item.displayName == _selectedPackage) return item;
    }
    return null;
  }

  AvailabilitySlot? _findServerSlot(String time) {
    final start = time.replaceAll('.', ':');
    for (final slot in _apiSlots) {
      if (slot.startTime == start) return slot;
    }
    return null;
  }

  String _apiDate(DateTime value) {
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year}-$month-$day';
  }

  Future<void> _loadPackages() async {
    final result = await BookingService.getPackages();
    if (!mounted) return;
    setState(() {
      _loadingPackages = false;
      _apiPackages = result.success ? result.packages : [];
      _packageError = result.success ? null : result.message;
      if (_apiPackages.isNotEmpty && _activePackage == null) {
        _selectedPackage = _apiPackages.first.displayName;
      }
    });
    if (_selectedDate != null && _activePackage != null) {
      _loadAvailability();
    }
  }

  Future<void> _loadAvailability() async {
    final date = _selectedDate;
    final package = _activePackage;
    final requestId = ++_availabilityRequestId;
    setState(() {
      _apiSlots = [];
      _selectedTime = null;
      _loadingSlots = date != null && package != null;
      _slotError = date == null
          ? null
          : package == null
          ? 'Paket belum berhasil dimuat dari server.'
          : null;
    });
    if (date == null || package == null) return;
    final result = await BookingAvailabilityService.getAvailability(
      packageId: package.id,
      date: _apiDate(date),
    );
    if (!mounted || requestId != _availabilityRequestId) return;
    setState(() {
      _loadingSlots = false;
      _apiSlots = result.success ? result.slots : [];
      _slotError = result.success ? null : result.message;
    });
  }

  final TextEditingController _specialRequestController =
  TextEditingController();

  // =========================================
  // INITIAL STATE
  // =========================================
  @override
  void initState() {
    super.initState();

    _selectedPackage = widget.initialPackage;

    final now = DateTime.now();

    _displayedMonth = DateTime(now.year, now.month);

    _loadPackages();
  }

  @override
  void dispose() {
    _specialRequestController.dispose();
    super.dispose();
  }

  // =========================================
  // GETTER
  // =========================================
  DateTime get _today {
    final now = DateTime.now();

    return DateTime(now.year, now.month, now.day);
  }

  int get _durationMinutes => _activePackage?.duration ?? 0;

  String get _price => _activePackage?.formattedPrice ?? 'Memuat harga...';

  String get _feature => _activePackage?.feature ?? '';

  bool get _hasCompleteSchedule {
    return _selectedDate != null && _selectedTime != null;
  }

  bool get _canPreviewBooking {
    return _hasCompleteSchedule &&
        !_loadingSlots &&
        _slotError == null &&
        _activePackage != null &&
        !_isTimeUnavailable(_selectedTime!);
  }

  // =========================================
  // FORMAT TANGGAL
  // =========================================
  String _formatDate(DateTime date) {
    return '${_dayNames[date.weekday - 1]}, '
        '${date.day} '
        '${_monthNames[date.month]} '
        '${date.year}';
  }

  // =========================================
  // HITUNG RENTANG WAKTU
  // =========================================
  String _timeRange(String startTime) {
    final parts = startTime.split('.');

    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);

    final totalStart = hour * 60 + minute;
    final totalEnd = totalStart + _durationMinutes;

    final endHour = totalEnd ~/ 60;
    final endMinute = totalEnd % 60;

    final formattedHour = endHour.toString().padLeft(2, '0');

    final formattedMinute = endMinute.toString().padLeft(2, '0');

    return '$startTime–$formattedHour.$formattedMinute';
  }

  // =========================================
  // GANTI BULAN KALENDER
  // =========================================
  void _changeMonth(int offset) {
    final nextMonth = DateTime(
      _displayedMonth.year,
      _displayedMonth.month + offset,
    );

    final currentMonth = DateTime(_today.year, _today.month);

    if (nextMonth.isBefore(currentMonth)) {
      return;
    }

    setState(() {
      _displayedMonth = nextMonth;
    });
  }

  // =========================================
  // PILIH TANGGAL
  // =========================================
  void _selectDate(DateTime date) {
    if (date.isBefore(_today)) {
      return;
    }

    setState(() {
      _selectedDate = date;

      // Jam harus dipilih ulang ketika tanggal berubah.
      _selectedTime = null;
    });
    _loadAvailability();
  }

  // =========================================
  // PILIH PAKET
  // =========================================
  void _selectPackage(String packageName) {
    setState(() {
      _selectedPackage = packageName;

      // Durasi berubah, jadi jam dipilih ulang.
      _selectedTime = null;
    });
    _loadAvailability();
  }

  // =========================================
  // PEMERIKSAAN SLOT DARI SERVER
  // =========================================
  bool _isTimeUnavailable(String time) {
    if (_loadingSlots || _slotError != null || _activePackage == null) {
      return true;
    }
    final slot = _findServerSlot(time);
    return slot == null || !slot.available;
  }

  // =========================================
  // PILIH JAM SESI
  // =========================================
  void _selectTime(String time) {
    if (_selectedDate == null || _isTimeUnavailable(time)) return;
    setState(() => _selectedTime = time);
  }

  // =========================================
  // PERBARUI SLOT DARI LARAVEL API
  // =========================================
  void _refreshSchedule() => _loadAvailability();

  // =========================================
  // DIALOG VALIDASI
  // =========================================
  void _showValidation() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(17),
          ),
          title: const Text(
            'Validasi jadwal',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: AppColors.black,
            ),
          ),
          content: const Text(
            'Silakan pilih tanggal, paket, '
                'dan jam terlebih dahulu.',
            style: TextStyle(fontSize: 13, color: AppColors.gray),
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              height: 43,
              child: FilledButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                },
                style: FilledButton.styleFrom(
                  backgroundColor: _pink,
                  foregroundColor: AppColors.white,
                ),
                child: const Text('OK'),
              ),
            ),
          ],
        );
      },
    );
  }

  // =========================================
  // MEMBUAT BOOKING SUNGGUHAN MELALUI LARAVEL API
  // =========================================
  Future<void> _createRealBooking({
    required int packageId,
    required DateTime selectedDate,
    required String selectedTime,
    required String specialRequest,
  }) async {
    if (_isCreatingBooking) return;

    setState(() => _isCreatingBooking = true);
    final result = await BookingCreateService.createBooking(
      packageId: packageId,
      date: _apiDate(selectedDate),
      startTime: selectedTime.replaceAll('.', ':'),
      specialRequest: specialRequest,
    );
    // Log singkat untuk mendeteksi respons 200/201 tanpa membocorkan token.
    debugPrint(
      'BOOKING RESULT: status=${result.statusCode}, '
          'success=${result.success}, hasBooking=${result.booking != null}',
    );
    if (!mounted) return;
    setState(() => _isCreatingBooking = false);

    if (result.success && result.booking != null) {
      final booking = result.booking!;

      // Booking dan payment sudah tersimpan di MariaDB.
      // Segarkan slot agar jadwal yang baru dipesan tidak dipilih ulang.
      _loadAvailability();

      // Profil pelanggan diambil melalui GET /api/me dengan token login.
      // Jika profil gagal dimuat, booking tetap berhasil dan halaman hasil
      // tetap dibuka. Jangan mengirim ulang POST booking.
      final profileResult = await AuthService.checkSession();
      if (!mounted) return;

      final user = profileResult.success ? profileResult.user : null;
      final customerName = user?['full_name']?.toString().trim();
      final customerEmail = user?['email']?.toString().trim();

      // Gunakan halaman hasil booking asli, bukan dialog simulasi.
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => BookingResultScreen(
            booking: booking,
            packageName: _selectedPackage,
            selectedDate: selectedDate,
            startTime: booking.startTime,
            customerName: customerName,
            customerEmail: customerEmail,
            specialRequest: booking.specialRequest,
          ),
        ),
      );
      return;
    }

    // Slot bentrok: ambil ulang status terbaru.
    if (result.statusCode == 409) {
      _loadAvailability();
    }
    final message = result.message;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.white,
        title: Text(
          result.statusCode == 401
              ? 'Sesi login tidak aktif'
              : 'Booking belum terkonfirmasi',
        ),
        content: Text(
          '$message\n\n'
              '${result.statusCode == 401
              ? 'Silakan login kembali.'
              : result.statusCode == 409
              ? 'Pilih jam lain yang masih tersedia.'
              : 'Jika koneksi terputus, periksa booking di database atau riwayat sebelum mencoba lagi.'}',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  // =========================================
  // KONFIRMASI PEMESANAN ASLI
  // =========================================
  void _submitBooking() {
    if (_isCreatingBooking) return;
    if (!_hasCompleteSchedule) {
      _showValidation();
      return;
    }
    if (!_canPreviewBooking || _isTimeUnavailable(_selectedTime!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Jadwal tidak tersedia. Perbarui jadwal lalu pilih jam lain.',
          ),
        ),
      );
      return;
    }

    final selectedPackage = _selectedPackage;
    final selectedDate = _selectedDate!;
    final selectedTime = _selectedTime!;
    final specialRequest = _specialRequestController.text.trim();
    final selectedPrice = _price;
    final selectedTimeRange = _timeRange(selectedTime);
    final packageId = _activePackage!.id;

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Konfirmasi Booking'),
        content: Text(
          'Paket: $selectedPackage\n'
              'Tanggal: ${_formatDate(selectedDate)}\n'
              'Waktu: $selectedTimeRange WIB\n'
              'Harga: $selectedPrice\n\n'
              'Tekan Konfirmasi Booking untuk menyimpan pesanan di MariaDB.',
          style: const TextStyle(fontSize: 13, height: 1.5),
        ),
        actions: [
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: double.infinity,
                height: 45,
                child: FilledButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    _createRealBooking(
                      packageId: packageId,
                      selectedDate: selectedDate,
                      selectedTime: selectedTime,
                      specialRequest: specialRequest,
                    );
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.white,
                  ),
                  child: const Text('Konfirmasi Booking'),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Kembali Pilih Jadwal'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // =========================================
  // KARTU STATUS JADWAL
  // =========================================
  Widget _buildStatusCard() {
    String title;
    String description;

    if (_loadingPackages || _loadingSlots) {
      title = 'Memuat data jadwal';
      description = 'Menghubungi Laravel API untuk membaca data terbaru.';
    } else if (_packageError != null || _slotError != null) {
      title = 'Jadwal tidak dapat diperiksa';
      description = _packageError ?? _slotError ?? '';
    } else if (_selectedDate == null) {
      title = 'Paket $_selectedPackage dipilih';
      description =
      'Durasi $_durationMinutes menit. Pilih tanggal dan jam sesi.';
    } else if (_selectedTime == null) {
      title = 'Tanggal sudah dipilih';
      description = '${_formatDate(_selectedDate!)}. Pilih jam yang tersedia.';
    } else {
      title = '${_timeRange(_selectedTime!)} dipilih';
      description = 'Ketersediaan diperoleh dari Laravel API. Konfirmasi booking untuk menyimpan pesanan.';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            _slotError == null && _packageError == null
                ? Icons.check_circle_outline
                : Icons.info_outline,
            color: _pink,
            size: 21,
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.black,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 11,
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

  // =========================================
  // KALENDER
  // =========================================
  Widget _buildCalendar() {
    final year = _displayedMonth.year;
    final month = _displayedMonth.month;

    final firstDay = DateTime(year, month, 1);
    final daysInMonth = DateTime(year, month + 1, 0).day;

    // Kalender dimulai dari hari Minggu.
    final startOffset = firstDay.weekday % 7;

    final totalCells = ((startOffset + daysInMonth + 6) ~/ 7) * 7;

    final currentMonth = DateTime(_today.year, _today.month);

    final canGoPrevious = _displayedMonth.isAfter(currentMonth);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        children: [
          // =================================
          // HEADER BULAN
          // =================================
          Row(
            children: [
              IconButton(
                onPressed: canGoPrevious ? () => _changeMonth(-1) : null,
                icon: const Icon(Icons.chevron_left, size: 19),
              ),

              Expanded(
                child: Text(
                  '${_monthNames[month]} · $year',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.black,
                  ),
                ),
              ),

              IconButton(
                onPressed: () => _changeMonth(1),
                icon: const Icon(Icons.chevron_right, size: 19),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // =================================
          // NAMA HARI
          // =================================
          Row(
            children: [
              for (final day in [
                'Min',
                'Sen',
                'Sel',
                'Rab',
                'Kam',
                'Jum',
                'Sab',
              ])
                Expanded(
                  child: Center(
                    child: Text(
                      day,
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.gray,
                      ),
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 10),

          // =================================
          // GRID TANGGAL
          // =================================
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: totalCells,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 5,
              crossAxisSpacing: 5,
              childAspectRatio: 1,
            ),
            itemBuilder: (context, index) {
              final day = index - startOffset + 1;

              if (day < 1 || day > daysInMonth) {
                return const SizedBox.shrink();
              }

              final date = DateTime(year, month, day);
              final isPast = date.isBefore(_today);

              final isSelected =
                  _selectedDate != null &&
                      _selectedDate!.year == date.year &&
                      _selectedDate!.month == date.month &&
                      _selectedDate!.day == date.day;

              return InkWell(
                onTap: isPast ? null : () => _selectDate(date),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? _pink
                        : isPast
                        ? const Color(0xFFF5F5F5)
                        : AppColors.white,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$day',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.normal,
                      color: isSelected
                          ? AppColors.white
                          : isPast
                          ? const Color(0xFFBEBEBE)
                          : AppColors.black,
                    ),
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 13),

          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Merah muda: dipilih · '
                  'Abu-abu: tanggal lewat',
              style: TextStyle(fontSize: 10, color: AppColors.gray),
            ),
          ),

          const SizedBox(height: 8),

          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              _selectedDate == null
                  ? 'Pilih tanggal sesi fotomu.'
                  : '${_formatDate(_selectedDate!)} dipilih',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: _selectedDate == null ? AppColors.gray : _pink,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================
  // PILIH PAKET FOTO
  // =========================================
  Widget _buildPackageOptions() {
    return Row(
      children: [
        for (final name in _apiPackages.map((item) => item.displayName))
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 6),
              child: SizedBox(
                height: 40,
                child: FilledButton(
                  onPressed: () {
                    _selectPackage(name);
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: _selectedPackage == name
                        ? _pink
                        : AppColors.white,
                    foregroundColor: _selectedPackage == name
                        ? AppColors.white
                        : AppColors.black,
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                  child: Text(
                    name,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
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
  // PILIH JAM SESI
  // =========================================
  Widget _buildTimeOptions() {
    if (_selectedDate == null) {
      return const Text(
        'Pilih tanggal dan paket terlebih dahulu '
            'untuk melihat jadwal tersedia.',
        style: TextStyle(fontSize: 12, color: AppColors.gray, height: 1.5),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '🕒 Slot ${_formatDate(_selectedDate!)}',
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: AppColors.black,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Durasi paket $_durationMinutes menit · '
              'Jadwal dari Laravel',
          style: const TextStyle(fontSize: 11, color: AppColors.gray),
        ),
        const SizedBox(height: 12),

        if (!_loadingSlots && _slotError == null && _apiSlots.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'Tidak ada slot pada tanggal ini.',
              style: TextStyle(fontSize: 12, color: AppColors.gray),
            ),
          ),

        if (!_loadingSlots && _slotError == null)
          LayoutBuilder(
            builder: (context, constraints) {
              // Sama seperti website: dua kolom di ponsel kecil,
              // lebih banyak kolom bila layar lebih lebar.
              final columns = constraints.maxWidth >= 450 ? 3 : 2;

              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _apiSlots.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  mainAxisSpacing: 9,
                  crossAxisSpacing: 9,
                  childAspectRatio: columns == 2 ? 2.05 : 1.7,
                ),
                itemBuilder: (context, index) {
                  final slot = _apiSlots[index];
                  final time = slot.startTime.replaceAll(':', '.');
                  final selected = _selectedTime == time;
                  final unavailable = _isTimeUnavailable(time);
                  final reason = slot.reason.trim();
                  final status = slot.status.toLowerCase();

                  final Color background;
                  final Color border;
                  final Color foreground;
                  final String statusLabel;

                  if (selected) {
                    background = _pink;
                    border = _pink;
                    foreground = AppColors.white;
                    statusLabel = 'Dipilih';
                  } else if (!unavailable) {
                    background = const Color(0xFFF0FDF4);
                    border = const Color(0xFF86EFAC);
                    foreground = const Color(0xFF166534);
                    statusLabel = 'Available';
                  } else if (status == 'confirmed') {
                    background = const Color(0xFFDBEAFE);
                    border = const Color(0xFF93C5FD);
                    foreground = const Color(0xFF1D4ED8);
                    statusLabel = 'Confirmed';
                  } else if (status == 'pending') {
                    background = const Color(0xFFFEF9C3);
                    border = const Color(0xFFFACC15);
                    foreground = const Color(0xFF854D0E);
                    statusLabel = 'Pending';
                  } else {
                    background = const Color(0xFFE5E7EB);
                    border = const Color(0xFFD1D5DB);
                    foreground = const Color(0xFF4B5563);
                    statusLabel = status == 'past' ? 'Lewat' : 'Blocked';
                  }

                  // Gunakan waktu selesai yang dihitung API sesuai paket.
                  final range =
                      '${slot.startTime} - ${slot.endTime}';

                  return Tooltip(
                    message: reason.isNotEmpty
                        ? '$range\n$statusLabel: $reason'
                        : '$range\n$statusLabel',
                    child: OutlinedButton(
                      onPressed:
                      unavailable ? null : () => _selectTime(time),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: background,
                        foregroundColor: foreground,
                        disabledBackgroundColor: background,
                        disabledForegroundColor: foreground,
                        side: BorderSide(color: border),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 4,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            range,
                            maxLines: 1,
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            statusLabel,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 10),
                          ),
                          if (status == 'blocked' && reason.isNotEmpty)
                            Text(
                              '🚧 $reason',
                              maxLines: 1,
                              textAlign: TextAlign.center,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 9),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),

        const SizedBox(height: 10),
        const Text(
          'Hijau: tersedia · Kuning: pending · Biru: confirmed · '
              'Abu-abu: diblokir/tidak tersedia. '
              'Jadwal dapat berubah sebelum booking disimpan.',
          style: TextStyle(
            fontSize: 10,
            color: AppColors.gray,
            height: 1.5,
          ),
        ),

        if (_slotError != null || _apiSlots.isNotEmpty) ...[
          const SizedBox(height: 15),
          SizedBox(
            width: double.infinity,
            height: 42,
            child: FilledButton(
              onPressed: _loadingSlots ? null : _refreshSchedule,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.white,
                foregroundColor: AppColors.black,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
              child: const Text(
                'Perbarui Jadwal',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  // =========================================
  // =========================================
  // BARIS DETAIL BOOKING
  // =========================================
  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, color: AppColors.gray),
            ),
          ),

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
  // DETAIL BOOKING
  // =========================================
  Widget _buildBookingSummary() {
    final selectedDateText = _selectedDate == null
        ? 'Belum dipilih'
        : _formatDate(_selectedDate!);

    final selectedTimeText = _selectedTime == null
        ? 'Belum dipilih'
        : '${_timeRange(_selectedTime!)} WIB';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Detail Booking',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: AppColors.black,
            ),
          ),

          const SizedBox(height: 17),

          _detailRow('Paket', _selectedPackage),

          _detailRow('Tanggal', selectedDateText),

          _detailRow('Waktu', selectedTimeText),

          _detailRow('Harga', _price),

          const SizedBox(height: 5),

          const Text(
            'Ruangan ditetapkan otomatis sesuai paket. '
                'Booking belum dibuat.',
            style: TextStyle(fontSize: 10, color: AppColors.gray, height: 1.5),
          ),
        ],
      ),
    );
  }

  // =========================================
  // BOTTOM NAVIGATION
  // =========================================
  void _onNavigationTapped(int index) {
    // Keempat menu dapat dibuka dari halaman jadwal.
    // Ketika meninggalkan halaman, pilihan jadwal
    // yang belum dikirim tidak disimpan.
    Widget destination;

    switch (index) {
      case 0:
        destination = CustomerHomeScreen(
          fullName: CustomerNavigationSession.fullName,
        );
        break;
      case 1:
        destination = const BookingScreen();
        break;
      case 2:
        destination = const BookingHistoryScreen();
        break;
      case 3:
        destination = CustomerProfileScreen(
          fullName: CustomerNavigationSession.fullName,
        );
        break;
      default:
        return;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => destination),
    );
  }

  // =========================================
  // TAMPILAN UTAMA
  // =========================================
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
            icon: const Icon(Icons.arrow_back, color: AppColors.black),
          ),
        ),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pilih Jadwal Foto',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.black,
              ),
            ),
            Text(
              'Pilih tanggal, paket, dan waktu tersedia',
              style: TextStyle(fontSize: 10, color: AppColors.gray),
            ),
          ],
        ),
        actions: [
          const Padding(
            padding: EdgeInsets.only(right: 16),
            child: Icon(
              Icons.camera_alt_outlined,
              color: AppColors.black,
              size: 22,
            ),
          ),
        ],
      ),

      // =====================================
      // BODY PINK MUDA
      // =====================================
      body: SafeArea(
        child: Container(
          color: AppColors.lightPink,
          width: double.infinity,
          height: double.infinity,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // =================================
                // STATUS PELANGGAN
                // =================================
                const Row(
                  children: [
                    Icon(
                      Icons.person_outline,
                      color: AppColors.primary,
                      size: 16,
                    ),

                    SizedBox(width: 6),

                    Text(
                      'Jadwal dari Laravel API / MariaDB',
                      style: TextStyle(fontSize: 11, color: AppColors.gray),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // =================================
                // KARTU INFORMASI JADWAL
                // =================================
                _buildStatusCard(),

                const SizedBox(height: 16),

                // =================================
                // KALENDER
                // =================================
                _buildCalendar(),

                const SizedBox(height: 23),

                // =================================
                // PAKET FOTO
                // =================================
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Paket foto',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: AppColors.black,
                      ),
                    ),

                    TextButton(
                      onPressed: () {
                        Navigator.maybePop(context);
                      },
                      child: const Text(
                        'Detail Paket →',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 6),

                if (_loadingPackages)
                  const Center(child: CircularProgressIndicator())
                else if (_packageError != null)
                  Text(
                    _packageError!,
                    style: const TextStyle(color: AppColors.primary),
                  )
                else
                  _buildPackageOptions(),

                const SizedBox(height: 9),

                Text(
                  '$_selectedPackage · $_price · '
                      '$_durationMinutes menit · $_feature',
                  style: const TextStyle(fontSize: 11, color: AppColors.gray),
                ),

                const SizedBox(height: 22),

                // =================================
                // WAKTU SESI
                // =================================
                if (_loadingSlots)
                  const Padding(
                    padding: EdgeInsets.all(8),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                if (_slotError != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      _slotError!,
                      style: const TextStyle(color: AppColors.primary),
                    ),
                  ),
                _buildTimeOptions(),

                const SizedBox(height: 24),

                // =================================
                // DETAIL BOOKING
                // =================================
                _buildBookingSummary(),

                const SizedBox(height: 22),

                // =================================
                // PERMINTAAN KHUSUS
                // =================================
                const Text(
                  'Permintaan Khusus (opsional)',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.black,
                  ),
                ),

                const SizedBox(height: 9),

                TextField(
                  controller: _specialRequestController,
                  maxLines: 3,
                  maxLength: 500,
                  decoration: InputDecoration(
                    hintText: 'Tulis permintaan khusus (opsional)...',
                    hintStyle: const TextStyle(
                      fontSize: 12,
                      color: AppColors.gray,
                    ),
                    filled: true,
                    fillColor: AppColors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(11),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                const Text(
                  'Ketersediaan slot diperiksa ulang '
                      'oleh server sebelum booking dibuat '
                      'untuk mencegah pemesanan ganda. '
                      'Pembayaran melalui transfer bank manual.',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.gray,
                    height: 1.5,
                  ),
                ),

                const SizedBox(height: 16),

                // =================================
                // TOMBOL BOOKING SEKARANG
                // =================================
                SizedBox(
                  width: double.infinity,
                  height: 49,
                  child: FilledButton(
                    onPressed: _isCreatingBooking ? null : _submitBooking,
                    style: FilledButton.styleFrom(
                      backgroundColor: _canPreviewBooking
                          ? AppColors.black
                          : const Color(0xFF9F979B),
                      foregroundColor: AppColors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                    child: Text(
                      _isCreatingBooking
                          ? 'Menyimpan Booking...'
                          : 'Booking Sekarang',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                Center(
                  child: Text(
                    _canPreviewBooking
                        ? 'Jadwal siap dikonfirmasi dan disimpan ke MariaDB.'
                        : 'Pilih tanggal dan jam '
                        'untuk melanjutkan.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11, color: AppColors.gray),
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
      bottomNavigationBar: SafeArea(
        top: false,
        child: NavigationBar(
          backgroundColor: AppColors.white,
          indicatorColor: AppColors.lightPink,
          selectedIndex: 1,
          onDestinationSelected: _onNavigationTapped,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Beranda',
            ),
            NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined),
              selectedIcon: Icon(Icons.calendar_month),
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
    );
  }
}