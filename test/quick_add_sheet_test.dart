import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daftaryar/screens/counterparties/counterparty_form_screen.dart';
import 'package:daftaryar/screens/journal/journal_form_screen.dart';
import 'package:daftaryar/screens/journal/owner_withdrawal_screen.dart';
import 'package:daftaryar/screens/journal/quick_expense_screen.dart';
import 'package:daftaryar/screens/journal/quick_receipt_screen.dart';
import 'package:daftaryar/screens/projects/project_form_screen.dart';
import 'package:daftaryar/widgets/quick_add_sheet.dart';

void main() {
  Widget host({
    required bool hasPreset,
    required ValueChanged<QuickAddAction> onAction,
    required VoidCallback onClose,
    double textScale = 1,
  }) => MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
            child: Scaffold(body: QuickAddSheetContent(
              hasPreset: hasPreset, onAction: onAction, onClose: onClose,
            )),
          ),
        ),
      );

  testWidgets('همه عملیات عمومی به انتخاب درست متصل‌اند', (tester) async {
    final selected = <QuickAddAction>[];
    var closed = false;
    await tester.pumpWidget(host(
      hasPreset: false, onAction: selected.add, onClose: () => closed = true,
    ));
    for (final item in <(String, QuickAddAction)>[
      ('دریافت', QuickAddAction.receipt),
      ('پرداخت', QuickAddAction.expense),
      ('برداشت', QuickAddAction.withdrawal),
      ('پروژه', QuickAddAction.project),
      ('طرف حساب', QuickAddAction.counterparty),
      ('سند حسابداری دستی', QuickAddAction.journal),
    ]) {
      final target = find.text(item.$1);
      expect(target, findsOneWidget);
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pump();
      expect(selected.last, item.$2);
    }
    await tester.ensureVisible(find.byTooltip('بستن'));
    await tester.tap(find.byTooltip('بستن'));
    expect(closed, isTrue);
  });

  testWidgets('در زمینه پروژه یا طرف حساب گزینه‌های نامرتبط مخفی می‌مانند', (tester) async {
    final selected = <QuickAddAction>[];
    await tester.pumpWidget(host(hasPreset: true, onAction: selected.add, onClose: () {}));
    expect(find.text('دریافت'), findsOneWidget);
    expect(find.text('پرداخت'), findsOneWidget);
    expect(find.text('سند حسابداری دستی'), findsOneWidget);
    expect(find.text('برداشت'), findsNothing);
    expect(find.text('پروژه'), findsNothing);
    expect(find.text('طرف حساب'), findsNothing);
    await tester.tap(find.text('سند حسابداری دستی'));
    expect(selected, [QuickAddAction.journal]);
  });

  testWidgets('در نمایشگر باریک و فونت بزرگ، محتوا پیمایش‌پذیر و بدون سرریز است', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final selected = <QuickAddAction>[];
    await tester.pumpWidget(host(
      hasPreset: false, onAction: selected.add, onClose: () {}, textScale: 1.5,
    ));
    await tester.ensureVisible(find.text('سند حسابداری دستی'));
    await tester.tap(find.text('سند حسابداری دستی'));
    expect(selected, [QuickAddAction.journal]);
    expect(tester.takeException(), isNull);
  });

  test('هر عملیات فرم صحیح و پیش‌فرض‌های پروژه و طرف حساب را حفظ می‌کند', () {
    final receipt = quickAddScreenFor(QuickAddAction.receipt, presetProjectId: 12, presetCounterpartyId: 34)
        as QuickReceiptScreen;
    expect(receipt.presetProjectId, 12);
    expect(receipt.presetCounterpartyId, 34);
    final expense = quickAddScreenFor(QuickAddAction.expense, presetProjectId: 12, presetCounterpartyId: 34)
        as QuickExpenseScreen;
    expect(expense.presetProjectId, 12);
    expect(expense.presetCounterpartyId, 34);
    final journal = quickAddScreenFor(QuickAddAction.journal, presetProjectId: 12, presetCounterpartyId: 34)
        as JournalFormScreen;
    expect(journal.presetProjectId, 12);
    expect(journal.presetCounterpartyId, 34);
    expect(quickAddScreenFor(QuickAddAction.withdrawal), isA<OwnerWithdrawalScreen>());
    expect(quickAddScreenFor(QuickAddAction.project), isA<ProjectFormScreen>());
    expect(quickAddScreenFor(QuickAddAction.counterparty), isA<CounterpartyFormScreen>());
  });
}
