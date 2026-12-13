import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'screens/home/public_home_screen.dart';
import 'screens/home/customer_home_screen.dart';
import 'services/auth_service.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // =========================================
  // PENGATURAN STATUS BAR DAN NAVIGASI ANDROID
  // =========================================
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
      systemNavigationBarDividerColor: Colors.white,
    ),
  );

  runApp(const StudioSelfPhotoApp());
}

class StudioSelfPhotoApp extends StatelessWidget {
  const StudioSelfPhotoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Studio Self-Photo',
      theme: AppTheme.light,

      // Periksa sesi sebelum menentukan halaman awal.
      home: const AuthStartupScreen(),
    );
  }
}

// ============================================
// PEMERIKSAAN LOGIN SAAT APLIKASI DIBUKA
// ============================================
class AuthStartupScreen extends StatefulWidget {
  const AuthStartupScreen({super.key});

  @override
  State<AuthStartupScreen> createState() =>
      _AuthStartupScreenState();
}

class _AuthStartupScreenState extends State<AuthStartupScreen> {
  late final Future<AuthResult> _sessionFuture;

  @override
  void initState() {
    super.initState();
    _sessionFuture = AuthService.checkSession();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AuthResult>(
      future: _sessionFuture,
      builder: (context, snapshot) {
        // Sedang memeriksa token yang tersimpan.
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        final result = snapshot.data;

        // Token valid: langsung masuk Beranda Customer.
        if (result != null && result.success && result.user != null) {
          final fullName =
              result.user!['full_name']?.toString() ?? '';

          return CustomerHomeScreen(
            fullName: fullName,
          );
        }

        // Belum login atau sesi tidak valid.
        return const PublicHomeScreen();
      },
    );
  }
}