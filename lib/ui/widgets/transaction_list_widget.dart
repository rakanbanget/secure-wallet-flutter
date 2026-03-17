// lib/ui/widgets/transaction_list_widget.dart
//
// Menerima List<TransactionModel> dari parent dan menampilkannya.
// Widget ini TIDAK melakukan API call sendiri — data datang dari DashboardScreen.
//
// Kenapa? Ini mengikuti pola "Lift State Up" dari Flutter best practices:
//   - DashboardScreen yang tahu kapan data harus di-refresh
//   - TransactionListWidget hanya fokus pada tampilan
//   - Easier to test: cukup pass mock data tanpa spinner/loading
//
// Penggunaan ListView.builder (bukan ListView langsung):
//   - Lazy rendering: hanya widget yang terlihat di layar yang dibuild
//   - Memory efficient untuk list panjang (ratusan transaksi)

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../models/transaction_model.dart';

class TransactionListWidget extends StatelessWidget {
  final List<TransactionModel> transactions;

  const TransactionListWidget({
    super.key,
    required this.transactions,
  });

  @override
  Widget build(BuildContext context) {
    if (transactions.isEmpty) {
      return _buildEmptyState();
    }

    return ListView.builder(
      // shrinkWrap + NeverScrollableScrollPhysics karena widget ini
      // ada di dalam SingleChildScrollView di DashboardScreen.
      // Mencegah conflicting scroll area yang bisa menyebabkan error.
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: transactions.length,
      itemBuilder: (context, index) {
        return _buildTransactionItem(transactions[index]);
      },
    );
  }

  Widget _buildTransactionItem(TransactionModel transaction) {
    final isCredit = transaction.type == TransactionType.credit;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          // Icon container dengan warna berbeda untuk credit vs debit
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isCredit
                  ? const Color(0xFF00C9A7).withValues(alpha: 0.15)
                  : const Color(0xFFFF6B6B).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isCredit
                  ? Icons.arrow_downward_rounded
                  : Icons.arrow_upward_rounded,
              color: isCredit
                  ? const Color(0xFF00C9A7)
                  : const Color(0xFFFF6B6B),
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          // Transaction details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  transaction.description,
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  transaction.senderOrRecipient,
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    color: Colors.white54,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  // Format tanggal yang informatif: "18 Mar 2026, 02:04"
                  DateFormat('dd MMM yyyy, HH:mm').format(transaction.timestamp),
                  style: GoogleFonts.outfit(
                    fontSize: 11,
                    color: Colors.white38,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Amount dengan + untuk credit dan - untuk debit
          Text(
            '${isCredit ? '+' : '-'} ${_formatAmount(transaction.amount)}',
            style: GoogleFonts.outfit(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: isCredit
                  ? const Color(0xFF00C9A7)
                  : const Color(0xFFFF6B6B),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(
          children: [
            Icon(
              Icons.receipt_long_outlined,
              color: Colors.white.withValues(alpha: 0.3),
              size: 52,
            ),
            const SizedBox(height: 14),
            Text(
              'No transactions yet',
              style: GoogleFonts.outfit(
                fontSize: 15,
                color: Colors.white38,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatAmount(double amount) {
    final formatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    return formatter.format(amount);
  }
}
