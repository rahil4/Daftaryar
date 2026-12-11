import '../models/account.dart';
import '../models/journal_entry.dart';

/// حساب‌های صندوق/بانک را برای نمایش در فهرست اسناد شناسایی می‌کند.
/// حساب‌های والد هم عمداً در نظر گرفته می‌شوند: ممکن است پیش از ایجاد
/// زیرحساب، ثبت‌های قدیمی مستقیماً روی آن‌ها انجام شده باشد.
class ReportCashAccounts {
  final Map<int, AccountModel> _cashAccounts;

  ReportCashAccounts(List<AccountModel> accounts)
      : _cashAccounts = _findCashAccounts(accounts);

  static Map<int, AccountModel> _findCashAccounts(List<AccountModel> accounts) {
    final assets = <int, AccountModel>{
      for (final account in accounts)
        if (account.id != null && account.type == kAccountAsset) account.id!: account,
    };
    final result = <int, AccountModel>{};
    for (final account in assets.values) {
      AccountModel? current = account;
      final visited = <int>{};
      while (current != null && current.id != null && visited.add(current.id!)) {
        if (current.systemKey == kSystemKeyCash || current.systemKey == kSystemKeyBank) {
          result[account.id!] = account;
          break;
        }
        current = assets[current.parentId];
      }
    }
    return result;
  }

  /// اسامی حساب‌های مرتبط در ترتیب سطرهای سند، بدون تکرار شناسه حساب.
  List<String> namesIn(JournalEntryModel entry) {
    final seen = <int>{};
    final names = <String>[];
    for (final line in entry.lines) {
      final account = _cashAccounts[line.accountId];
      if (account != null && seen.add(line.accountId)) {
        names.add(account.name);
      }
    }
    return names;
  }
}
