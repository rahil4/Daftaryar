import 'package:flutter/material.dart';

import '../../../models/management_dashboard_data.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/formatters.dart';

/// موجودی‌های فعلی صندوق و بانک در یک کادر فشرده؛ بدون وابستگی به بازه گزارش.
class DashboardAccountBalances extends StatelessWidget {
  final List<BankBalanceEntry> balances;
  const DashboardAccountBalances({super.key, required this.balances});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.gridLine),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Expanded(child: Text('موجودی حساب‌ها',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.brassLight))),
              Text('تومان', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            ],
          ),
          const SizedBox(height: 7),
          LayoutBuilder(builder: (context, constraints) {
            // در عرض خیلی کم یا فونت بزرگ، یک ستون بهتر از کوچک‌شدن ارقام است.
            final scale = MediaQuery.textScalerOf(context).scale(12) / 12;
            final columns = constraints.maxWidth < 250 || scale > 1.3 ? 1 : 2;
            return Column(
              children: [
                for (var start = 0; start < balances.length; start += columns) ...[
                  if (start > 0) const Divider(height: 1, thickness: 1, color: AppColors.gridLine),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = start; i < start + columns; i++) ...[
                          if (i > start) const VerticalDivider(width: 1, thickness: 1, color: AppColors.gridLine),
                          Expanded(
                            child: i < balances.length
                                ? _BalanceCell(balance: balances[i])
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            );
          }),
        ],
      ),
    );
  }
}

class _BalanceCell extends StatelessWidget {
  final BankBalanceEntry balance;
  const _BalanceCell({required this.balance});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Tooltip(
            message: balance.name,
            child: Text(balance.name, maxLines: 2, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(formatMoney(balance.balance, withSuffix: false),
                textDirection: TextDirection.ltr,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
