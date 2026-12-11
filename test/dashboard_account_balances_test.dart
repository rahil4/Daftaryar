import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daftaryar/models/management_dashboard_data.dart';
import 'package:daftaryar/screens/dashboard/widgets/account_balances_grid.dart';
import 'package:daftaryar/utils/formatters.dart';

void main() {
  testWidgets('همه موجودی‌ها از جمله صفر و منفی بدون تغییر نشان داده می‌شوند', (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const balances = [
      BankBalanceEntry(name: 'صندوق اصلی', balance: 100000),
      BankBalanceEntry(name: 'بانک نمونه', balance: -2000),
      BankBalanceEntry(name: 'صندوق دوم', balance: 0),
    ];
    await tester.pumpWidget(const MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: SingleChildScrollView(child: DashboardAccountBalances(balances: balances))),
      ),
    ));
    for (final balance in balances) {
      expect(find.text(balance.name), findsOneWidget);
      expect(find.text(formatMoney(balance.balance, withSuffix: false)), findsOneWidget);
    }
    expect(find.text('موجودی حساب‌ها · تومان'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
