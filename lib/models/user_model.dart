// lib/models/user_model.dart
//
// Model class untuk data User.
// Menggunakan factory constructor fromJson() untuk parsing JSON dari API response.
// Pendekatan ini lebih aman dari sisi type-safety dibanding mengakses Map<String,dynamic>
// langsung di UI — jika struktur API berubah, error langsung terdeteksi di sini, bukan di UI.

class UserModel {
  final String id;
  final String name;
  final String email;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
  });

  // Factory constructor: Konversi JSON dari API → Object Dart yang strongly-typed.
  // Dipilih daripada manual assignment agar parsing terpusat dan mudah di-test.
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? '',
      email: json['email'] ?? '',
    );
  }

  // toJson() berguna jika perlu kirim data User ke API (misalnya update profile)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
    };
  }
}
