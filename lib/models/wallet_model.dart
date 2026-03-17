// lib/models/wallet_model.dart
//
// Model class untuk data Wallet (saldo, mata uang, ID wallet).
// Memisahkan model dari UI mengikuti prinsip Clean Architecture:
// UI tidak perlu tahu format data dari API, cukup konsumsi object ini.

class WalletModel {
  final String walletId;
  final double balance;
  final String currency;
  final String ownerName;

  const WalletModel({
    required this.walletId,
    required this.balance,
    required this.currency,
    required this.ownerName,
  });

  // Parsing JSON dari endpoint GET /api/wallet
  factory WalletModel.fromJson(Map<String, dynamic> json) {
    return WalletModel(
      walletId: json['wallet_id']?.toString() ?? '',
      // Gunakan tryParse sebagai defensive coding — hindari crash jika API
      // mengirim balance sebagai String bukan Number
      balance: double.tryParse(json['balance']?.toString() ?? '0') ?? 0.0,
      currency: json['currency'] ?? 'IDR',
      ownerName: json['owner_name'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'wallet_id': walletId,
      'balance': balance,
      'currency': currency,
      'owner_name': ownerName,
    };
  }
}
