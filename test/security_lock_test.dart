import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:daftaryar/db/database_helper.dart';
import 'package:daftaryar/services/backup_service.dart';
import 'package:daftaryar/services/security_service.dart';

void main() {
  final db = DatabaseHelper.instance;
  final security = SecurityService();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    await security.setPin('1234');
    await security.setBiometricEnabled(false);
  });

  test('بیومتریک خاموش بدون فراخوانی سیستم‌عامل ورود نمی‌دهد', () async {
    expect(await security.authenticateWithBiometrics(), isFalse);
  });

  test('پنج تلاش اشتباه، حتی پس از ساخت سرویس جدید، ورود با پین را موقتاً قفل می‌کند', () async {
    for (var i = 0; i < SecurityService.kPinAttemptsPerRound - 1; i++) {
      expect((await security.attemptUnlock('9999')).success, isFalse);
    }
    expect((await security.attemptUnlock('9999')).isLockedOut, isTrue);
    expect((await SecurityService().attemptUnlock('1234')).isLockedOut, isTrue);
    await db.setSetting('pin_lockout_until', '1'); // شبیه‌سازی پایان دوره انتظار
    expect((await security.attemptUnlock('1234')).success, isTrue);
  });

  test('پین ثبت‌شده با قالب فعلی همچنان قابل استفاده است', () async {
    await (await db.database).delete('app_settings', where: 'key = ?', whereArgs: ['pin_salt']);
    await db.setSetting('pin_hash', sha256.convert(utf8.encode('4321')).toString());
    expect(await security.verifyPin('4321'), isTrue);
  });

  test('ورود صحیح شمارش تلاش‌های ناموفق را پاک می‌کند', () async {
    expect((await security.attemptUnlock('9999')).success, isFalse);
    expect((await security.attemptUnlock('1234')).success, isTrue);
    expect(await db.getSetting('pin_failed_attempts'), '0');
  });

  test('کلیدهای محدودیت تلاش در پشتیبان صادر یا از آن بازنویسی نمی‌شوند', () async {
    await db.setSetting('pin_failed_attempts', '3');
    await db.setSetting('pin_locked_until', '42');
    final settings = (await BackupService().collectBackupData())['settings'] as Map;
    expect(settings.containsKey('pin_failed_attempts'), isFalse);
    expect(settings.containsKey('pin_locked_until'), isFalse);
    await db.setAllSettings({'pin_failed_attempts': '0', 'pin_locked_until': '0'});
    expect(await db.getSetting('pin_failed_attempts'), '3');
    expect(await db.getSetting('pin_locked_until'), '42');
  });
}
