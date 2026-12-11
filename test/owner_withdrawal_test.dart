import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:daftaryar/db/database_helper.dart';
import 'package:daftaryar/models/account.dart';
import 'package:daftaryar/models/journal_entry.dart';
import 'package:daftaryar/services/backup_service.dart';
import 'package:daftaryar/services/owner_withdrawal_service.dart';

void main() {
  final db = DatabaseHelper.instance;
  final withdrawal = OwnerWithdrawalService(db);
  const date = '1404/01/01';

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });
  setUp(() async => db.wipeAll());

  Future<AccountModel> capital() async =>
      (await db.getAccounts(type: kAccountEquity)).firstWhere((a) => a.name == 'سرمایه');

  test('برداشت سند متوازن دستی و گزارش برداشت می‌سازد، نه هزینه', () async {
    final cash = (await db.getCashAccounts()).first;
    final equity = await capital();
    final incomeBefore = await db.totalAccountTypeBalance(kAccountIncome);
    final expenseBefore = await db.totalAccountTypeBalance(kAccountExpense);

    final id = await withdrawal.record(
      equityAccountId: equity.id!, cashAccountId: cash.id!, amount: 2500000,
      date: date, description: ' برداشت شخصی ',
    );

    final entry = (await db.getJournalEntry(id))!;
    expect(entry.source, kJournalSourceManual);
    expect(entry.description, 'برداشت شخصی');
    expect(entry.date, date);
    expect(entry.isBalanced, isTrue);
    expect(entry.lines, hasLength(2));
    expect(entry.lines[0].accountId, equity.id);
    expect(entry.lines[0].debit, 2500000);
    expect(entry.lines[0].credit, 0);
    expect(entry.lines[1].accountId, cash.id);
    expect(entry.lines[1].debit, 0);
    expect(entry.lines[1].credit, 2500000);
    expect(entry.lines.every((line) => line.projectId == null && line.counterpartyId == null), isTrue);
    expect(await db.totalAccountTypeBalance(kAccountIncome), incomeBefore);
    expect(await db.totalAccountTypeBalance(kAccountExpense), expenseBefore);
    final report = await db.ownerDrawBreakdown(fromDate: date, toDate: date);
    expect(report, hasLength(1));
    expect((report.single['account'] as AccountModel).id, equity.id);
    expect(report.single['total'], 2500000);
  });

  test('انتخاب زیرحساب صندوق و زیرحساب برداشت شریک پشتیبانی می‌شود', () async {
    final rootCash = (await db.getCashAccounts()).first;
    final equity = await capital();
    final cashChild = await db.insertAccount(AccountModel(
      name: 'صندوق نمونه', type: kAccountAsset, parentId: rootCash.id, createdAt: date,
    ));
    final drawChild = await db.insertAccount(AccountModel(
      name: 'برداشت شریک', type: kAccountEquity, parentId: equity.id, createdAt: date,
    ));
    final id = await withdrawal.record(
      equityAccountId: drawChild, cashAccountId: cashChild, amount: 75, date: date,
    );
    final entry = (await db.getJournalEntry(id))!;
    expect(entry.description, 'برداشت مالک / شریک');
    expect(entry.lines.first.accountId, drawChild);
    expect(entry.lines.last.accountId, cashChild);
    final report = await db.ownerDrawBreakdown(fromDate: date, toDate: date);
    expect((report.single['account'] as AccountModel).id, drawChild);
    expect(report.single['total'], 75);
  });

  test('برداشت دو شریک در گزارش به تفکیک حساب ثبت می‌شود', () async {
    final cash = (await db.getCashAccounts()).first;
    final parent = await capital();
    final partner1 = await db.insertAccount(AccountModel(
      name: 'برداشت شریک اول', type: kAccountEquity, parentId: parent.id, createdAt: date,
    ));
    final partner2 = await db.insertAccount(AccountModel(
      name: 'برداشت شریک دوم', type: kAccountEquity, parentId: parent.id, createdAt: date,
    ));
    await withdrawal.record(equityAccountId: partner1, cashAccountId: cash.id!, amount: 100, date: date);
    await withdrawal.record(equityAccountId: partner2, cashAccountId: cash.id!, amount: 200, date: date);
    final report = await db.ownerDrawBreakdown(fromDate: date, toDate: date);
    final totals = {for (final row in report) (row['account'] as AccountModel).id: row['total']};
    expect(totals, {partner1: 100, partner2: 200});
    expect(await db.ownerDrawEntries(accountId: partner1, fromDate: date, toDate: date), hasLength(1));
  });

  test('مقادیر و حساب‌های نامعتبر یا والد، سندی ثبت نمی‌کنند', () async {
    final cash = (await db.getCashAccounts()).first;
    final equity = await capital();
    final nonCash = await db.insertAccount(AccountModel(
      name: 'تجهیزات', type: kAccountAsset, createdAt: date,
    ));
    final expense = (await db.getPostableAccounts(type: kAccountExpense)).first;
    Future<void> check(int equityId, int cashId, int amount, String day) async {
      final before = await db.getJournalEntries();
      await expectLater(
        withdrawal.record(equityAccountId: equityId, cashAccountId: cashId, amount: amount, date: day),
        throwsException,
      );
      expect(await db.getJournalEntries(), hasLength(before.length));
    }
    await check(equity.id!, cash.id!, 0, date);
    await check(equity.id!, cash.id!, -1, date);
    await check(equity.id!, cash.id!, OwnerWithdrawalService.maxAmount + 1, date);
    await check(equity.id!, cash.id!, 1, '1404/13/01');
    await check(expense.id!, cash.id!, 1, date);
    await check(equity.id!, nonCash, 1, date);
    await check(equity.id!, 999999999, 1, date);
    await db.insertAccount(AccountModel(
      name: 'زیرحساب سرمایه', type: kAccountEquity, parentId: equity.id, createdAt: date,
    ));
    await check(equity.id!, cash.id!, 1, date);
    expect(await (await db.database).rawQuery('PRAGMA foreign_key_check'), isEmpty);
  });

  test('برداشت پس از چرخه پشتیبان و بازیابی در گزارش حفظ می‌شود', () async {
    final cash = (await db.getCashAccounts()).first;
    final equity = await capital();
    await withdrawal.record(equityAccountId: equity.id!, cashAccountId: cash.id!, amount: 4200, date: date);
    final backup = BackupService();
    final data = await backup.collectBackupData();
    final dir = await Directory.systemTemp.createTemp('withdrawal_backup_');
    try {
      final file = File('${dir.path}/backup.json');
      await file.writeAsString(jsonEncode(data));
      await backup.importBackupFile(file, replaceExisting: true);
      final report = await db.ownerDrawBreakdown(fromDate: date, toDate: date);
      expect(report, hasLength(1));
      expect((report.single['account'] as AccountModel).name, equity.name);
      expect(report.single['total'], 4200);
      final totals = await db.ledgerTotals();
      expect(totals['debit'], totals['credit']);
    } finally {
      await dir.delete(recursive: true);
    }
  });
}
