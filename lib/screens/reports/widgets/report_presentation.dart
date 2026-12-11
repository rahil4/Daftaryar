import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';
import '../../../utils/formatters.dart';

/// کارت قابل لمس یک دسته در خلاصه گزارش.
class CashReportSummaryTile extends StatelessWidget {
  final String label;
  final num amount;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;

  const CashReportSummaryTile({
    super.key,
    required this.label,
    required this.amount,
    required this.color,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: color.withValues(alpha: 0.14),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
                    const SizedBox(height: 3),
                    Text(formatMoney(amount), textDirection: TextDirection.ltr, style: TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w800, color: color)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_left, color: AppColors.textSecondary, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}

/// نمایش جداگانه اختلاف دوره و موجودی صندوق؛ مقدار عیناً و با علامت است.
class ReportBalanceCard extends StatelessWidget {
  final String title;
  final String explanation;
  final num amount;
  final bool emphasized;

  const ReportBalanceCard({
    super.key,
    required this.title,
    required this.explanation,
    required this.amount,
    this.emphasized = false,
  });

  @override
  Widget build(BuildContext context) {
    final amountColor = amount < 0
        ? AppColors.negative
        : (emphasized ? AppColors.brassLight : AppColors.textPrimary);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: emphasized ? AppColors.brass.withValues(alpha: 0.08) : AppColors.surfaceAlt,
        border: Border.all(color: emphasized ? AppColors.brass : AppColors.gridLine),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(
              fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const SizedBox(height: 7),
          Text(formatMoney(amount), textDirection: TextDirection.ltr, style: TextStyle(
              fontSize: 19, fontWeight: FontWeight.w800, color: amountColor)),
          const SizedBox(height: 6),
          Text(explanation, style: const TextStyle(
              fontSize: 12, height: 1.5, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

/// کارت سند بدون حدس‌زدن حساب یا طرف حساب: فقط اطلاعات موجود نشان داده می‌شود.
class ReportTransactionCard extends StatelessWidget {
  final String description;
  final String date;
  final int? entryId;
  final num amount;
  final String? counterparty;
  final String? project;
  final List<String> cashAccounts;
  final VoidCallback onTap;

  const ReportTransactionCard({
    super.key,
    required this.description,
    required this.date,
    required this.entryId,
    required this.amount,
    required this.counterparty,
    required this.project,
    required this.cashAccounts,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final metadata = <String>[
      formatJalaliLong(date),
      if (entryId != null) 'شماره سند: ${pn(entryId!)}',
    ];
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: Text(description, style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w700))),
                  const SizedBox(width: 8),
                  const Icon(Icons.chevron_left, color: AppColors.textSecondary, size: 20),
                ],
              ),
              const SizedBox(height: 5),
              Text(formatMoney(amount), textDirection: TextDirection.ltr, style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.brassLight)),
              const SizedBox(height: 7),
              Text(metadata.join('  ·  '), style: const TextStyle(
                  fontSize: 12, color: AppColors.textSecondary)),
              if (cashAccounts.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text('صندوق/بانک در سند: ${cashAccounts.join('، ')}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ],
              if (counterparty != null) ...[
                const SizedBox(height: 4),
                Text('طرف حساب: $counterparty',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ],
              if (project != null) ...[
                const SizedBox(height: 4),
                Text('پروژه: $project',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
