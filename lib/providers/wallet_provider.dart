// lib/providers/wallet_provider.dart
//
// WalletProvider mengelola state wallet dan transaksi secara reaktif.
// Dengan ChangeNotifier, setiap perubahan (top up, transfer) otomatis
// rebuild widget yang listen — tidak perlu refresh manual.
//
// Pola ini memisahkan "business logic transaksi" dari UI,
// sehingga DashboardScreen hanya perlu read state dan panggil method.

import 'package:flutter/foundation.dart';
import '../data/api_service.dart';
import '../data/demo_data.dart';
import '../models/wallet_model.dart';
import '../models/transaction_model.dart';

enum WalletLoadStatus { idle, loading, loaded, error }

class WalletProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();

  WalletLoadStatus _status = WalletLoadStatus.idle;
  WalletModel? _wallet;
  List<TransactionModel> _allTransactions = [];
  List<TransactionModel> _filteredTransactions = [];
  String? _errorMessage;

  // Filter state
  String _typeFilter = 'All';       // 'All', 'Credit', 'Debit'
  String _dateFilter = 'This Month'; // 'Today', 'This Week', 'This Month', 'This Year'

  // Getters
  WalletLoadStatus get status => _status;
  WalletModel? get wallet => _wallet;
  List<TransactionModel> get transactions => _filteredTransactions;
  String? get errorMessage => _errorMessage;
  String get typeFilter => _typeFilter;
  String get dateFilter => _dateFilter;

  /// Load data wallet — detects demo mode dari ApiService flag.
  Future<void> loadWalletData() async {
    _status = WalletLoadStatus.loading;
    notifyListeners();

    try {
      // Future.wait: paralel fetch wallet dan transaksi
      final results = await Future.wait([
        _apiService.getWallet(),
        _apiService.getTransactions(),
      ]);

      _wallet = results[0] as WalletModel;
      _allTransactions = results[1] as List<TransactionModel>;
      _applyFilters();
      _status = WalletLoadStatus.loaded;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('ApiException: ', '');
      _status = WalletLoadStatus.error;
    }
    notifyListeners();
  }

  // ─── TRANSFER ─────────────────────────────────────────────────────────────

  /// Lakukan transfer — kurangi saldo dan tambah transaksi baru.
  /// Return: null = sukses, String = pesan error.
  String? transfer(double amount, String recipient, String note) {
    if (_wallet == null) return 'Wallet not loaded';
    if (amount <= 0) return 'Amount must be greater than 0';
    if (amount > _wallet!.balance) return 'Insufficient balance';
    if (recipient.trim().isEmpty) return 'Recipient is required';

    // Kurangi saldo
    _wallet = WalletModel(
      walletId: _wallet!.walletId,
      balance: _wallet!.balance - amount,
      currency: _wallet!.currency,
      ownerName: _wallet!.ownerName,
    );

    // Tambah transaksi baru di paling atas
    final newTrx = TransactionModel(
      id: 'TRX-${DateTime.now().millisecondsSinceEpoch}',
      type: TransactionType.debit,
      amount: amount,
      description: note.trim().isEmpty ? 'Transfer' : note.trim(),
      senderOrRecipient: recipient.trim(),
      timestamp: DateTime.now(),
    );

    _allTransactions = [newTrx, ..._allTransactions];
    _applyFilters();
    notifyListeners();
    return null; // sukses
  }

  // ─── TOP UP ────────────────────────────────────────────────────────────────

  /// Tambah saldo dan catat sebagai transaksi credit.
  String? topUp(double amount, String method) {
    if (_wallet == null) return 'Wallet not loaded';
    if (amount <= 0) return 'Amount must be greater than 0';

    _wallet = WalletModel(
      walletId: _wallet!.walletId,
      balance: _wallet!.balance + amount,
      currency: _wallet!.currency,
      ownerName: _wallet!.ownerName,
    );

    final newTrx = TransactionModel(
      id: 'TRX-${DateTime.now().millisecondsSinceEpoch}',
      type: TransactionType.credit,
      amount: amount,
      description: 'Top Up via $method',
      senderOrRecipient: method,
      timestamp: DateTime.now(),
    );

    _allTransactions = [newTrx, ..._allTransactions];
    _applyFilters();
    notifyListeners();
    return null;
  }

  // ─── SCAN (RECEIVE PAYMENT) ────────────────────────────────────────────────

  /// Simulasi menerima pembayaran via QR scan.
  void receivePayment(double amount, String from) {
    if (_wallet == null) return;

    _wallet = WalletModel(
      walletId: _wallet!.walletId,
      balance: _wallet!.balance + amount,
      currency: _wallet!.currency,
      ownerName: _wallet!.ownerName,
    );

    final newTrx = TransactionModel(
      id: 'TRX-${DateTime.now().millisecondsSinceEpoch}',
      type: TransactionType.credit,
      amount: amount,
      description: 'QR Payment Received',
      senderOrRecipient: from,
      timestamp: DateTime.now(),
    );

    _allTransactions = [newTrx, ..._allTransactions];
    _applyFilters();
    notifyListeners();
  }

  // ─── FILTER ────────────────────────────────────────────────────────────────

  void setTypeFilter(String type) {
    _typeFilter = type;
    _applyFilters();
    notifyListeners();
  }

  void setDateFilter(String date) {
    _dateFilter = date;
    _applyFilters();
    notifyListeners();
  }

  void resetFilters() {
    _typeFilter = 'All';
    _dateFilter = 'This Month';
    _applyFilters();
    notifyListeners();
  }

  void _applyFilters() {
    var filtered = List<TransactionModel>.from(_allTransactions);

    // Filter by type
    if (_typeFilter == 'Credit') {
      filtered = filtered.where((t) => t.type == TransactionType.credit).toList();
    } else if (_typeFilter == 'Debit') {
      filtered = filtered.where((t) => t.type == TransactionType.debit).toList();
    }

    // Filter by date
    final now = DateTime.now();
    DateTime cutoff;
    switch (_dateFilter) {
      case 'Today':
        cutoff = DateTime(now.year, now.month, now.day);
        break;
      case 'This Week':
        cutoff = now.subtract(const Duration(days: 7));
        break;
      case 'This Year':
        cutoff = DateTime(now.year, 1, 1);
        break;
      case 'This Month':
      default:
        cutoff = DateTime(now.year, now.month, 1);
        break;
    }
    filtered = filtered.where((t) => t.timestamp.isAfter(cutoff)).toList();

    _filteredTransactions = filtered;
  }

  /// Reset semua state (dipanggil saat logout)
  void reset() {
    _status = WalletLoadStatus.idle;
    _wallet = null;
    _allTransactions = [];
    _filteredTransactions = [];
    _errorMessage = null;
    _typeFilter = 'All';
    _dateFilter = 'This Month';
  }

  /// Load demo data (dipanggil dari DashboardScreen saat demo mode)
  void loadDemoData() {
    _wallet = DemoData.demoWallet;
    _allTransactions = List.from(DemoData.demoTransactions);
    _applyFilters();
    _status = WalletLoadStatus.loaded;
    notifyListeners();
  }
}
