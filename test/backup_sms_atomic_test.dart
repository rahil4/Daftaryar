import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:daftaryar/db/database_helper.dart';
import 'package:daftaryar/models/counterparty.dart';
import 'package:daftaryar/models/sms_draft.dart';
import 'package:daftaryar/services/backup_service.dart';

void main() {
  final db = DatabaseHelper.instance;
  final backup = BackupService();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });
  setUp(() async => db.wipeAll());

  Future<void> restore(Map<String, dynamic> data, {bool replace = true}) async {
    final dir = await Directory.systemTemp.createTemp('daftaryar_test_');
    try {
      final file = File('${dir.path}/backup.json');
      await file.writeAsString(jsonEncode(data));
      await backup.importBackupFile(file, replaceExisting: replace);
    } finally {
      await dir.delete(recursive: true);
    }
  }

  Future<void> addDraft(String body, String status) async {
    await db.insertSmsDraft(SmsDraftModel(
      rawBody: body, amount: 100, type: 'دریافت', date: '1404/01/01',
      status: status, createdAt: '1404/01/01',
    ));
  }

  test('پشتیبان جدید تمام وضعیت‌های پیش‌نویس را بازیابی می‌کند', () async {
    await addDraft('اول', kSmsDraftPending);
    await addDraft('دوم', kSmsDraftConfirmed);
    final data = await backup.collectBackupData();
    await addDraft('فقط مقصد', kSmsDraftPending);
    await restore(data);
    final pending = await db.getSmsDrafts();
    final confirmed = await db.getSmsDrafts(status: kSmsDraftConfirmed);
    expect(pending.map((e) => e.rawBody).toList(), ['اول']);
    expect(confirmed.map((e) => e.rawBody).toList(), ['دوم']);
  });

  test('بازیابی پشتیبان قدیمی بدون بخش پیامک، پیش‌نویس مقصد را حفظ می‌کند', () async {
    final data = await backup.collectBackupData();
    data.remove('smsDrafts');
    await addDraft('پیش‌نویس مقصد', kSmsDraftPending);
    await restore(data);
    expect((await db.getSmsDrafts()).single.rawBody, 'پیش‌نویس مقصد');
  });

  test('خطا در انتهای افزودن پشتیبان تمام تغییرات قبلی را بازمی‌گرداند', () async {
    await db.insertCounterparty(CounterpartyModel(
      name: 'نمونه', createdAt: '1404/01/01', updatedAt: '1404/01/01',
      roles: const ['مشتری'],
    ));
    final data = await backup.collectBackupData();
    // خطا پس از درج طرف‌حساب‌ها و سایر داده‌ها رخ می‌دهد.
    data['smsDrafts'] = [<String, dynamic>{'rawBody': 'ناقص'}];
    final before = await db.getCounterparties(includeInactive: true);
    await expectLater(restore(data, replace: false), throwsA(anything));
    final after = await db.getCounterparties(includeInactive: true);
    expect(after.map((e) => e.id).toList(), before.map((e) => e.id).toList());
  });
  test('جایگزینی در صورت وجود پیوست اسناد بدون حذف داده متوقف می‌شود', () async {
    final raw = await db.database;
    final backupData = await backup.collectBackupData();
    final entryId = await raw.insert('journal_entries', {
      'date': '1404/01/01', 'createdAt': '1404/01/01', 'source': 'manual',
    });
    await raw.insert('attachments', {
      'entryId': entryId, 'filePath': '/tmp/receipt.jpg', 'createdAt': '1404/01/01',
    });
    await expectLater(restore(backupData), throwsA(isA<BackupValidationException>()));
    expect(await raw.query('attachments'), hasLength(1));
    expect(await raw.query('journal_entries', where: 'id = ?', whereArgs: [entryId]), hasLength(1));
  });

}
