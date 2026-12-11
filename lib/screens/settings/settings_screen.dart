import 'package:flutter/material.dart';

import '../../db/database_helper.dart';
import '../../services/backup_crypto.dart';
import '../../services/backup_service.dart';
import '../../services/security_service.dart';
import '../../services/sms_listener_service.dart';
import '../../services/notification_service.dart';
import '../sms_drafts/sms_drafts_screen.dart';
import '../sms_drafts/manual_sms_entry_screen.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../counterparties/counterparties_screen.dart';
import '../onboarding/fiscal_year_setup_screen.dart';
import '../lock/pin_setup_screen.dart';
import 'backup_verify_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _backup = BackupService();
  final _security = SecurityService();
  bool _busy = false;
  int _fyMonth = 1;
  int _fyDay = 1;
  bool _lockEnabled = false;
  bool _biometricEnabled = false;
  bool _biometricAvailable = false;
  bool _smsReadingEnabled = false;
  List<String> _allowedSenders = [];
  final _newSenderController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadFiscalYear();
    _loadSecurity();
    _loadSmsSetting();
  }

  Future<void> _loadSmsSetting() async {
    final value = await DatabaseHelper.instance.getSetting('sms_reading_enabled');
    final senders = await DatabaseHelper.instance.getAllowedSmsSenders();
    if (mounted) {
      setState(() {
        _smsReadingEnabled = value == '1';
        _allowedSenders = senders;
      });
    }
  }

  Future<void> _addSender() async {
    final value = _newSenderController.text.trim();
    if (value.isEmpty) return;
    if (_allowedSenders.any((s) => s.toLowerCase() == value.toLowerCase())) {
      _newSenderController.clear();
      return;
    }
    final updated = [..._allowedSenders, value];
    await DatabaseHelper.instance.setAllowedSmsSenders(updated);
    _newSenderController.clear();
    _loadSmsSetting();
  }

  Future<void> _removeSender(String sender) async {
    final updated = _allowedSenders.where((s) => s != sender).toList();
    await DatabaseHelper.instance.setAllowedSmsSenders(updated);
    _loadSmsSetting();
  }

  Future<void> _toggleSmsReading(bool value) async {
    if (value) {
      final granted = await SmsListenerService.hasPermission();
      if (!granted) {
        _snack('برای این قابلیت باید دسترسی پیامک را تأیید کنید.');
        return;
      }
      await DatabaseHelper.instance.setSetting('sms_reading_enabled', '1');
      await NotificationService.requestPermission();
      SmsListenerService.startListening();
      _snack('خواندن خودکار پیامک بانکی فعال شد.');
    } else {
      await DatabaseHelper.instance.setSetting('sms_reading_enabled', '0');
      _snack('خواندن خودکار پیامک بانکی غیرفعال شد.');
    }
    _loadSmsSetting();
  }

  Future<void> _loadSecurity() async {
    final lockEnabled = await _security.isLockEnabled();
    final bioEnabled = await _security.isBiometricEnabled();
    final bioAvailable = await _security.deviceSupportsBiometrics();
    if (mounted) {
      setState(() {
        _lockEnabled = lockEnabled;
        _biometricEnabled = bioEnabled;
        _biometricAvailable = bioAvailable;
      });
    }
  }

  Future<void> _toggleLock(bool value) async {
    if (value) {
      final result = await Navigator.push(
          context, MaterialPageRoute(builder: (_) => const PinSetupScreen()));
      if (result == true) {
        _snack('قفل پین فعال شد.');
      }
    } else {
      await _security.disableLock();
      _snack('قفل امنیتی غیرفعال شد.');
    }
    _loadSecurity();
  }

  Future<void> _toggleBiometric(bool value) async {
    await _security.setBiometricEnabled(value);
    _loadSecurity();
  }

  Future<void> _loadFiscalYear() async {
    final fy = await DatabaseHelper.instance.getFiscalYearStart();
    if (mounted) {
      setState(() {
        _fyMonth = fy['month']!;
        _fyDay = fy['day']!;
      });
    }
  }

  Future<void> _editFiscalYear() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FiscalYearSetupScreen(initialMonth: _fyMonth, initialDay: _fyDay),
      ),
    );
    if (result == true) _loadFiscalYear();
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  /// دیالوگ اختیاری رمز عبور پیش از تهیه پشتیبان - چون این فایل معمولاً از
  /// طریق کانال‌های عمومی (پیامک/ایمیل) به اشتراک گذاشته می‌شود. کاربر
  /// می‌تواند «بدون رمز» را بزند و رد شود (رفتار پیش‌فرض قبلی، بدون تغییر).
  /// برمی‌گرداند: null یعنی انصراف کامل، رشته خالی یعنی «بدون رمز».
  Future<String?> _askExportPassword() async {
    final controller = TextEditingController();
    final confirmController = TextEditingController();
    String? error;
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('رمزگذاری فایل پشتیبان'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'پیوست‌های عکس و رسید در فایل پشتیبان ذخیره نمی‌شوند. '
                'اختیاری: با تعیین رمز عبور، فایل پشتیبان رمزنگاری می‌شود. '
                'توجه: اگر این رمز را فراموش کنید، هیچ راهی برای بازیابی آن فایل خاص وجود نخواهد داشت.',
                style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'رمز عبور (اختیاری)'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: confirmController,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'تکرار رمز عبور'),
              ),
              if (error != null) ...[
                const SizedBox(height: 8),
                Text(error!, style: const TextStyle(color: AppColors.negative, fontSize: 12)),
              ],
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
            TextButton(
              onPressed: () => Navigator.pop(ctx, ''),
              child: const Text('بدون رمز'),
            ),
            TextButton(
              onPressed: () {
                if (controller.text.isEmpty) {
                  setDialogState(() => error = 'رمز عبور را وارد کنید یا «بدون رمز» را بزنید.');
                  return;
                }
                if (controller.text != confirmController.text) {
                  setDialogState(() => error = 'تکرار رمز عبور با رمز عبور یکسان نیست.');
                  return;
                }
                Navigator.pop(ctx, controller.text);
              },
              child: const Text('رمزگذاری و ادامه'),
            ),
          ],
        ),
      ),
    );
    return result;
  }

  Future<void> _export() async {
    final password = await _askExportPassword();
    if (password == null) return; // انصراف کامل

    setState(() => _busy = true);
    try {
      await _backup.exportToFile(password: password.isEmpty ? null : password);
      _snack(password.isEmpty
          ? 'فایل پشتیبان ساخته و برای اشتراک‌گذاری آماده شد.'
          : 'فایل پشتیبان رمزنگاری‌شده ساخته و برای اشتراک‌گذاری آماده شد.');
    } catch (e) {
      _snack('خطا در تهیه پشتیبان: $e');
    } finally {
      setState(() => _busy = false);
    }
  }

  /// یک بار از کاربر رمز عبور فایل پشتیبان رمزنگاری‌شده را می‌پرسد.
  /// null یعنی انصراف کامل.
  Future<String?> _askImportPassword({String? error}) async {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('این فایل پشتیبان رمزنگاری‌شده است'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: controller,
              obscureText: true,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'رمز عبور'),
            ),
            if (error != null) ...[
              const SizedBox(height: 8),
              Text(error, style: const TextStyle(color: AppColors.negative, fontSize: 12)),
            ],
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('تأیید'),
          ),
        ],
      ),
    );
  }

  Future<void> _import({required bool replace}) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('بازیابی اطلاعات'),
        content: Text(replace
            ? 'داده‌های فعلی با فایل پشتیبان جایگزین می‌شود. اگر پشتیبان قدیمی بخش پیامک نداشته باشد، پیش‌نویس‌های پیامک فعلی حفظ می‌شوند. ادامه می‌دهید؟'
            : 'اطلاعات فایل پشتیبان به داده‌های فعلی افزوده می‌شود. ادامه می‌دهید؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('تأیید')),
        ],
      ),
    );
    if (confirm != true) return;

    setState(() => _busy = true);
    try {
      final file = await _backup.pickBackupFile();
      if (file == null) return;

      String? password;
      String? passwordError;
      while (true) {
        try {
          await _backup.importBackupFile(file, replaceExisting: replace, password: password);
          _snack('بازیابی با موفقیت انجام شد.');
          break;
        } on BackupPasswordRequiredException {
          password = await _askImportPassword(error: passwordError);
          if (password == null) return; // کاربر انصراف داد
        } on BackupPasswordException catch (e) {
          passwordError = e.message;
          password = await _askImportPassword(error: passwordError);
          if (password == null) return;
        }
      }
    } catch (e) {
      _snack('خطا در بازیابی: $e');
    } finally {
      setState(() => _busy = false);
    }
  }

  Future<void> _wipeAll() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('پاک‌سازی کامل'),
        content: const Text(
            'تمام اشخاص، پروژه‌ها، تراکنش‌ها و هزینه‌ها برای همیشه حذف می‌شود. این عمل غیرقابل بازگشت است. مطمئن هستید؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('حذف همه', style: TextStyle(color: AppColors.negative))),
        ],
      ),
    );
    if (confirm == true) {
      await DatabaseHelper.instance.wipeAll();
      _snack('تمام داده‌ها حذف شد.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تنظیمات و پشتیبان‌گیری')),
      body: BlueprintGridBackground(
        child: AbsorbPointer(
          absorbing: _busy,
          child: Opacity(
            opacity: _busy ? 0.6 : 1,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.people_alt_outlined, color: AppColors.brass),
                    title: const Text('طرف‌های حساب'),
                    subtitle: const Text('مدیریت طرف‌های حساب و نقش‌های آن‌ها'),
                    onTap: () => Navigator.push(
                        context, MaterialPageRoute(builder: (_) => const CounterpartiesScreen())),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.event_repeat_outlined, color: AppColors.brass),
                    title: const Text('سال مالی'),
                    subtitle: Text('شروع از ${pn(_fyDay)} ${jalaliMonthName(_fyMonth)}'),
                    onTap: _editFiscalYear,
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: SwitchListTile(
                    secondary: const Icon(Icons.lock_outline, color: AppColors.brass),
                    title: const Text('قفل امنیتی با پین'),
                    subtitle: Text(_lockEnabled ? 'فعال' : 'غیرفعال'),
                    value: _lockEnabled,
                    onChanged: _toggleLock,
                  ),
                ),
                if (_lockEnabled) ...[
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.password_outlined, color: AppColors.brass),
                      title: const Text('تغییر پین'),
                      onTap: () async {
                        final result = await Navigator.push(context,
                            MaterialPageRoute(builder: (_) => const PinSetupScreen()));
                        if (result == true) _snack('پین به‌روزرسانی شد.');
                      },
                    ),
                  ),
                  if (_biometricAvailable)
                    Card(
                      child: SwitchListTile(
                        secondary: const Icon(Icons.fingerprint, color: AppColors.brass),
                        title: const Text('ورود با اثر انگشت'),
                        subtitle: const Text('علاوه بر پین، امکان ورود سریع با اثر انگشت'),
                        value: _biometricEnabled,
                        onChanged: _toggleBiometric,
                      ),
                    ),
                ],
                const SizedBox(height: 12),
                Card(
                  child: SwitchListTile(
                    secondary: const Icon(Icons.sms_outlined, color: AppColors.brass),
                    title: const Text('خواندن خودکار پیامک بانکی'),
                    subtitle: const Text(
                        'با ورود پیامک واریز/برداشت، پیش‌نویس سند آماده تأیید ساخته می‌شود'),
                    value: _smsReadingEnabled,
                    onChanged: _toggleSmsReading,
                  ),
                ),
                if (_smsReadingEnabled) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('بانک‌های مجاز (فرستنده‌های پیامک)',
                              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                          const SizedBox(height: 4),
                          const Text(
                            'برای هر بانک، نام فرستنده پیامک را جدا اضافه کن (مثلاً KESHAVARZI، '
                            'bki.ir، یا شماره فرستنده). اگر لیست خالی بماند، پیامک از هر '
                            'فرستنده‌ای بررسی می‌شود.',
                            style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary, height: 1.6),
                          ),
                          if (_allowedSenders.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: _allowedSenders
                                  .map((s) => Chip(
                                        label: Text(s),
                                        onDeleted: () => _removeSender(s),
                                        deleteIconColor: AppColors.negative,
                                      ))
                                  .toList(),
                            ),
                          ],
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _newSenderController,
                                  decoration: const InputDecoration(
                                    labelText: 'افزودن فرستنده جدید',
                                    hintText: 'مثلاً KESHAVARZI',
                                    isDense: true,
                                  ),
                                  onFieldSubmitted: (_) => _addSender(),
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton.filled(
                                onPressed: _addSender,
                                icon: const Icon(Icons.add),
                                style: IconButton.styleFrom(backgroundColor: AppColors.brass),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.drafts_outlined, color: AppColors.brass),
                      title: const Text('پیش‌نویس‌های پیامکی'),
                      subtitle: const Text('بررسی، تأیید یا رد پیش‌نویس‌های شناسایی‌شده'),
                      onTap: () => Navigator.push(
                          context, MaterialPageRoute(builder: (_) => const SmsDraftsScreen())),
                    ),
                  ),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.edit_note_outlined, color: AppColors.brass),
                      title: const Text('افزودن دستی پیامک'),
                      subtitle: const Text('اگر شنود خودکار کار نکرد، متن پیامک را اینجا بچسبانید'),
                      onTap: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const ManualSmsEntryScreen())),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.upload_file_outlined, color: AppColors.brass),
                    title: const Text('تهیه فایل پشتیبان'),
                    subtitle: const Text('خروجی JSON از تمام اطلاعات، برای ذخیره یا اشتراک‌گذاری'),
                    onTap: _export,
                  ),
                ),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.verified_outlined, color: AppColors.brass),
                    title: const Text('تأیید سلامت پشتیبان'),
                    subtitle: const Text('اثر انگشت داده‌ها برای مقایسه پیش و پس از بازیابی'),
                    onTap: () => Navigator.push(
                        context, MaterialPageRoute(builder: (_) => const BackupVerifyScreen())),
                  ),
                ),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.download_outlined, color: AppColors.brass),
                    title: const Text('افزودن از فایل پشتیبان'),
                    subtitle: const Text('اطلاعات فایل به داده‌های فعلی اضافه می‌شود'),
                    onTap: () => _import(replace: false),
                  ),
                ),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.restore_page_outlined, color: AppColors.brass),
                    title: const Text('جایگزینی کامل با فایل پشتیبان'),
                    subtitle: const Text('داده‌های فعلی حذف و با فایل پشتیبان جایگزین می‌شود'),
                    onTap: () => _import(replace: true),
                  ),
                ),
                const SizedBox(height: 20),
                Card(
                  color: AppColors.surfaceAlt,
                  child: ListTile(
                    leading: const Icon(Icons.delete_forever_outlined, color: AppColors.negative),
                    title: const Text('پاک‌سازی کامل اطلاعات'),
                    subtitle: const Text('حذف همیشگی همه داده‌ها از روی دستگاه'),
                    onTap: _wipeAll,
                  ),
                ),
                const SizedBox(height: 24),
                const Center(
                  child: Text('دفتریار — نسخه ۱.۰.۰',
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
