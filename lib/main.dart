// lib/main.dart
//
// Entry point aplikasi. Tanggung jawab utama:
//   1. Setup dependency injection (Provider)
//   2. Auth Guard: routing awal berdasarkan status token
//
// Kenapa MultiProvider di root?
//   - Provider yang didefinisikan di root bisa diakses dari MANA SAJA di widget tree
//   - Ini adalah standard pattern agar state tidak perlu di-pass manual lewat constructor
//
// Kenapa cek auth di sini bukan di SplashScreen?
//   - Lebih clean: routing logic terpusat di satu tempat
//   - Menghindari flash of unauthenticated content (layar login muncul sebentar sebelum redirect)

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'providers/wallet_provider.dart';
import 'ui/screens/login_screen.dart';
import 'ui/screens/dashboard_screen.dart';

void main() {
  // WidgetsFlutterBinding.ensureInitialized() WAJIB dipanggil sebelum
  // operasi async apapun di main(). Ini memastikan Flutter engine sudah
  // siap sebelum kita melakukan operasi platform-channel seperti secure storage.
  WidgetsFlutterBinding.ensureInitialized();

  runApp(
    // MultiProvider di root: inject semua global state provider di sini
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => WalletProvider()),
      ],
      child: const SecureWalletApp(),
    ),
  );
}

class SecureWalletApp extends StatelessWidget {
  const SecureWalletApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SecureWallet',
      debugShowCheckedModeBanner: false,
      // Dark theme sebagai default untuk app finansial — lebih premium
      // dan mengurangi eye strain saat melihat angka besar
      theme: ThemeData(
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF6C63FF),
          secondary: Color(0xFF3ECFCF),
          surface: Color(0xFF141832),
        ),
        useMaterial3: true,
        // Pastikan semua Scaffold punya background gelap
        scaffoldBackgroundColor: const Color(0xFF0A0E27),
        // Snackbar theme konsisten
        snackBarTheme: const SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
        ),
      ),
      // AppRouter: AuthGate menentukan screen awal
      home: const AuthGate(),
    );
  }
}

/// Auth Guard Widget.
///
/// Cek token di secure storage saat pertama kali dibuka.
/// Ini adalah implementasi "Protected Route" di Flutter.
///
/// Alur:
///   1. Tampilkan SplashScreen (loading) sambil cek token
///   2. Jika token ada → Dashboard
///   3. Jika tidak ada → Login
///
/// Kenapa FutureBuilder dan bukan Navigator langsung?
///   - FutureBuilder menangani async operation secara deklaratif
///   - Tidak perlu setState manual, cukup return widget yang sesuai
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  @override
  void initState() {
    super.initState();
    // Trigger pengecekan auth status saat widget pertama kali dibuat
    // Menggunakan addPostFrameCallback agar context sudah siap saat dipanggil
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AuthProvider>().checkAuthStatus();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        switch (auth.status) {
          case AuthStatus.unknown:
          case AuthStatus.loading:
            // Splash / Loading screen saat cek token awal
            return _buildSplashScreen();

          case AuthStatus.authenticated:
            // Token valid → langsung ke Dashboard
            return const DashboardScreen();

          case AuthStatus.unauthenticated:
            // Tidak ada token / token expired → Login
            return const LoginScreen();
        }
      },
    );
  }

  Widget _buildSplashScreen() {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E27),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [Color(0xFF6C63FF), Color(0xFF3ECFCF)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF6C63FF).withValues(alpha: 0.4),
                    blurRadius: 24,
                    spreadRadius: 4,
                  ),
                ],
              ),
              child: const Icon(
                Icons.account_balance_wallet_rounded,
                color: Colors.white,
                size: 38,
              ),
            ),
            const SizedBox(height: 24),
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                color: Color(0xFF6C63FF),
                strokeWidth: 2.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
