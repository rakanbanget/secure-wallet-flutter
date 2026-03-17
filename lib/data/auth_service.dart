// lib/data/auth_service.dart
//
// Service untuk manajemen JWT token menggunakan flutter_secure_storage.
//
// KEAMANAN: flutter_secure_storage menyimpan data di:
//   - iOS  : Keychain (dienkripsi oleh OS, hanya bisa diakses oleh app ini)
//   - Android: EncryptedSharedPreferences (AES-256 enkripsi)
//
// Ini SANGAT berbeda dari SharedPreferences biasa yang tersimpan sebagai
// plain text di file system dan bisa dibaca oleh proses lain atau via ADB.
// Untuk app finansial seperti Wallet, ini adalah REQUIREMENT MINIMUM keamanan.

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthService {
  // Key konstan untuk storage — definisikan di satu tempat agar tidak typo
  static const String _tokenKey = 'jwt_access_token';
  static const String _userIdKey = 'user_id';

  // Storage instance dengan opsi keamanan ekstra untuk Android
  // iOptions: kSec... untuk menentukan kapan data bisa diakses di iOS
  // aOptions: encryptedSharedPreferences aktifkan AES-256 di Android
  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  // Singleton pattern: satu instance untuk seluruh app.
  // Dipilih agar tidak ada duplikasi resource dan state storage tetap konsisten.
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  /// Simpan JWT token setelah login berhasil.
  /// Async karena operasi Keychain/Keystore tidak bisa dilakukan di main thread.
  Future<void> saveToken(String token) async {
    await _storage.write(key: _tokenKey, value: token);
  }

  /// Ambil JWT token untuk dikirim sebagai Authorization header.
  /// Return null jika token belum ada (user belum login).
  Future<String?> getToken() async {
    return await _storage.read(key: _tokenKey);
  }

  /// Hapus semua data auth saat logout.
  /// Menggunakan deleteAll() memastikan tidak ada data sensitif tersisa,
  /// bahkan jika ada key baru yang ditambahkan di masa depan.
  Future<void> logout() async {
    await _storage.deleteAll();
  }

  /// Cek apakah user sudah login (ada token tersimpan).
  /// Digunakan oleh Auth Guard di main.dart untuk routing awal.
  Future<bool> isLoggedIn() async {
    final token = await _storage.read(key: _tokenKey);
    return token != null && token.isNotEmpty;
  }

  /// Simpan user ID untuk kebutuhan tampilan (tanpa harus decode JWT).
  Future<void> saveUserId(String userId) async {
    await _storage.write(key: _userIdKey, value: userId);
  }

  Future<String?> getUserId() async {
    return await _storage.read(key: _userIdKey);
  }
}
