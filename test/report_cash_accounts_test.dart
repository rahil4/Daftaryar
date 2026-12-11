import 'package:flutter_test/flutter_test.dart';

import 'package:daftaryar/models/account.dart';
import 'package:daftaryar/models/journal_entry.dart';
import 'package:daftaryar/utils/report_cash_accounts.dart';

void main() {
  AccountModel account(int id, String name, {int? parent, String? key, String type = kAccountAsset}) =>
      AccountModel(id: id, name: name, type: type, parentId: parent,
          systemKey: key, createdAt: '1404/01/01');
  JournalEntryModel entry(List<int> ids) => JournalEntryModel(
        date: '1404/01/01', createdAt: '1404/01/01',
        lines: [for (final id in ids) JournalLineModel(accountId: id, debit: 1)],
      );

  test('حساب والد قدیمی و زیرحساب‌های صندوق و بانک شناسایی می‌شوند', () {
    final lookup = ReportCashAccounts([
      account(1, 'صندوق', key: kSystemKeyCash),
      account(2, 'بانک', key: kSystemKeyBank),
      account(3, 'بانک ملی', parent: 2),
      account(4, 'حساب جاری', parent: 3),
      account(5, 'تجهیزات'),
    ]);
    expect(lookup.namesIn(entry([1, 4, 5, 2, 4])), ['صندوق', 'حساب جاری', 'بانک']);
  });

  test('حساب غیرنقدی و شناسه ناموجود حساب صندوق فرض نمی‌شوند', () {
    final lookup = ReportCashAccounts([
      account(1, 'تجهیزات'),
      account(2, 'دارایی دیگر', parent: 999),
      account(3, 'هزینه', type: kAccountExpense, key: kSystemKeyCash),
    ]);
    expect(lookup.namesIn(entry([1, 2, 3, 999])), isEmpty);
  });

  test('چرخه والد معیوب باعث حلقه بی‌پایان نمی‌شود', () {
    final lookup = ReportCashAccounts([
      account(1, 'الف', parent: 2),
      account(2, 'ب', parent: 1),
      account(3, 'صندوق', key: kSystemKeyCash),
    ]);
    expect(lookup.namesIn(entry([1, 2, 3])), ['صندوق']);
  });
}
