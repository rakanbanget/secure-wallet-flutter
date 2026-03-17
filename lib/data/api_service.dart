// lib/data/api_service.dart
//
// Single Responsibility: File ini adalah satu-satunya tempat yang boleh
// melakukan HTTP request. UI layer sama sekali tidak boleh import 'package:http'.
//
// Keuntungan pendekatan ini:
//   1. Jika URL backend berubah, cukup edit di satu tempat.
//   2. Authorization header otomatis di-inject — programmer UI tidak bisa lupa.
//   3. Mudah di-mock saat unit testing.
//
// Pattern ini sering disebut "Repository Pattern" atau "API Abstraction Layer".

import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/user_model.dart';
import '../models/wallet_model.dart';
import '../models/transaction_model.dart';
import 'auth_service.dart';
import 'demo_data.dart';

/// Custom exception untuk membedakan jenis error dari API.
/// Lebih informatif dari Exception generik, memudahkan handling di UI.
class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, {this.statusCode});

  @override
  String toString() => 'ApiException: $message (statusCode: $statusCode)';
}

class ApiService {
  // Base URL backend Golang. Untuk development lokal ganti dengan:
  // Android Emulator : http://10.0.2.2:8080
  // iOS Simulator    : http://localhost:8080
  // Physical Device  : http://<IP_KOMPUTER>:8080
  static const String _baseUrl = 'http://10.0.2.2:8080';

  // Timeout 15 detik adalah balance antara UX dan koneksi lambat.
  // Terlalu singkat (5s) → user sering error di koneksi 3G.
  // Terlalu lama (60s) → app terasa "hang" dan tidak responsif.
  static const Duration _timeout = Duration(seconds: 15);

  final AuthService _authService = AuthService();

  // Flag demo mode — diaktifkan via setDemoMode() oleh AuthProvider
  bool _isDemoMode = false;
  void setDemoMode(bool value) => _isDemoMode = value;

  // Singleton pattern seperti AuthService agar instance-nya shared
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  // ─── PRIVATE HELPERS ──────────────────────────────────────────────────────

  /// Buat header dasar untuk semua request JSON
  Map<String, String> _jsonHeaders() {
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
  }

  /// Buat header dengan Authorization Bearer Token.
  /// Dipanggil untuk setiap endpoint yang butuh autentikasi.
  /// Token diambil dari secure storage, bukan dari memori/variable global
  /// yang bisa hilang saat app di-background.
  Future<Map<String, String>> _authHeaders() async {
    final token = await _authService.getToken();
    if (token == null || token.isEmpty) {
      // Jika tidak ada token, throw exception agar caller bisa redirect ke login
      throw ApiException('No authentication token found', statusCode: 401);
    }
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      // Format standard OAuth 2.0 Bearer Token
      'Authorization': 'Bearer $token',
    };
  }

  /// Helper untuk handle response dari API secara konsisten.
  /// Mengkonversi HTTP error code menjadi ApiException yang informatif.
  dynamic _handleResponse(http.Response response) {
    final body = utf8.decode(response.bodyBytes);

    switch (response.statusCode) {
      case 200:
      case 201:
        return jsonDecode(body);
      case 400:
        throw ApiException('Bad request: Invalid data sent', statusCode: 400);
      case 401:
        // 401 Unauthorized: token expired atau tidak valid
        // UI harus redirect ke Login page
        throw ApiException('Session expired. Please login again.', statusCode: 401);
      case 403:
        throw ApiException('Access denied', statusCode: 403);
      case 404:
        throw ApiException('Resource not found', statusCode: 404);
      case 422:
        // Unprocessable Entity: validasi gagal di backend
        final msg = jsonDecode(body)['message'] ?? 'Validation error';
        throw ApiException(msg.toString(), statusCode: 422);
      case 500:
      case 502:
      case 503:
        throw ApiException('Server error. Please try again later.', statusCode: response.statusCode);
      default:
        throw ApiException('Unexpected error occurred', statusCode: response.statusCode);
    }
  }

  // ─── AUTH ENDPOINTS ───────────────────────────────────────────────────────

  /// Login user ke backend Golang.
  /// Return: Map dengan key 'token' dan 'user'.
  /// Throws: ApiException dengan pesan yang bisa langsung ditampilkan ke user.
  Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      final response = await http
          .post(
            Uri.parse('$_baseUrl/api/auth/login'),
            headers: _jsonHeaders(),
            // jsonEncode memastikan data di-escape dengan benar, mencegah JSON injection
            body: jsonEncode({'email': email, 'password': password}),
          )
          .timeout(
            _timeout,
            // TimeoutException diubah menjadi ApiException yang user-friendly
            onTimeout: () => throw ApiException(
              'Connection timed out. Check your internet connection.',
            ),
          );

      return _handleResponse(response) as Map<String, dynamic>;
    } on SocketException {
      // SocketException = tidak bisa connect ke server (server mati atau offline)
      throw ApiException('Cannot connect to server. Make sure the backend is running.');
    } on ApiException {
      rethrow; // ApiException sudah informatif, tidak perlu di-wrap
    } catch (e) {
      throw ApiException('An unexpected error occurred: ${e.toString()}');
    }
  }

  // ─── WALLET ENDPOINTS ─────────────────────────────────────────────────────

  /// Ambil data wallet user yang sedang login.
  /// Automatically menyertakan Bearer token di header.
  /// Jika demo mode aktif, langsung return mock data tanpa network call.
  Future<WalletModel> getWallet() async {
    // Demo mode: skip network, return mock data langsung
    if (_isDemoMode) {
      await Future.delayed(const Duration(milliseconds: 600));
      return DemoData.demoWallet;
    }
    try {
      final headers = await _authHeaders();
      final response = await http
          .get(Uri.parse('$_baseUrl/api/wallet'), headers: headers)
          .timeout(_timeout, onTimeout: () => throw ApiException('Request timed out.'));

      final data = _handleResponse(response) as Map<String, dynamic>;
      return WalletModel.fromJson(data);
    } on SocketException {
      throw ApiException('No internet connection.');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Failed to load wallet: ${e.toString()}');
    }
  }

  /// Ambil daftar transaksi user.
  /// Return: List<TransactionModel> yang siap ditampilkan di UI.
  /// Jika demo mode aktif, langsung return mock data tanpa network call.
  Future<List<TransactionModel>> getTransactions() async {
    // Demo mode: return mock transactions
    if (_isDemoMode) {
      await Future.delayed(const Duration(milliseconds: 400));
      return DemoData.demoTransactions;
    }
    try {
      final headers = await _authHeaders();
      final response = await http
          .get(Uri.parse('$_baseUrl/api/wallet/transactions'), headers: headers)
          .timeout(_timeout, onTimeout: () => throw ApiException('Request timed out.'));

      final data = _handleResponse(response);
      // Backend Golang mengembalikan array JSON, parse setiap elemen
      final List<dynamic> transactionList = data as List<dynamic>;
      return transactionList
          .map((item) => TransactionModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } on SocketException {
      throw ApiException('No internet connection.');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Failed to load transactions: ${e.toString()}');
    }
  }

  /// Ambil data profile user.
  Future<UserModel> getUserProfile() async {
    try {
      final headers = await _authHeaders();
      final response = await http
          .get(Uri.parse('$_baseUrl/api/user/profile'), headers: headers)
          .timeout(_timeout, onTimeout: () => throw ApiException('Request timed out.'));

      final data = _handleResponse(response) as Map<String, dynamic>;
      return UserModel.fromJson(data);
    } on SocketException {
      throw ApiException('No internet connection.');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Failed to load profile: ${e.toString()}');
    }
  }
}
