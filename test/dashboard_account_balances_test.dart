import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daftaryar/models/management_dashboard_data.dart';
import 'package:daftaryar/screens/dashboard/widgets/account_balances_grid.dart';
import 'package:daftaryar/utils/formatters.dart';

void main() {
  Widget host(List<BankBalanceEntry> balances, {double textScale = 1}) => MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
            child: Scaffold(body: SingleChildScrollView(child: DashboardAccountBalances(balances: balances))),
          ),
        ),
      );

  testWidgets('همه موجودی‌ها از جمله صفر و منفی بدون تغییر نشان داده می‌شوند', (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const balances = [
      BankBalanceEntry(name: 'صندوق اصلی', balance: 100000),
      BankBalanceEntry(name: 'بانک نمونه', balance: -2000),
      BankBalanceEntry(name: 'صندوق دوم', balance: 0),
      BankBalanceEntry(name: 'حساب چهارم', balance: 50000),
      BankBalanceEntry(name: 'حساب پنجم', balance: 32000),
      BankBalanceEntry(name: 'حساب ششم', balance: 48000),
    ];
    await tester.pumpWidget(host(balances));
    for (final balance in balances) {
      expect(find.text(balance.name), findsOneWidget);
      expect(find.text(formatMoney(balance.balance, withSuffix: false)), findsOneWidget);
    }
    expect(find.text('موجودی حساب‌ها'), findsOneWidget);
    expect(find.text('تومان'), findsOneWidget);
    // شش حساب باید در یک کادر جمع‌وجور، نه شش کارت جداگانه نمایش داده شوند.
    expect(tester.getSize(find.byType(DashboardAccountBalances)).height, lessThan(250));
    expect(tester.takeException(), isNull);
  });

  testWidgets('تعداد فرد، نام طولانی و فونت بزرگ بدون حذف مبلغ یا سرریز', (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const balances = [
      BankBalanceEntry(name: 'حساب بانکی با نام بسیار طولانی برای آزمایش', balance: 1234567890),
      BankBalanceEntry(name: 'صندوق', balance: 0),
      BankBalanceEntry(name: 'بانک سوم', balance: -70000),
    ];
    await tester.pumpWidget(host(balances, textScale: 1.5));
    for (final balance in balances) {
      expect(find.text(balance.name), findsOneWidget);
      expect(find.text(formatMoney(balance.balance, withSuffix: false)), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });
}
