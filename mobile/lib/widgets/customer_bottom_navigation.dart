import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

import '../screens/home/customer_home_screen.dart';
import '../screens/booking/booking_screen.dart';
import '../screens/booking/booking_history_screen.dart';
import '../screens/profile/customer_profile_screen.dart';

// =========================================
// DATA NAMA PELANGGAN SEMENTARA
// =========================================
// Digunakan untuk mempertahankan nama
// ketika berpindah tab selama aplikasi berjalan.
//
// Ini bukan penyimpanan sesi login permanen.
// =========================================
class CustomerNavigationSession {
  static String fullName = 'Pelanggan';
}

// =========================================
// BOTTOM NAVIGATION PELANGGAN
// =========================================
class CustomerBottomNavigation extends StatelessWidget {
  final int selectedIndex;

  const CustomerBottomNavigation({
    super.key,
    required this.selectedIndex,
  });

  // =========================================
  // MEMBUKA HALAMAN SESUAI MENU
  // =========================================
  void _onNavigationTapped(
      BuildContext context,
      int index,
      ) {
    // Jika tombol yang aktif ditekan,
    // tidak perlu membuka halaman baru.
    if (index == selectedIndex) {
      return;
    }

    Widget destination;

    switch (index) {
    // BERANDA
      case 0:
        destination = CustomerHomeScreen(
          fullName: CustomerNavigationSession.fullName,
        );
        break;

    // BOOKING
      case 1:
        destination = const BookingScreen();
        break;

    // RIWAYAT
      case 2:
        destination = const BookingHistoryScreen();
        break;

    // PROFIL
      case 3:
        destination = CustomerProfileScreen(
          fullName: CustomerNavigationSession.fullName,
        );
        break;

      default:
        return;
    }

    // Ganti halaman tab saat ini,
    // bukan menumpuk halaman tab baru.
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => destination,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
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
          selectedIndex: selectedIndex,
          onDestinationSelected: (index) {
            _onNavigationTapped(context, index);
          },
          destinations: const [
            // =================================
            // BERANDA
            // =================================
            NavigationDestination(
              icon: Icon(
                Icons.home_outlined,
              ),
              selectedIcon: Icon(
                Icons.home,
                color: AppColors.primary,
              ),
              label: 'Beranda',
            ),

            // =================================
            // BOOKING
            // =================================
            NavigationDestination(
              icon: Icon(
                Icons.calendar_month_outlined,
              ),
              selectedIcon: Icon(
                Icons.calendar_month,
                color: AppColors.primary,
              ),
              label: 'Booking',
            ),

            // =================================
            // RIWAYAT
            // =================================
            NavigationDestination(
              icon: Icon(
                Icons.history,
              ),
              selectedIcon: Icon(
                Icons.history,
                color: AppColors.primary,
              ),
              label: 'Riwayat',
            ),

            // =================================
            // PROFIL
            // =================================
            NavigationDestination(
              icon: Icon(
                Icons.person_outline,
              ),
              selectedIcon: Icon(
                Icons.person,
                color: AppColors.primary,
              ),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }
}