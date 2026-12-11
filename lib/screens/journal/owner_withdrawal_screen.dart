import 'package:flutter/material.dart';

import '../../db/database_helper.dart';
import '../../models/account.dart';
import '../../services/owner_withdrawal_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/jalali_date_field.dart';
import '../../widgets/persian_amount_field.dart';

/// برداشت از صندوق/بانک به حساب سرمایه یا حساب برداشت مالک/شریک.
class OwnerWithdrawalScreen extends StatefulWidget {
  const OwnerWithdrawalScreen({super.key});

  @override
  State<OwnerWithdrawalScreen> createState() => _OwnerWithdrawalScreenState();
}

class _OwnerWithdrawalScreenState extends State<OwnerWithdrawalScreen> {
  final _formKey = GlobalKey<FormState>();
  final _db = DatabaseHelper.instance;
  final _service = OwnerWithdrawalService();
  final _amount = TextEditingController();
  final _description = TextEditingController();
  String _date = todayJalaliString();
  List<AccountModel> _cashAccounts = [];
  List<AccountModel> _equityAccounts = [];
  int? _cashAccountId;
  int? _equityAccountId;
  bool _loading = true;
  bool _saving = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _amount.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _loadError = null; });
    try {
      final cash = await _db.getCashAccounts();
      final equity = await _db.getPostableAccounts(type: kAccountEquity);
      if (!mounted) return;
      setState(() {
        _cashAccounts = cash;
        _equityAccounts = equity;
        _cashAccountId = null;
        _equityAccountId = null;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() { _loading = false; _loadError = 'دریافت فهرست حساب‌ها ناموفق بود.'; });
    }
  }

  String _accountName(AccountModel account) {
    final code = account.code;
    return code == null || code.isEmpty ? account.name : '${account.name} ($code)';
  }

  Future<void> _save() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    final value = parsePersianAmount(_amount.text);
    if (value == null || !value.isFinite || value <= 0 || value > OwnerWithdrawalService.maxAmount) return;
    setState(() => _saving = true);
    try {
      await _service.record(
        equityAccountId: _equityAccountId!,
        cashAccountId: _cashAccountId!,
        amount: value.round(),
        date: _date,
        description: _description.text,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('برداشت مالک / شریک')),
      body: BlueprintGridBackground(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _loadError != null
                ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(_loadError!),
                    TextButton(onPressed: _load, child: const Text('تلاش دوباره')),
                  ]))
                : Form(
                    key: _formKey,
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        const Text(
                          'برداشت، حقوق صاحبان سرمایه را کاهش می‌دهد و هزینه دفتر یا پروژه نیست.',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 16),
                        PersianAmountField(
                          controller: _amount,
                          label: 'مبلغ برداشت (تومان) *',
                          validator: (value) {
                            final amount = parsePersianAmount(value ?? '');
                            if (amount == null || !amount.isFinite || amount <= 0 ||
                                amount > OwnerWithdrawalService.maxAmount) {
                              return 'مبلغی معتبر و بزرگ‌تر از صفر وارد کنید';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<int>(
                          initialValue: _equityAccountId,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'حساب برداشت / سرمایه *'),
                          hint: const Text('انتخاب حساب حقوق صاحبان سرمایه'),
                          items: _equityAccounts.map((a) => DropdownMenuItem(
                            value: a.id, child: Text(_accountName(a), overflow: TextOverflow.ellipsis),
                          )).toList(),
                          onChanged: _saving ? null : (value) => setState(() => _equityAccountId = value),
                          validator: (value) => value == null ? 'حساب برداشت / سرمایه را انتخاب کنید' : null,
                        ),
                        if (_equityAccounts.isEmpty)
                          const Padding(
                            padding: EdgeInsets.only(top: 6),
                            child: Text('ابتدا در حسابداری یک حساب قابل ثبت از نوع حقوق صاحبان سرمایه تعریف کنید.',
                                style: TextStyle(color: AppColors.negative, fontSize: 12)),
                          ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<int>(
                          initialValue: _cashAccountId,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'پرداخت از صندوق / بانک *'),
                          hint: const Text('انتخاب صندوق یا بانک'),
                          items: _cashAccounts.map((a) => DropdownMenuItem(
                            value: a.id, child: Text(_accountName(a), overflow: TextOverflow.ellipsis),
                          )).toList(),
                          onChanged: _saving ? null : (value) => setState(() => _cashAccountId = value),
                          validator: (value) => value == null ? 'صندوق یا بانک را انتخاب کنید' : null,
                        ),
                        if (_cashAccounts.isEmpty)
                          const Padding(
                            padding: EdgeInsets.only(top: 6),
                            child: Text('هیچ حساب قابل ثبت صندوق یا بانک وجود ندارد.',
                                style: TextStyle(color: AppColors.negative, fontSize: 12)),
                          ),
                        const SizedBox(height: 12),
                        JalaliDateField(label: 'تاریخ', value: _date,
                            onChanged: (value) => setState(() => _date = value)),
                        const SizedBox(height: 12),
                        TextFormField(controller: _description,
                            decoration: const InputDecoration(labelText: 'شرح (اختیاری)')),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          onPressed: _saving || _cashAccounts.isEmpty || _equityAccounts.isEmpty ? null : _save,
                          child: _saving
                              ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                              : const Text('ثبت برداشت'),
                        ),
                      ],
                    ),
                  ),
      ),
    );
  }
}
