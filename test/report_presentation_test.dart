import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daftaryar/screens/reports/widgets/report_presentation.dart';
import 'package:daftaryar/utils/formatters.dart';

Widget reportHost(Widget child) => MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    );

void main() {
  testWidgets('اختلاف منفی با علامت و توضیح قابل مشاهده است', (tester) async {
    await tester.pumpWidget(reportHost(const ReportBalanceCard(
      title: 'اختلاف این بازه',
      explanation: 'دریافتی − هزینه − برداشت مالک/شرکا',
      amount: -1500,
      emphasized: true,
    )));
    expect(find.text(formatMoney(-1500)), findsOneWidget);
    expect(find.text('دریافتی − هزینه − برداشت مالک/شرکا'), findsOneWidget);
  });

  testWidgets('کارت دسته جزئیات را باز می‌کند و مقدار را تغییر نمی‌دهد', (tester) async {
    var tapped = false;
    await tester.pumpWidget(reportHost(CashReportSummaryTile(
      label: 'دریافتی', amount: 7200, color: Colors.green,
      icon: Icons.arrow_downward, onTap: () => tapped = true,
    )));
    expect(find.text('دریافتی'), findsOneWidget);
    expect(find.text(formatMoney(7200)), findsOneWidget);
    await tester.tap(find.text('دریافتی'));
    expect(tapped, isTrue);
  });

  testWidgets('کارت سند فقط جزئیات موجود را نشان می‌دهد و قابل لمس است', (tester) async {
    var tapped = false;
    await tester.pumpWidget(reportHost(ReportTransactionCard(
      description: 'برداشت مالک', date: '1404/01/01', entryId: 12, amount: 1500,
      counterparty: null, project: null, cashAccounts: const ['صندوق', 'بانک'],
      onTap: () => tapped = true,
    )));
    expect(find.text('برداشت مالک'), findsOneWidget);
    expect(find.text(formatMoney(1500)), findsOneWidget);
    expect(find.textContaining('شماره سند: ۱۲'), findsOneWidget);
    expect(find.text('صندوق/بانک در سند: صندوق، بانک'), findsOneWidget);
    expect(find.textContaining('طرف حساب:'), findsNothing);
    expect(find.textContaining('پروژه:'), findsNothing);
    await tester.tap(find.text('برداشت مالک'));
    expect(tapped, isTrue);
  });

  testWidgets('کارت‌ها در عرض کم و متن بزرگ سرریز نمی‌شوند', (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(reportHost(MediaQuery(
      data: const MediaQueryData(textScaler: TextScaler.linear(1.2)),
      child: Column(children: [
        CashReportSummaryTile(
          label: 'برداشت مالک/شرکا', amount: 1234567890, color: Colors.red,
          icon: Icons.arrow_upward, onTap: () {},
        ),
        const ReportBalanceCard(
          title: 'موجودی کل صندوق/بانک',
          explanation: 'تا پایان بازه؛ شامل مانده‌های پیشین.',
          amount: -1234567890,
        ),
        ReportTransactionCard(
          description: 'شرح طولانی برای برداشت مالک و شرکا',
          date: '1404/01/01', entryId: 12, amount: 1234567890,
          counterparty: 'نام طرف حساب', project: 'نام پروژه',
          cashAccounts: const ['صندوق اصلی', 'حساب جاری بانک'], onTap: () {},
        ),
      ]),
    )));
    expect(tester.takeException(), isNull);
  });
}
