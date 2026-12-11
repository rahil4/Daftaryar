import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daftaryar/models/management_dashboard_data.dart';
import 'package:daftaryar/screens/dashboard/widgets/combo_trend_chart_widget.dart';
import 'package:daftaryar/utils/formatters.dart';

Widget host(Widget child) => MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    );

void main() {
  List<TrendPoint> series(List<double?> values) => [
        for (var i = 0; i < values.length; i++)
          TrendPoint(label: 'روز ${pn(i + 1)}', value: values[i]),
      ];

  testWidgets('لمس نمودار مقادیر دقیق و تفاوت صفر با داده ناموجود را نشان می‌دهد', (tester) async {
    await tester.pumpWidget(host(ComboTrendChartWidget(
      title: 'درآمد و هزینه',
      income: series([100, null]),
      expense: series([0, -20]),
      receipts: series([null, 50]),
    )));
    final box = tester.getRect(find.byKey(const ValueKey('dashboard-trend-chart')));
    await tester.tapAt(Offset(box.left + 50 + (box.width - 50) / 4, box.center.dy));
    await tester.pump();
    expect(find.text('روز ۱'), findsOneWidget);
    expect(find.text('درآمد: ${formatMoney(100)}'), findsOneWidget);
    expect(find.text('هزینه: ${formatMoney(0)}'), findsOneWidget);
    expect(find.text('دریافتی نقدی: —'), findsOneWidget);

    await tester.tapAt(Offset(box.left + 50 + 3 * (box.width - 50) / 4, box.center.dy));
    await tester.pump();
    expect(find.text('روز ۲'), findsOneWidget);
    expect(find.text('درآمد: —'), findsOneWidget);
    expect(find.text('هزینه: ${formatMoney(-20)}'), findsOneWidget);
    expect(find.text('دریافتی نقدی: ${formatMoney(50)}'), findsOneWidget);
  });

  testWidgets('فهرست اعداد نمودار بدون لمس نقطه در دسترس است', (tester) async {
    await tester.pumpWidget(host(ComboTrendChartWidget(
      title: 'درآمد و هزینه',
      income: series([100, null]),
      expense: series([0, -20]),
      receipts: series([null, 50]),
    )));
    await tester.tap(find.text('فهرست اعداد نمودار'));
    await tester.pumpAndSettle();
    expect(find.text('اعداد نمودار'), findsOneWidget);
    expect(find.text('روز ۱'), findsOneWidget);
    expect(find.text('روز ۲'), findsOneWidget);
    expect(find.text('هزینه: ${formatMoney(-20)}'), findsOneWidget);
    expect(find.text('دریافتی نقدی: —'), findsOneWidget);
  });

  testWidgets('تغییر بازه انتخاب قبلی را پاک می‌کند', (tester) async {
    Widget chart(List<double?> values) => host(ComboTrendChartWidget(
      title: 'درآمد و هزینه', income: series(values), expense: const [], receipts: const [],
    ));
    await tester.pumpWidget(chart([100]));
    final box = tester.getRect(find.byKey(const ValueKey('dashboard-trend-chart')));
    await tester.tapAt(Offset(box.left + 60, box.center.dy));
    await tester.pump();
    expect(find.text('درآمد: ${formatMoney(100)}'), findsOneWidget);
    await tester.pumpWidget(chart([200]));
    expect(find.text('درآمد: ${formatMoney(100)}'), findsNothing);
    expect(find.textContaining('برای دیدن اعداد دقیق'), findsOneWidget);
  });

  testWidgets('نمودار متراکم و مقادیر منفی روی نمایشگر باریک رسم می‌شود', (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(host(ComboTrendChartWidget(
      title: 'درآمد و هزینه',
      income: series(List.generate(31, (i) => i.isEven ? i * 100.0 : 0)),
      expense: series(List.generate(31, (i) => i == 4 ? -250.0 : 0)),
      receipts: series(List.generate(31, (i) => i == 6 ? null : i * 30.0)),
    )));
    expect(tester.takeException(), isNull);
  });

  testWidgets('داده کاملاً ناموجود، نمودار و فهرست گمراه‌کننده نمی‌سازد', (tester) async {
    await tester.pumpWidget(host(ComboTrendChartWidget(
      title: 'درآمد و هزینه', income: series([null]), expense: const [], receipts: const [],
    )));
    expect(find.text('داده کافی برای رسم نمودار در این بازه وجود ندارد.'), findsOneWidget);
    expect(find.text('فهرست اعداد نمودار'), findsNothing);
  });
}
