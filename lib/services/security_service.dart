import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:local_auth/local_auth.dart';

import '../db/database_helper.dart';

class PinLockedException implements Exception {
  final DateTime until;
  const PinLockedException(this.until);
}

/// مدیریت قفل امنیتی برنامه: پین (هش‌شده ذخیره می‌شود) و ورود با اثر انگشت/بیومتریک
class SecurityService {
  final _db = DatabaseHelper.instance;
  final _localAuth = LocalAuthentication();

  String _hash(String pin) => sha256.convert(utf8.encode(pin)).toString();

  Future<bool> isLockEnabled() async {
    return (await _db.getSetting('lock_enabled')) == '1';
  }

  Future<bool> isPinSet() async {
    return (await _db.getSetting('pin_hash')) != null;
  }

  /// پنج تلاش ناموفق، ورود با پین را برای ۳۰ ثانیه متوقف می‌کند.
  /// وضعیت در دیتابیس می‌ماند تا بستن و بازکردن برنامه آن را پاک نکند.
  static const int maxFailedAttempts = 5;
  static const Duration lockDuration = Duration(seconds: 30);

  Future<void> setPin(String pin) async {
    if (!RegExp(r'^\d{4}$').hasMatch(pin)) {
      throw ArgumentError('پین باید چهار رقم باشد');
    }
    final db = await _db.database;
    await db.transaction((txn) async {
      await _db.setSetting('pin_hash', _hash(pin), txn);
      await _db.setSetting('lock_enabled', '1', txn);
      await _db.setSetting('pin_failed_attempts', '0', txn);
      await _db.setSetting('pin_locked_until', '0', txn);
    });
  }

  Future<bool> verifyPin(String pin) async {
    final db = await _db.database;
    DateTime? lockedUntil;
    final valid = await db.transaction((txn) async {
      Future<String?> read(String key) async {
        final rows = await txn.query('app_settings', where: 'key = ?', whereArgs: [key]);
        return rows.isEmpty ? null : rows.first['value'] as String?;
      }

      final now = DateTime.now().toUtc();
      final untilMillis = int.tryParse(await read('pin_locked_until') ?? '') ?? 0;
      if (untilMillis > now.millisecondsSinceEpoch) {
        lockedUntil = DateTime.fromMillisecondsSinceEpoch(untilMillis, isUtc: true);
        return false;
      }
      final stored = await read('pin_hash');
      if (stored != null && stored == _hash(pin)) {
        await _db.setSetting('pin_failed_attempts', '0', txn);
        await _db.setSetting('pin_locked_until', '0', txn);
        return true;
      }
      // پس از پایان دوره انتظار، شمارش از ابتدا شروع می‌شود.
      final previous = untilMillis > 0 ? 0 : int.tryParse(await read('pin_failed_attempts') ?? '') ?? 0;
      final attempts = previous + 1;
      if (attempts >= maxFailedAttempts) {
        lockedUntil = now.add(lockDuration);
        await _db.setSetting('pin_failed_attempts', '0', txn);
        await _db.setSetting('pin_locked_until', lockedUntil!.millisecondsSinceEpoch.toString(), txn);
      } else {
        await _db.setSetting('pin_failed_attempts', attempts.toString(), txn);
        await _db.setSetting('pin_locked_until', '0', txn);
      }
      return false;
    });
    // پس از commit پرتاب می‌شود تا ثبت قفل rollback نشود.
    if (lockedUntil != null) throw PinLockedException(lockedUntil!);
    return valid;
  }

  Future<void> disableLock() async {
    final db = await _db.database;
    await db.transaction((txn) async {
      await _db.setSetting('lock_enabled', '0', txn);
      await _db.setSetting('biometric_enabled', '0', txn);
      await _db.setSetting('pin_failed_attempts', '0', txn);
      await _db.setSetting('pin_locked_until', '0', txn);
    });
  }

  Future<bool> isBiometricEnabled() async {
    return (await _db.getSetting('biometric_enabled')) == '1';
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    await _db.setSetting('biometric_enabled', enabled ? '1' : '0');
  }

  /// آیا دستگاه سخت‌افزار بیومتریک (اثر انگشت/چهره) دارد و پشتیبانی می‌شود
  Future<bool> deviceSupportsBiometrics() async {
    try {
      final canCheck = await _localAuth.canCheckBiometrics;
      final isSupported = await _localAuth.isDeviceSupported();
      return canCheck && isSupported;
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticateWithBiometrics() async {
    // این کنترل در خود سرویس نیز انجام می‌شود، نه فقط در رابط کاربری.
    if (!await isBiometricEnabled() || !await isLockEnabled()) return false;
    try {
      return await _localAuth.authenticate(
        localizedReason: 'برای ورود به دفتریار هویت خود را تأیید کنید',
        options: const AuthenticationOptions(biometricOnly: true, stickyAuth: true),
      );
    } catch (_) {
      return false;
    }
  }
}
