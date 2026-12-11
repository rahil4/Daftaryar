import 'package:flutter/material.dart';

import '../screens/counterparties/counterparty_form_screen.dart';
import '../screens/journal/journal_form_screen.dart';
import '../screens/journal/owner_withdrawal_screen.dart';
import '../screens/journal/quick_expense_screen.dart';
import '../screens/journal/quick_receipt_screen.dart';
import '../screens/projects/project_form_screen.dart';
import '../theme/app_theme.dart';

/// عملیات این برگه؛ برداشت شخصی عمداً از پرداخت هزینه/بدهی جداست.
enum QuickAddAction { receipt, expense, withdrawal, project, counterparty, journal }

/// فرم مربوط به هر عملیات. پیش‌فرض پروژه/طرف حساب فقط به فرم‌هایی که
/// قبلاً پشتیبانی می‌کردند داده می‌شود؛ برداشت هیچ وابستگی به پروژه ندارد.
Widget quickAddScreenFor(
  QuickAddAction action, {
  int? presetProjectId,
  int? presetCounterpartyId,
}) {
  switch (action) {
    case QuickAddAction.receipt:
      return QuickReceiptScreen(
        presetProjectId: presetProjectId,
        presetCounterpartyId: presetCounterpartyId,
      );
    case QuickAddAction.expense:
      return QuickExpenseScreen(
        presetProjectId: presetProjectId,
        presetCounterpartyId: presetCounterpartyId,
      );
    case QuickAddAction.withdrawal:
      return const OwnerWithdrawalScreen();
    case QuickAddAction.project:
      return const ProjectFormScreen();
    case QuickAddAction.counterparty:
      return const CounterpartyFormScreen();
    case QuickAddAction.journal:
      return JournalFormScreen(
        presetProjectId: presetProjectId,
        presetCounterpartyId: presetCounterpartyId,
      );
  }
}

/// برگه ثبت جدید: بازگشت موفق هر فرم، صفحه درخواست‌کننده را تازه می‌کند.
/// در زمینه پروژه/طرف حساب، مانند قبل برداشت شخصی و ثبت پروژه/طرف حساب
/// جدید نمایش داده نمی‌شوند و پیش‌فرض به فرم‌های مربوط منتقل می‌شود.
Future<void> showQuickAddSheet(
  BuildContext context, {
  int? presetProjectId,
  int? presetCounterpartyId,
  VoidCallback? onDone,
}) {
  final hasPreset = presetProjectId != null || presetCounterpartyId != null;

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (sheetContext) => QuickAddSheetContent(
      hasPreset: hasPreset,
      onClose: () => Navigator.pop(sheetContext),
      onAction: (action) async {
        Navigator.pop(sheetContext);
        final screen = quickAddScreenFor(
          action,
          presetProjectId: presetProjectId,
          presetCounterpartyId: presetCounterpartyId,
        );
        final result = await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
        if (context.mounted && result != null && result != false) onDone?.call();
      },
    ),
  );
}

/// محتوای نمایشی مستقل از دیتابیس، قابل استفاده روی نمایشگرهای باریک و
/// فونت بزرگ؛ فقط انتخاب عملیات را به مسیر ناوبری بیرونی اعلام می‌کند.
class QuickAddSheetContent extends StatelessWidget {
  final bool hasPreset;
  final VoidCallback onClose;
  final ValueChanged<QuickAddAction> onAction;

