import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:daftaryar/db/database_helper.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('ارتقای واقعی نسخه ۵ به ۶ اسناد و حساب‌های موجود را دست‌نخورده نگه می‌دارد', () async {
    final dir = await Directory.systemTemp.createTemp('daftaryar_migration_');
    final path = '${dir.path}/fixture.db';
    try {
      // ساخت اسکیمای واقعی برنامه و بازگرداندن تنها تفاوت نسخه ۶ به نسخه ۵.
      var db = await DatabaseHelper.instance.openDatabaseAtPathForTesting(path);
      final accounts = await db.query('accounts', orderBy: 'id');
      final cpId = await db.insert('counterparties', {
        'name': 'کارفرمای پیش از ارتقا', 'createdAt': '1404/01/01', 'updatedAt': '1404/01/01',
      });
      final projectId = await db.insert('projects', {
        'title': 'پروژه پیش از ارتقا', 'counterpartyId': cpId, 'projectType': 'نقشه‌برداری',
        'status': 'در حال انجام', 'startDate': '1404/01/01', 'createdAt': '1404/01/01',
        'agreedAmount': 100,
      });
      final beforeProjects = await db.query('projects');
      final beforeCounterparties = await db.query('counterparties');
      final entryId = await db.insert('journal_entries', {
        'date': '1404/01/01', 'description': 'سند پیش از ارتقا',
        'source': 'manual', 'createdAt': '1404/01/01',
      });
      await db.insert('journal_lines', {'entryId': entryId, 'accountId': accounts[0]['id'], 'debit': 100, 'credit': 0, 'projectId': projectId, 'counterpartyId': cpId});
      await db.insert('journal_lines', {'entryId': entryId, 'accountId': accounts[1]['id'], 'debit': 0, 'credit': 100, 'projectId': projectId, 'counterpartyId': cpId});
      final beforeEntries = await db.query('journal_entries', orderBy: 'id');
      final beforeLines = await db.query('journal_lines', orderBy: 'id');
      await db.execute('DROP TABLE attachments');
      await db.execute('PRAGMA user_version = 5');
      await db.close();

      // بازگشایی از همان مسیر production، onUpgrade واقعی را اجرا می‌کند.
      db = await DatabaseHelper.instance.openDatabaseAtPathForTesting(path);
      expect(await db.getVersion(), 6);
      expect(await db.query('accounts', orderBy: 'id'), accounts);
      expect(await db.query('projects'), beforeProjects);
      expect(await db.query('counterparties'), beforeCounterparties);
      expect(await db.query('journal_entries', orderBy: 'id'), beforeEntries);
      expect(await db.query('journal_lines', orderBy: 'id'), beforeLines);
      expect(await db.query('attachments'), isEmpty);
      expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
      final integrity = await db.rawQuery('PRAGMA integrity_check');
      expect(integrity.single.values.single, 'ok');
      await db.close();
    } finally {
      await dir.delete(recursive: true);
    }
  });
}
