// lib/models/transaction_model.dart
//
// Model class untuk data Transaksi.
// Dengan mendefinisikan TransactionType sebagai enum (bukan plain String),
// kita mendapat compile-time safety: tidak bisa salah ketik tipe transaksi di UI.
// Ini juga membuat kode lebih mudah dibaca dan di-maintain.

enum TransactionType { credit, debit }

class TransactionModel {
  final String id;
  final TransactionType type;
  final double amount;
  final String description;
  final String senderOrRecipient;
  final DateTime timestamp;

  const TransactionModel({
    required this.id,
    required this.type,
    required this.amount,
    required this.description,
    required this.senderOrRecipient,
    required this.timestamp,
  });

  // Konversi string "credit"/"debit" dari API menjadi enum yang type-safe
  // Defensive: jika nilai tidak dikenal, default ke debit untuk menghindari crash.
  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    final typeStr = json['type']?.toString().toLowerCase() ?? 'debit';
    return TransactionModel(
      id: json['id']?.toString() ?? '',
      type: typeStr == 'credit' ? TransactionType.credit : TransactionType.debit,
      amount: double.tryParse(json['amount']?.toString() ?? '0') ?? 0.0,
      description: json['description'] ?? '',
      senderOrRecipient: json['sender_or_recipient'] ?? '',
      // Parsing ISO 8601 timestamp dari Golang backend (time.RFC3339)
      timestamp: DateTime.tryParse(json['timestamp'] ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type == TransactionType.credit ? 'credit' : 'debit',
      'amount': amount,
      'description': description,
      'sender_or_recipient': senderOrRecipient,
      'timestamp': timestamp.toIso8601String(),
    };
  }
}