  const QuickAddSheetContent({
    super.key,
    required this.hasPreset,
    required this.onClose,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final actions = <_ActionData>[
      _ActionData(
        action: QuickAddAction.receipt,
        title: 'دریافت',
        subtitle: 'پیش‌دریافت، طلب، درآمد',
        icon: Icons.arrow_downward_rounded,
        color: AppColors.positive,
      ),
      _ActionData(
        action: QuickAddAction.expense,
        title: 'پرداخت',
        subtitle: 'هزینه پروژه یا دفتر، پرداخت بدهی',
        icon: Icons.arrow_upward_rounded,
        color: const Color(0xFFF28B39),
      ),
      if (!hasPreset)
        _ActionData(
          action: QuickAddAction.withdrawal,
          title: 'برداشت',
          subtitle: 'برداشت مالک / شریک از صندوق یا بانک',
          icon: Icons.account_balance_wallet_outlined,
          color: AppColors.brassLight,
        ),
    ];

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: AppColors.lineStrong, borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 10),
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.lineStrong),
                borderRadius: BorderRadius.circular(18),
              ),
              child: BlueprintGridBackground(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Expanded(child: Text('ثبت جدید',
                              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800))),
                          IconButton(
                            tooltip: 'بستن',
                            icon: const Icon(Icons.close, color: AppColors.textSecondary),
                            onPressed: onClose,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      const _SectionLabel('عملیات مالی'),
                      const SizedBox(height: 10),
                      LayoutBuilder(builder: (context, constraints) {
                        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
                        final columns = actions.length == 3 && constraints.maxWidth >= 300 && scale <= 1.25 ? 3 : 2;
                        return Column(children: [
                          for (var start = 0; start < actions.length; start += columns) ...[
                            if (start > 0) const SizedBox(height: 10),
                            IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  for (var i = start; i < start + columns; i++) ...[
                                    if (i > start) const SizedBox(width: 10),
                                    Expanded(
                                      child: i < actions.length
                                          ? _FinancialTile(data: actions[i], onTap: () => onAction(actions[i].action))
                                          : const SizedBox.shrink(),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ]);
                      }),
                      if (!hasPreset) ...[
                        const SizedBox(height: 18),
                        const Divider(height: 1, color: AppColors.gridLine),
                        const SizedBox(height: 16),
                        const _SectionLabel('ایجاد مورد جدید'),
                        const SizedBox(height: 10),
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: _CreateButton(
                                icon: Icons.work_outline,
                                label: 'پروژه',
                                onTap: () => onAction(QuickAddAction.project),
                              )),
                              const SizedBox(width: 10),
                              Expanded(child: _CreateButton(
                                icon: Icons.person_outline,
                                label: 'طرف حساب',
                                onTap: () => onAction(QuickAddAction.counterparty),
                              )),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      _JournalButton(onTap: () => onAction(QuickAddAction.journal)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionData {
  final QuickAddAction action;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  const _ActionData({required this.action, required this.title, required this.subtitle,
      required this.icon, required this.color});
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textSecondary));
}

class _FinancialTile extends StatelessWidget {
  final _ActionData data;
  final VoidCallback onTap;
  const _FinancialTile({required this.data, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(16);
    return Material(
      color: data.color.withValues(alpha: 0.16),
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: data.color.withValues(alpha: 0.75)),
      ),
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 144),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: data.color.withValues(alpha: 0.22),
                    shape: BoxShape.circle,
                    border: Border.all(color: data.color.withValues(alpha: 0.45), width: 3),
                  ),
                  child: Icon(data.icon, color: data.color, size: 25),
                ),
                const SizedBox(height: 9),
                Text(data.title, textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(data.subtitle, textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 10.5, height: 1.4, color: AppColors.textSecondary)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CreateButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _CreateButton({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(28);
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: radius, side: const BorderSide(color: AppColors.lineStrong)),
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, color: AppColors.brassLight, size: 21),
              const SizedBox(width: 7),
              Flexible(child: Text(label, textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700))),
            ]),
          ),
        ),
      ),
    );
  }
}

class _JournalButton extends StatelessWidget {
  final VoidCallback onTap;
  const _JournalButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(12);
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: radius, side: const BorderSide(color: AppColors.lineStrong)),
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(children: [
              const Icon(Icons.menu_book_outlined, color: AppColors.brassLight, size: 22),
              const SizedBox(width: 10),
              const Expanded(child: Text('سند حسابداری دستی',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700))),
              const Icon(Icons.chevron_left, size: 20, color: AppColors.textSecondary),
            ]),
          ),
        ),
      ),
    );
  }
}
