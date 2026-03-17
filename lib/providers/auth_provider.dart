// lib/providers/auth_provider.dart
//
// AuthProvider adalah "single source of truth" untuk state autentikasi di seluruh app.
// Menggunakan ChangeNotifier (Provider pattern) karena:
//   1. Sederhana dan bawan Flutter SDK — tidak perlu library tambahan yang berlebihan
//   2. Terintegrasi dengan Consumer/context.watch() di widget tree
//   3. Di interview: bisa menjelaskan konsep reaktif state dengan mudah
//
// Alternatif yang lebih kompleks (Riverpod, BLoC) dipertimbangkan tapi ditolak
// karena over-engineering untuk scope aplikasi ini.

import 'package:flutter/foundation.dart';
import '../data/auth_service.dart';
import '../data/api_service.dart';
import '../data/demo_data.dart';
import '../models/user_model.dart';

// State enum untuk merepresentasikan kondisi autentikasi
enum AuthStatus { unknown, authenticated, unauthenticated, loading }

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final ApiService _apiService = ApiService();

  AuthStatus _status = AuthStatus.unknown;
  UserModel? _currentUser;
  String? _errorMessage;
  bool _isDemoMode = false;

  // Getter — UI baca state melalui ini, bukan langsung akses private field
  AuthStatus get status => _status;
  UserModel? get currentUser => _currentUser;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  bool get isDemoMode => _isDemoMode;

  /// Dipanggil saat app pertama kali dibuka.
  /// Cek token di secure storage untuk menentukan routing awal (Auth Guard).
  Future<void> checkAuthStatus() async {
    _setStatus(AuthStatus.loading);
    final loggedIn = await _authService.isLoggedIn();
    if (loggedIn) {
      _setStatus(AuthStatus.authenticated);
    } else {
      _setStatus(AuthStatus.unauthenticated);
    }
  }

  /// Login dengan email dan password via backend.
  /// Return true jika berhasil, false jika gagal (dengan errorMessage di-set).
  Future<bool> login(String email, String password) async {
    _setStatus(AuthStatus.loading);
    _errorMessage = null;
    _isDemoMode = false;

    try {
      final response = await _apiService.login(email, password);

      // Simpan JWT token ke secure storage
      final token = response['token']?.toString() ?? '';
      if (token.isEmpty) {
        throw ApiException('Invalid server response: no token received');
      }
      await _authService.saveToken(token);

      // Parse dan simpan data user
      if (response['user'] != null) {
        _currentUser = UserModel.fromJson(response['user'] as Map<String, dynamic>);
        if (_currentUser!.id.isNotEmpty) {
          await _authService.saveUserId(_currentUser!.id);
        }
      }

      _setStatus(AuthStatus.authenticated);
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _setStatus(AuthStatus.unauthenticated);
      return false;
    } catch (e) {
      _errorMessage = 'An unexpected error occurred';
      _setStatus(AuthStatus.unauthenticated);
      return false;
    }
  }

  /// Demo login — bypass API, langsung masuk dengan data mock.
  /// Digunakan untuk testing UI / portofolio demo tanpa backend.
  /// Tidak menyimpan token ke storage karena ini bukan sesi nyata.
  Future<void> loginAsDemo() async {
    _setStatus(AuthStatus.loading);
    _errorMessage = null;

    // Simulasi loading sebentar agar transisinya terasa natural
    await Future.delayed(const Duration(milliseconds: 800));

    // Aktifkan demo mode di ApiService (singleton) agar getWallet/getTransactions
    // mengembalikan mock data tanpa network call
    _apiService.setDemoMode(true);

    _isDemoMode = true;
    _currentUser = DemoData.demoUser;
    _setStatus(AuthStatus.authenticated);
  }

  /// Logout: hapus token dan reset state
  Future<void> logout() async {
    if (!_isDemoMode) {
      await _authService.logout();
    }
    _currentUser = null;
    _errorMessage = null;
    _isDemoMode = false;
    _setStatus(AuthStatus.unauthenticated);
  }

  // Helper privat untuk update status dan notifikasi listener sekaligus.
  void _setStatus(AuthStatus status) {
    _status = status;
    notifyListeners();
  }
}
