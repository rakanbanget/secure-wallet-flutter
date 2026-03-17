// lib/data/demo_data.dart
//
// File ini menyimpan semua mock data untuk Demo Mode.
// Dipisahkan dari logic utama agar mudah dihapus saat production.
//
// Pattern ini disebut "Stub/Mock Data Layer" — sering dipakai saat:
//   1. Backend belum siap tapi frontend harus berjalan
//   2. Demo untuk client / portofolio
//   3. UI Testing tanpa network dependency

import '../models/user_model.dart';
import '../models/wallet_model.dart';
import '../models/transaction_model.dart';

class DemoData {
  // Demo user yang akan ditampilkan setelah "login" demo
  static const UserModel demoUser = UserModel(
    id: 'demo-001',
    name: 'Aqil Arakan',
    email: 'aqil@securewallet.dev',
  );

  // Demo wallet dengan saldo yang terlihat realistis
  static const WalletModel demoWallet = WalletModel(
    walletId: 'SW-8842-9901',
    balance: 24750000,
    currency: 'IDR',
    ownerName: 'Aqil Arakan',
  );

  // Demo transaksi — bermacam jenis untuk menunjukkan semua fitur UI
  static final List<TransactionModel> demoTransactions = [
    TransactionModel(
      id: 'TRX-001',
      type: TransactionType.credit,
      amount: 5000000,
      description: 'Salary Transfer',
      senderOrRecipient: 'PT. Tech Startup Indonesia',
      timestamp: DateTime.now().subtract(const Duration(hours: 2)),
    ),
    TransactionModel(
      id: 'TRX-002',
      type: TransactionType.debit,
      amount: 150000,
      description: 'Tokopedia Purchase',
      senderOrRecipient: 'Tokopedia',
      timestamp: DateTime.now().subtract(const Duration(hours: 5)),
    ),
    TransactionModel(
      id: 'TRX-003',
      type: TransactionType.debit,
      amount: 450000,
      description: 'Electricity Bill',
      senderOrRecipient: 'PLN',
      timestamp: DateTime.now().subtract(const Duration(days: 1)),
    ),
    TransactionModel(
      id: 'TRX-004',
      type: TransactionType.credit,
      amount: 2000000,
      description: 'Transfer from Friend',
      senderOrRecipient: 'Budi Santoso',
      timestamp: DateTime.now().subtract(const Duration(days: 2)),
    ),
    TransactionModel(
      id: 'TRX-005',
      type: TransactionType.debit,
      amount: 85000,
      description: 'Netflix Subscription',
      senderOrRecipient: 'Netflix',
      timestamp: DateTime.now().subtract(const Duration(days: 3)),
    ),
    TransactionModel(
      id: 'TRX-006',
      type: TransactionType.debit,
      amount: 320000,
      description: 'Grab Food Order',
      senderOrRecipient: 'GrabFood',
      timestamp: DateTime.now().subtract(const Duration(days: 3, hours: 4)),
    ),
    TransactionModel(
      id: 'TRX-007',
      type: TransactionType.credit,
      amount: 750000,
      description: 'Freelance Payment',
      senderOrRecipient: 'Ahmad Rizky',
      timestamp: DateTime.now().subtract(const Duration(days: 5)),
    ),
    TransactionModel(
      id: 'TRX-008',
      type: TransactionType.debit,
      amount: 1200000,
      description: 'Internet & Phone Bill',
      senderOrRecipient: 'Telkomsel',
      timestamp: DateTime.now().subtract(const Duration(days: 7)),
    ),
  ];
}
