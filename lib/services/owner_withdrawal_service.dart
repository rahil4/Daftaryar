import '../db/database_helper.dart';
import '../models/account.dart';
import '../models/journal_entry.dart';
import '../utils/formatters.dart';

/// ثبت برداشت مالک/شریک بدون طبقه‌بندی آن به‌عنوان هزینه یا تراکنش پروژه.
class OwnerWithdrawalService {
  final DatabaseHelper _db;
  OwnerWithdrawalService([DatabaseHelper? db]) : _db = db ?? DatabaseHelper.instance;

  // ورودی مبلغ سایر فرم‌ها از double عبور می‌کند؛ بیش از این مقدار دقت
  // صحیح آن تضمین نمی‌شود. مبالغ نهایی همچنان به تومان صحیح ثبت می‌شوند.
  static const int maxAmount = 9007199254740991;

  Future<int> record({
    required int equityAccountId,
    required int cashAccountId,
    required int amount,
    required String date,
    String? description,
  }) async {
    if (amount <= 0 || amount > maxAmount) {
      throw Exception('مبلغ برداشت باید عددی بزرگ‌تر از صفر و معتبر باشد.');
    }
    final parsedDate = parseJalaliString(date);
    if (parsedDate == null || jalaliToString(parsedDate) != date) {
      throw Exception('تاریخ برداشت معتبر نیست.');
    }

    final db = await _db.database;
    return db.transaction((txn) async {
      // بررسی و نوشتن در یک تراکنش: حساب انتخابی نمی‌تواند در فاصله
      // اعتبارسنجی و ثبت سند حذف یا به یک نوع حساب دیگر تبدیل شود.
      final equity = await _db.getAccount(equityAccountId, txn);
      if (equity == null || equity.type != kAccountEquity) {
        throw Exception('یک حساب معتبر از حقوق صاحبان سرمایه انتخاب کنید.');
      }
      final cashAccounts = await _db.getCashAccounts(executor: txn);
      if (!cashAccounts.any((account) => account.id == cashAccountId)) {
        throw Exception('یک حساب قابل ثبت از صندوق یا بانک انتخاب کنید.');
      }

      final note = description?.trim() ?? '';
      final entry = JournalEntryModel(
        date: date,
        description: note.isEmpty ? 'برداشت مالک / شریک' : note,
        createdAt: todayJalaliString(),
        source: kJournalSourceManual,
        lines: [
          JournalLineModel(accountId: equityAccountId, debit: amount),
          JournalLineModel(accountId: cashAccountId, credit: amount),
        ],
      );
      // همان قوانین مرکزی اسناد، از جمله ممنوعیت ثبت بر حساب والد.
      await _db.validateJournalEntry(entry, txn);
      return _db.writeJournalEntryRaw(txn, entry);
    });
  }
}
