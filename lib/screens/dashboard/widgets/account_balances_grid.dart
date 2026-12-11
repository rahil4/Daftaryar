import 'package:flutter/material.dart';

import '../../../models/management_dashboard_data.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/formatters.dart';

/// موجودی هر حساب نقدی/بانکی؛ دو ستون برای خوانایی بیشتر روی موبایل.
class DashboardAccountBalances extends StatelessWidget {
  final List<BankBalanceEntry> balances;
  const DashboardAccountBalances({super.key, required this.balances});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('موجودی حساب‌ها · تومان',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        const SizedBox(height: 8),
        for (var start = 0; start < balances.length; start += 2) ...[
          if (start > 0) const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = start; i < start + 2; i++) ...[
                if (i > start) const SizedBox(width: 10),
                Expanded(
                  child: i >= balances.length
                      ? const SizedBox.shrink()
                      : Container(
                          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            border: Border.all(color: AppColors.gridLine),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Tooltip(
                                message: balances[i].name,
                                child: Text(balances[i].name, maxLines: 2, overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                              ),
                              const SizedBox(height: 5),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: AlignmentDirectional.centerStart,
                                child: Text(formatMoney(balances[i].balance, withSuffix: false),
                                    textDirection: TextDirection.ltr,
                                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                              ),
                            ],
                          ),
                        ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}
