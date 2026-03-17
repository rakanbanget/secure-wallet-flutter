// lib/ui/screens/dashboard_screen.dart
//
// Dashboard Screen adalah "orchestrator" — menggunakan WalletProvider
// sebagai sumber data reaktif. Setiap perubahan (transfer, top up) di
// WalletProvider otomatis memperbarui UI lewat Consumer/context.watch().
//
// Keunggulan WalletProvider vs FutureBuilder:
//   - State tetap hidup selama session (tidak reset saat widget rebuild)
//   - Operasi lokal (transfer demo) langsung reflect ke UI tanpa API call
//   - Filter transaksi reactive — tidak perlu setState manual

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/wallet_provider.dart';
import '../../models/transaction_model.dart';
import '../widgets/balance_card_widget.dart';
import '../widgets/transaction_list_widget.dart';
import 'login_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _isBalanceHidden = false;

  @override
  void initState() {
    super.initState();
    // Load data setelah frame pertama agar context sudah tersedia
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  void _loadData() {
    final auth = context.read<AuthProvider>();
    final wallet = context.read<WalletProvider>();
    if (auth.isDemoMode) {
      wallet.loadDemoData();
    } else {
      wallet.loadWalletData();
    }
  }

  Future<void> _handleLogout() async {
    final confirm = await _showLogoutDialog();
    if (confirm != true) return;
    if (!mounted) return;
    context.read<WalletProvider>().reset();
    await context.read<AuthProvider>().logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  Future<bool?> _showLogoutDialog() {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1F3E),
        title: Text('Sign Out', style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.w600)),
        content: Text('Are you sure you want to sign out?', style: GoogleFonts.outfit(color: Colors.white70)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Cancel', style: GoogleFonts.outfit(color: Colors.white54))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE53935), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Sign Out', style: GoogleFonts.outfit()),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E27),
      body: SafeArea(
        child: Consumer<WalletProvider>(
          builder: (context, walletProvider, _) {
            if (walletProvider.status == WalletLoadStatus.loading ||
                walletProvider.status == WalletLoadStatus.idle) {
              return const Center(child: CircularProgressIndicator(color: Color(0xFF6C63FF)));
            }
            if (walletProvider.status == WalletLoadStatus.error) {
              return _buildErrorState(walletProvider.errorMessage ?? 'Unknown error');
            }
            return _buildContent(walletProvider);
          },
        ),
      ),
    );
  }

  Widget _buildContent(WalletProvider walletProvider) {
    final wallet = walletProvider.wallet!;
    final transactions = walletProvider.transactions;

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          backgroundColor: const Color(0xFF0A0E27),
          floating: true,
          snap: true,
          title: Row(
            children: [
              Container(
                width: 36, height: 36,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: [Color(0xFF6C63FF), Color(0xFF3ECFCF)]),
                ),
                child: const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 10),
              Text('SecureWallet', style: GoogleFonts.outfit(fontWeight: FontWeight.w700, color: Colors.white, fontSize: 18)),
            ],
          ),
          actions: [
            // Demo Mode badge
            Consumer<AuthProvider>(
              builder: (_, auth, __) => auth.isDemoMode
                  ? Container(
                      margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF3ECFCF).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFF3ECFCF).withValues(alpha: 0.4)),
                      ),
                      child: Text('DEMO', style: GoogleFonts.outfit(color: const Color(0xFF3ECFCF), fontSize: 11, fontWeight: FontWeight.w700)),
                    )
                  : const SizedBox.shrink(),
            ),
            IconButton(icon: const Icon(Icons.logout_rounded, color: Colors.white70), onPressed: _handleLogout, tooltip: 'Sign out'),
          ],
        ),
        SliverPadding(
          padding: const EdgeInsets.all(20),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              // Greeting
              Consumer<AuthProvider>(
                builder: (context, auth, _) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Hello, ${auth.currentUser?.name ?? 'User'} 👋',
                        style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white)),
                    const SizedBox(height: 4),
                    Text("Here's your financial overview",
                        style: GoogleFonts.outfit(fontSize: 14, color: Colors.white54)),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Balance Card — reaktif terhadap perubahan saldo
              BalanceCardWidget(
                wallet: wallet,
                isBalanceHidden: _isBalanceHidden,
                onToggleVisibility: () => setState(() => _isBalanceHidden = !_isBalanceHidden),
              ),
              const SizedBox(height: 32),

              // Quick Actions (interactive)
              _buildQuickActions(),
              const SizedBox(height: 32),

              // Transaction filter chips
              _buildFilterSection(context.watch<WalletProvider>()),
              const SizedBox(height: 16),

              // Transaction count
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Recent Transactions', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
                  Text('${transactions.length} records', style: GoogleFonts.outfit(fontSize: 13, color: Colors.white38)),
                ],
              ),
              const SizedBox(height: 16),

              // Transaction list — reactive
              TransactionListWidget(transactions: transactions),
              const SizedBox(height: 24),
            ]),
          ),
        ),
      ],
    );
  }

  // ─── FILTER SECTION ───────────────────────────────────────────────────────

  Widget _buildFilterSection(WalletProvider wp) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Type filter
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ['All', 'Credit', 'Debit'].map((type) {
              final selected = wp.typeFilter == type;
              return GestureDetector(
                onTap: () => wp.setTypeFilter(type),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: selected ? const Color(0xFF6C63FF) : Colors.white.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: selected ? const Color(0xFF6C63FF) : Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (type == 'Credit') const Icon(Icons.arrow_downward_rounded, size: 14, color: Color(0xFF00C9A7)),
                      if (type == 'Debit') const Icon(Icons.arrow_upward_rounded, size: 14, color: Color(0xFFFF6B6B)),
                      if (type != 'All') const SizedBox(width: 4),
                      Text(type, style: GoogleFonts.outfit(fontSize: 13, color: selected ? Colors.white : Colors.white60, fontWeight: selected ? FontWeight.w600 : FontWeight.w400)),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 10),
        // Date filter
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ['Today', 'This Week', 'This Month', 'This Year'].map((date) {
              final selected = wp.dateFilter == date;
              return GestureDetector(
                onTap: () => wp.setDateFilter(date),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: selected ? const Color(0xFF3ECFCF).withValues(alpha: 0.15) : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: selected ? const Color(0xFF3ECFCF) : Colors.white.withValues(alpha: 0.1),
                    ),
                  ),
                  child: Text(date, style: GoogleFonts.outfit(fontSize: 12, color: selected ? const Color(0xFF3ECFCF) : Colors.white38, fontWeight: selected ? FontWeight.w600 : FontWeight.w400)),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  // ─── QUICK ACTIONS ────────────────────────────────────────────────────────

  Widget _buildQuickActions() {
    final actions = [
      {'icon': Icons.send_rounded, 'label': 'Transfer', 'color': const Color(0xFF6C63FF), 'onTap': () => _showTransferSheet()},
      {'icon': Icons.add_rounded, 'label': 'Top Up', 'color': const Color(0xFF00C9A7), 'onTap': () => _showTopUpSheet()},
      {'icon': Icons.qr_code_scanner_rounded, 'label': 'Scan', 'color': const Color(0xFFFF9F43), 'onTap': () => _showScanSheet()},
      {'icon': Icons.bar_chart_rounded, 'label': 'Analytics', 'color': const Color(0xFF3ECFCF), 'onTap': () => _showAnalyticsSheet()},
    ];
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: actions.map((a) => _buildQuickActionItem(icon: a['icon'] as IconData, label: a['label'] as String, color: a['color'] as Color, onTap: a['onTap'] as VoidCallback)).toList(),
    );
  }

  Widget _buildQuickActionItem({required IconData icon, required String label, required Color color, required VoidCallback onTap}) {
    return Column(
      children: [
        Container(
          width: 58, height: 58,
          decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(16), border: Border.all(color: color.withValues(alpha: 0.3))),
          child: Material(
            color: Colors.transparent,
            child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(16), splashColor: color.withValues(alpha: 0.3), child: Icon(icon, color: color, size: 24)),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, style: GoogleFonts.outfit(fontSize: 12, color: Colors.white70, fontWeight: FontWeight.w500)),
      ],
    );
  }

  // ─── BOTTOM SHEETS ────────────────────────────────────────────────────────

  void _showTransferSheet() {
    final amountCtrl = TextEditingController();
    final recipientCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSheetState) => _bottomSheetWrapper(
          title: 'Transfer', icon: Icons.send_rounded, iconColor: const Color(0xFF6C63FF),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _sheetTextField(controller: recipientCtrl, label: 'Recipient Wallet / Phone', hint: 'e.g. SW-1234-5678', icon: Icons.person_outline),
              const SizedBox(height: 14),
              _sheetTextField(controller: amountCtrl, label: 'Amount (IDR)', hint: 'e.g. 500000', icon: Icons.payments_outlined, keyboardType: TextInputType.number),
              const SizedBox(height: 14),
              _sheetTextField(controller: noteCtrl, label: 'Note (optional)', hint: 'e.g. Lunch split', icon: Icons.note_outlined),
              const SizedBox(height: 24),
              _sheetActionButton(
                label: 'Confirm Transfer',
                color: const Color(0xFF6C63FF),
                onTap: () {
                  final amount = double.tryParse(amountCtrl.text.replaceAll(',', '')) ?? 0;
                  final error = context.read<WalletProvider>().transfer(amount, recipientCtrl.text, noteCtrl.text);
                  Navigator.pop(context);
                  if (error != null) {
                    ScaffoldMessenger.of(context).showSnackBar(_errorSnackBar(error));
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(_successSnackBar('Transfer of ${_formatRp(amount)} sent! 🚀'));
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showTopUpSheet() {
    showModalBottomSheet(
      context: context, backgroundColor: Colors.transparent,
      builder: (_) => _bottomSheetWrapper(
        title: 'Top Up', icon: Icons.add_circle_outline_rounded, iconColor: const Color(0xFF00C9A7),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Select Amount', style: GoogleFonts.outfit(color: Colors.white70, fontSize: 13)),
            const SizedBox(height: 12),
            // Quick amount buttons
            Wrap(
              spacing: 10, runSpacing: 10,
              children: [50000.0, 100000.0, 250000.0, 500000.0, 1000000.0, 2000000.0].map((amt) =>
                GestureDetector(
                  onTap: () {
                    Navigator.pop(context);
                    _confirmTopUp(amt, 'Bank Transfer (BCA)');
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF00C9A7).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFF00C9A7).withValues(alpha: 0.3)),
                    ),
                    child: Text(_formatRp(amt), style: GoogleFonts.outfit(color: const Color(0xFF00C9A7), fontWeight: FontWeight.w600, fontSize: 13)),
                  ),
                ),
              ).toList(),
            ),
            const SizedBox(height: 20),
            Text('Or enter amount', style: GoogleFonts.outfit(color: Colors.white70, fontSize: 13)),
            const SizedBox(height: 10),
            Builder(builder: (ctx) {
              final ctrl = TextEditingController();
              return Row(
                children: [
                  Expanded(child: _sheetTextField(controller: ctrl, label: '', hint: 'Custom amount (IDR)', icon: Icons.payments_outlined, keyboardType: TextInputType.number)),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00C9A7), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    onPressed: () {
                      final amt = double.tryParse(ctrl.text.replaceAll(',', '')) ?? 0;
                      if (amt <= 0) return;
                      Navigator.pop(context);
                      _confirmTopUp(amt, 'Custom');
                    },
                    child: const Icon(Icons.check_rounded),
                  ),
                ],
              );
            }),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _confirmTopUp(double amount, String method) {
    final error = context.read<WalletProvider>().topUp(amount, method);
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(_errorSnackBar(error));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(_successSnackBar('Top up of ${_formatRp(amount)} successful! 💰'));
    }
  }

  void _showScanSheet() {
    showModalBottomSheet(
      context: context, backgroundColor: Colors.transparent,
      builder: (_) => _bottomSheetWrapper(
        title: 'Scan QR / Receive', icon: Icons.qr_code_rounded, iconColor: const Color(0xFFFF9F43),
        child: Column(
          children: [
            // QR Code placeholder — shows user's own QR to receive payment
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.qr_code_2_rounded, color: Color(0xFF0A0E27), size: 160),
            ),
            const SizedBox(height: 16),
            Text('Your QR Code', style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 16)),
            const SizedBox(height: 6),
            Text('Share this to receive payment', style: GoogleFonts.outfit(color: Colors.white54, fontSize: 13)),
            const SizedBox(height: 24),
            // Simulate receive payment button
            _sheetActionButton(
              label: '✅  Simulate Receive Rp 100.000',
              color: const Color(0xFFFF9F43),
              onTap: () {
                context.read<WalletProvider>().receivePayment(100000, 'QR Payment');
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(_successSnackBar('Received Rp 100.000 via QR! ✅'));
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showAnalyticsSheet() {
    final wp = context.read<WalletProvider>();
    // Calculate summary from all transactions
    double totalIn = 0;
    double totalOut = 0;
    int creditCount = 0;
    int debitCount = 0;

    for (final t in wp.transactions) {
      if (t.type == TransactionType.credit) {
        totalIn += t.amount;
        creditCount++;
      } else {
        totalOut += t.amount;
        debitCount++;
      }
    }

    showModalBottomSheet(
      context: context, backgroundColor: Colors.transparent,
      builder: (_) => _bottomSheetWrapper(
        title: 'Analytics', icon: Icons.bar_chart_rounded, iconColor: const Color(0xFF3ECFCF),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Period: ${wp.dateFilter}', style: GoogleFonts.outfit(color: Colors.white54, fontSize: 13)),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _analyticCard('Total In', _formatRp(totalIn), '$creditCount tx', const Color(0xFF00C9A7))),
                const SizedBox(width: 12),
                Expanded(child: _analyticCard('Total Out', _formatRp(totalOut), '$debitCount tx', const Color(0xFFFF6B6B))),
              ],
            ),
            const SizedBox(height: 12),
            _analyticCard('Net Balance Change', _formatRp(totalIn - totalOut), totalIn >= totalOut ? '📈 Positive' : '📉 Negative', const Color(0xFF3ECFCF)),
            const SizedBox(height: 24),
            // Simple bar chart
            Text('Income vs Expense', style: GoogleFonts.outfit(color: Colors.white70, fontSize: 13)),
            const SizedBox(height: 12),
            _buildSimpleBarChart(totalIn, totalOut),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _analyticCard(String title, String value, String sub, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: GoogleFonts.outfit(color: Colors.white54, fontSize: 12)),
          const SizedBox(height: 6),
          Text(value, style: GoogleFonts.outfit(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(sub, style: GoogleFonts.outfit(color: color, fontSize: 12, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildSimpleBarChart(double income, double expense) {
    final max = income > expense ? income : expense;
    if (max == 0) return const SizedBox.shrink();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _bar('Income', income, max, const Color(0xFF00C9A7)),
        _bar('Expense', expense, max, const Color(0xFFFF6B6B)),
      ],
    );
  }

  Widget _bar(String label, double value, double max, Color color) {
    final ratio = value / max;
    return Column(
      children: [
        Text(_formatRp(value), style: GoogleFonts.outfit(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        AnimatedContainer(
          duration: const Duration(milliseconds: 500),
          width: 80,
          height: 80 * ratio,
          decoration: BoxDecoration(color: color.withValues(alpha: 0.7), borderRadius: const BorderRadius.vertical(top: Radius.circular(8))),
        ),
        const SizedBox(height: 6),
        Text(label, style: GoogleFonts.outfit(color: Colors.white54, fontSize: 12)),
      ],
    );
  }

  // ─── SHEET HELPERS ────────────────────────────────────────────────────────

  Widget _bottomSheetWrapper({required String title, required IconData icon, required Color iconColor, required Widget child}) {
    return Container(
      padding: EdgeInsets.only(left: 24, right: 24, top: 24, bottom: MediaQuery.of(context).viewInsets.bottom + 24),
      decoration: const BoxDecoration(color: Color(0xFF141832), borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Container(width: 40, height: 4, margin: const EdgeInsets.only(bottom: 20), decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)))),
            Row(children: [
              Container(width: 40, height: 40, decoration: BoxDecoration(color: iconColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: iconColor, size: 20)),
              const SizedBox(width: 12),
              Text(title, style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
            ]),
            const SizedBox(height: 24),
            child,
          ],
        ),
      ),
    );
  }

  Widget _sheetTextField({required TextEditingController controller, required String label, required String hint, required IconData icon, TextInputType keyboardType = TextInputType.text}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label.isNotEmpty) ...[Text(label, style: GoogleFonts.outfit(fontSize: 12, color: Colors.white54)), const SizedBox(height: 6)],
        TextField(
          controller: controller, keyboardType: keyboardType,
          style: GoogleFonts.outfit(color: Colors.white, fontSize: 14),
          decoration: InputDecoration(
            hintText: hint, hintStyle: GoogleFonts.outfit(color: Colors.white24, fontSize: 13),
            prefixIcon: Icon(icon, color: Colors.white38, size: 18),
            filled: true, fillColor: Colors.white.withValues(alpha: 0.06),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1))),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF6C63FF), width: 1.5)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),
      ],
    );
  }

  Widget _sheetActionButton({required String label, required Color color, required VoidCallback onTap}) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(backgroundColor: color, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 0),
      onPressed: onTap,
      child: Text(label, style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w600)),
    );
  }

  // ─── SNACK BARS ───────────────────────────────────────────────────────────

  SnackBar _successSnackBar(String message) => SnackBar(
    content: Row(children: [const Icon(Icons.check_circle_outline_rounded, color: Colors.white, size: 18), const SizedBox(width: 10), Expanded(child: Text(message, style: GoogleFonts.outfit(color: Colors.white, fontSize: 13)))]),
    backgroundColor: const Color(0xFF00A693), behavior: SnackBarBehavior.floating,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    margin: const EdgeInsets.all(16), duration: const Duration(seconds: 3),
  );

  SnackBar _errorSnackBar(String message) => SnackBar(
    content: Row(children: [const Icon(Icons.error_outline, color: Colors.white, size: 18), const SizedBox(width: 10), Expanded(child: Text(message, style: GoogleFonts.outfit(color: Colors.white, fontSize: 13)))]),
    backgroundColor: const Color(0xFFE53935), behavior: SnackBarBehavior.floating,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    margin: const EdgeInsets.all(16), duration: const Duration(seconds: 4),
  );

  // ─── ERROR STATE ──────────────────────────────────────────────────────────

  Widget _buildErrorState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off_rounded, color: Colors.white38, size: 64),
            const SizedBox(height: 20),
            Text('Connection Error', style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white)),
            const SizedBox(height: 10),
            Text(message, textAlign: TextAlign.center, style: GoogleFonts.outfit(fontSize: 14, color: Colors.white54)),
            const SizedBox(height: 28),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6C63FF), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              onPressed: _loadData,
              icon: const Icon(Icons.refresh_rounded),
              label: Text('Try Again', style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }

  // ─── HELPERS ─────────────────────────────────────────────────────────────

  String _formatRp(double amount) => NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(amount);
}
