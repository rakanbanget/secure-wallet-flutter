// lib/ui/widgets/balance_card_widget.dart
//
// Widget Balance Card yang:
//   1. Menerima data dari parent (DashboardScreen) — bukan ambil data sendiri
//   2. Hanya bertanggung jawab pada TAMPILAN saldo
//   3. Reusable: bisa dipakai di screen lain dengan data berbeda
//
// Desain ini mengikuti prinsip "Presentational Component" — widget tidak tahu
// dari mana data berasal, dia cukup terima data dan tampilkan.
// Ini membuat widget sangat mudah di-test dan di-preview secara isolated.

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../models/wallet_model.dart';

class BalanceCardWidget extends StatelessWidget {
  final WalletModel wallet;
  final bool isBalanceHidden; // State dikontrol oleh parent, bukan oleh widget ini
  final VoidCallback onToggleVisibility;

  const BalanceCardWidget({
    super.key,
    required this.wallet,
    required this.isBalanceHidden,
    required this.onToggleVisibility,
  });

  /// Format angka ke format mata uang lokal menggunakan NumberFormat.
  /// Contoh: 1500000.0 → "Rp 1.500.000"
  String _formatCurrency(double amount, String currency) {
    final formatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: currency == 'IDR' ? 'Rp ' : '$currency ',
      decimalDigits: 0,
    );
    return formatter.format(amount);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF6C63FF), Color(0xFF3ECFCF)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6C63FF).withValues(alpha: 0.35),
            blurRadius: 28,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Wallet ID dan tombol visibility
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total Balance',
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      color: Colors.white70,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '•••• ${wallet.walletId.length > 4 ? wallet.walletId.substring(wallet.walletId.length - 4) : wallet.walletId}',
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      color: Colors.white54,
                    ),
                  ),
                ],
              ),
              // Toggle visibility button
              // InkWell dengan borderRadius agar efek ripple mengikuti bentuk button
              GestureDetector(
                onTap: onToggleVisibility,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    isBalanceHidden
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          // Balance display dengan AnimatedSwitcher untuk transisi smooth
          // AnimatedSwitcher: ketika child berubah (hide/show), animasi crossfade otomatis
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            switchInCurve: Curves.easeIn,
            switchOutCurve: Curves.easeOut,
            child: isBalanceHidden
                ? Text(
                    '••••••••',
                    key: const ValueKey('hidden'),
                    style: GoogleFonts.outfit(
                      fontSize: 36,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: 4,
                    ),
                  )
                : Text(
                    _formatCurrency(wallet.balance, wallet.currency),
                    key: const ValueKey('visible'),
                    style: GoogleFonts.outfit(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
          ),
          const SizedBox(height: 24),
          // Divider
          Container(height: 1, color: Colors.white.withValues(alpha: 0.2)),
          const SizedBox(height: 16),
          // Owner name
          Row(
            children: [
              const Icon(Icons.person_outline, color: Colors.white70, size: 16),
              const SizedBox(width: 8),
              Text(
                wallet.ownerName,
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
