// test/widget_test.dart
//
// Widget test dasar untuk SecureWallet App.
// Verifikasi bahwa app dapat di-render tanpa crash (smoke test).

import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:secure_wallet_app/main.dart';
import 'package:secure_wallet_app/providers/auth_provider.dart';

void main() {
  testWidgets('App renders without crash (smoke test)', (WidgetTester tester) async {
    // Build app dengan Provider yang dibutuhkan
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthProvider()),
        ],
        child: const SecureWalletApp(),
      ),
    );

    // Verifikasi splash/loading screen tampil — AuthGate yang pertama muncul
    await tester.pump();
    // App berhasil di-render jika tidak ada exception
    expect(tester.takeException(), isNull);
  });
}
