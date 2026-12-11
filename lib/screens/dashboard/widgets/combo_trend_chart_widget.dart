import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../models/management_dashboard_data.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/formatters.dart';
import '../../../widgets/metric_strip.dart';

/// نمودار ترکیبی درآمد/هزینه/دریافتی داشبورد - دو سری تعهدی (درآمد، هزینه)
/// به‌صورت ستون کنار هم، و دریافتی نقدی به‌صورت خط روی همان نمودار؛ با محور
/// Y واقعی (خط‌های راهنما + مقیاس عددی). مقادیر دقیق با لمس نمودار یا
/// بازکردن فهرست اعداد دیده می‌شوند تا در بازه‌های طولانی روی هم نیفتند.
///
/// عمداً با CustomPainter دستی رسم می‌شود، نه ترکیب BarChart+LineChart از
/// fl_chart روی هم (تکنیک رایج ولی شکننده - چون BarChart موقعیت افقی
/// ستون‌ها را از روی تعداد عناصر لیست حساب می‌کند، نه مقدار x واقعی، در
/// حالی‌که LineChart از مختصات پیوسته واقعی استفاده می‌کند؛ هم‌ترازکردن دقیق
/// این دو مقیاس متفاوت دقیقاً همان کلاس باگی است که قبلاً در همین نمودار
/// رفع شد). رسم دستی یعنی موقعیت ستون‌ها و نقاط خط از یک منبع واحد محاسبه
/// می‌شوند و هرگز از هم جدا نمی‌افتند.
///
/// جهت محور افقی: چپ‌به‌راست بر حسب زمان - قدیمی‌ترین Bucket سمت چپ،
/// جدیدترین سمت راست (رایج‌ترین جهت نمودارهای زمانی، طبق درخواست صریح
/// کاربر؛ نسخه قبلی این نمودار عمداً برعکس بود، اما آن تصمیم با این
/// درخواست جایگزین شد).
///
/// [caption] زیرنویس زیر کل محور افقی - سطح هفته: «هفته N | تاریخ تا
/// تاریخ»، سطح ماه: «نام‌ماه سال»، سطح فصل/سال: «سال سال» - از
/// DashboardPeriodResolver.buildAxisPlan می‌آید.
class ComboTrendChartWidget extends StatefulWidget {
  final String title;
  final List<TrendPoint> income;
  final List<TrendPoint> expense;
  final List<TrendPoint> receipts;
  final String? caption;
  final double? receiptsTotal;

  const ComboTrendChartWidget({
    super.key,
    required this.title,
    required this.income,
    required this.expense,
    required this.receipts,
    this.caption,
    this.receiptsTotal,
  });

  static const Color receiptsColor = AppColors.textPrimary;

  @override
  State<ComboTrendChartWidget> createState() => _ComboTrendChartWidgetState();
}

class _ComboTrendChartWidgetState extends State<ComboTrendChartWidget> {
  int? _selectedIndex;
  static const double _leftAxisWidth = 50;

  int get _count => [widget.income.length, widget.expense.length, widget.receipts.length].fold(0, math.max);

  @override
  void didUpdateWidget(covariant ComboTrendChartWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.income != widget.income || oldWidget.expense != widget.expense ||
        oldWidget.receipts != widget.receipts) {
      _selectedIndex = null;
    }
  }

  double? _valueAt(List<TrendPoint> series, int index) =>
      index < series.length ? series[index].value : null;

  String _labelAt(int index) {
    if (index < widget.income.length) return widget.income[index].label;
    if (index < widget.expense.length) return widget.expense[index].label;
    if (index < widget.receipts.length) return widget.receipts[index].label;
    return '';
  }

  String _valueText(List<TrendPoint> series, int index) {
    final value = _valueAt(series, index);
    return value == null ? '—' : formatMoney(value);
  }

  void _selectAt(double x, double width) {
    final plotWidth = width - _leftAxisWidth;
    if (_count == 0 || plotWidth <= 0 || x < _leftAxisWidth || x > width) return;
    final index = (((x - _leftAxisWidth) / plotWidth) * _count).floor().clamp(0, _count - 1).toInt();
    setState(() => _selectedIndex = index);
  }

  void _showValues() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      builder: (context) => SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.75,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: Text('اعداد نمودار', style: AppTextStyles.pageHeading),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text('— یعنی داده‌ای موجود نیست؛ صفر با عدد نمایش داده می‌شود.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                itemCount: _count,
                itemBuilder: (context, index) => Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_labelAt(index), style: const TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        Text('درآمد: ${_valueText(widget.income, index)}'),
                        Text('هزینه: ${_valueText(widget.expense, index)}'),
                        Text('دریافتی نقدی: ${_valueText(widget.receipts, index)}'),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = _count;
    final hasAnyData = widget.income.any((p) => p.value != null) ||
        widget.expense.any((p) => p.value != null) ||
        widget.receipts.any((p) => p.value != null);
    final selected = _selectedIndex;

    return SurfaceBox(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.caption == null ? widget.title : '${widget.title} · ${widget.caption}',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 14,
            runSpacing: 4,
            children: [
              const _LegendDot(color: AppColors.chartIncome, label: 'درآمد'),
              const _LegendDot(color: AppColors.chartExpense, label: 'هزینه'),
              _LegendLine(
                color: ComboTrendChartWidget.receiptsColor,
                label: widget.receiptsTotal == null
                    ? 'دریافتی نقدی'
                    : 'دریافتی نقدی ${formatMoney(widget.receiptsTotal!, withSuffix: false)}',
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (!hasAnyData)
            const SizedBox(
              height: 100,
              child: Center(child: Text('داده کافی برای رسم نمودار در این بازه وجود ندارد.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 12))),
            )
          else ...[
            SizedBox(
              height: 230,
              width: double.infinity,
              child: LayoutBuilder(builder: (context, constraints) => GestureDetector(
                key: const ValueKey('dashboard-trend-chart'),
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) => _selectAt(details.localPosition.dx, constraints.maxWidth),
                child: CustomPaint(painter: _ComboChartPainter(
                  income: widget.income,
                  expense: widget.expense,
                  receipts: widget.receipts,
                  count: count,
                  selectedIndex: selected,
                )),
              )),
            ),
            if (selected != null && selected < count) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_labelAt(selected), style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text('درآمد: ${_valueText(widget.income, selected)}'),
                  Text('هزینه: ${_valueText(widget.expense, selected)}'),
                  Text('دریافتی نقدی: ${_valueText(widget.receipts, selected)}'),
                ]),
              ),
            ] else
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text('برای دیدن اعداد دقیق، نمودار را لمس کنید.',
                    style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
              ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: _showValues,
                icon: const Icon(Icons.list_alt_outlined, size: 18),
                label: const Text('فهرست اعداد نمودار'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
          width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
      const SizedBox(width: 5),
      // Flexible: در صفحه باریک یا فونت بزرگ، برچسب می‌شکند به‌جای بیرون‌زدن.
      Flexible(child: Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary))),
    ]);
  }
}

class _LegendLine extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendLine({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 14, height: 2, color: color),
      const SizedBox(width: 4),
      Container(width: 6, height: 6, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 5),
      // Flexible: در صفحه باریک یا فونت بزرگ، برچسب می‌شکند به‌جای بیرون‌زدن.
      Flexible(child: Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary))),
    ]);
  }
}

class _ComboChartPainter extends CustomPainter {
  final List<TrendPoint> income;
  final List<TrendPoint> expense;
  final List<TrendPoint> receipts;
  final int count;
  final int? selectedIndex;

  _ComboChartPainter({
    required this.income,
    required this.expense,
    required this.receipts,
    required this.count,
    required this.selectedIndex,
  });

  double? _valueAt(List<TrendPoint> series, int i) => i < series.length ? series[i].value : null;

  String _labelAt(int i) {
    if (i < income.length) return income[i].label;
    if (i < expense.length) return expense[i].label;
    if (i < receipts.length) return receipts[i].label;
    return '';
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (count == 0) return;

    double minVal = 0;
    double maxVal = 0;
    for (var i = 0; i < count; i++) {
      for (final v in [_valueAt(income, i), _valueAt(expense, i), _valueAt(receipts, i)]) {
        if (v != null) {
          minVal = math.min(minVal, v);
          maxVal = math.max(maxVal, v);
        }
      }
    }
    final step = _niceStep((maxVal - minVal) / 5);
    final axisMin = (minVal / step).floor() * step;
    var axisMax = (maxVal / step).ceil() * step;
    if (axisMax <= axisMin) axisMax = axisMin + step;
    final tickCount = ((axisMax - axisMin) / step).round().clamp(1, 10);

    const labelStyle = TextStyle(fontSize: 10, color: AppColors.textSecondary);
    const leftAxisWidth = 50.0;
    const bottomLabelHeight = 22.0;
    const plotLeft = leftAxisWidth;
    final plotRight = size.width;
    const plotTop = 10.0;
    final plotBottom = size.height - bottomLabelHeight;
    final plotWidth = plotRight - plotLeft;
    final plotHeight = plotBottom - plotTop;
    if (plotWidth <= 0 || plotHeight <= 0) return;
    double yFor(double value) => plotBottom - ((value - axisMin) / (axisMax - axisMin)) * plotHeight;
    final zeroY = yFor(0);

    final gridPaint = Paint()
      ..color = AppColors.gridLine.withValues(alpha: 0.6)
      ..strokeWidth = 0.6;

    final basePaint = Paint()
      ..color = AppColors.lineStrong
      ..strokeWidth = 1;

    for (var t = 0; t <= tickCount; t++) {
      final value = axisMin + step * t;
      final y = yFor(value);
      canvas.drawLine(Offset(plotLeft, y), Offset(plotRight, y), value.abs() < step * 0.001 ? basePaint : gridPaint);
      _drawText(
        canvas,
        value == 0 ? '۰' : formatMoneyCompact(value),
        Offset(leftAxisWidth - 6, y),
        const TextStyle(fontSize: 9, color: AppColors.textSecondary),
        align: TextAlign.right,
        anchorY: 0.5,
        maxWidth: leftAxisWidth - 6,
      );
    }

    final slotWidth = plotWidth / count;
    final barWidth = math.min(16.0, slotWidth * 0.26);
    final barGap = math.min(2.0, slotWidth * 0.1);
    final labelIndices = <int>{
      for (var j = 0; j <= math.min(5, count - 1); j++)
        if (count > 1) (j * (count - 1) / math.min(5, count - 1)).round() else 0,
    };

    final linePoints = <Offset?>[];

    for (var i = 0; i < count; i++) {
      // i=۰ قدیمی‌ترین Bucket است و سمت چپ می‌افتد، i=count-1 (جدیدترین)
      // سمت راست - جهت زمانی چپ‌به‌راست.
      final slot = i;
      final centerX = plotLeft + (slot + 0.5) * slotWidth;

      if (selectedIndex == i) {
        canvas.drawLine(Offset(centerX, plotTop), Offset(centerX, plotBottom),
            Paint()..color = AppColors.brass.withValues(alpha: 0.45)..strokeWidth = 1);
      }

      void drawBar(double? value, double left, Color color) {
        if (value == null || value == 0) return;
        final y = yFor(value);
        final rect = Rect.fromLTRB(left, math.min(zeroY, y), left + barWidth, math.max(zeroY, y));
        canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(2)), Paint()..color = color);
      }

      drawBar(_valueAt(income, i), centerX - barGap / 2 - barWidth, AppColors.chartIncome);
      drawBar(_valueAt(expense, i), centerX + barGap / 2, AppColors.chartExpense);

      final receiptV = _valueAt(receipts, i);
      linePoints.add(receiptV != null ? Offset(centerX, yFor(receiptV)) : null);

      if (labelIndices.contains(i)) {
        final maxLabelWidth = math.min(48.0, plotWidth / math.min(6, count));
        final labelX = centerX.clamp(plotLeft + maxLabelWidth / 2, plotRight - maxLabelWidth / 2).toDouble();
        _drawText(canvas, _labelAt(i), Offset(labelX, plotBottom + 6), labelStyle,
            anchorY: 0, maxWidth: maxLabelWidth);
      }
    }

    // خط دریافتی - پیوسته بین نقاط متوالی غیر-null، با شکست روی null
    // (بدون درون‌یابی ساختگی روی Bucketهای بدون داده).
    final linePaint = Paint()
      ..color = ComboTrendChartWidget.receiptsColor
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    Offset? prev;
    for (final p in linePoints) {
      if (p == null) {
        prev = null;
        continue;
      }
      if (prev != null) canvas.drawLine(prev, p, linePaint);
      prev = p;
    }
    for (var i = 0; i < linePoints.length; i++) {
      final p = linePoints[i];
      if (p == null) continue;
      final radius = selectedIndex == i ? 4.0 : (count > 16 ? 1.6 : 3.0);
      canvas.drawCircle(p, radius, Paint()..color = ComboTrendChartWidget.receiptsColor);
    }
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset pos,
    TextStyle style, {
    TextAlign align = TextAlign.center,
    double anchorY = 0.5,
    double? maxWidth,
  }) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textAlign: align,
      textDirection: TextDirection.rtl,
      maxLines: 1,
    )..layout(maxWidth: maxWidth ?? double.infinity);
    double dx;
    if (align == TextAlign.left) {
      dx = pos.dx;
    } else if (align == TextAlign.right) {
      dx = pos.dx - tp.width;
    } else {
      dx = pos.dx - tp.width / 2;
    }
    tp.paint(canvas, Offset(dx, pos.dy - tp.height * anchorY));
  }

  /// نزدیک‌ترین «عدد گرد» بزرگ‌تر یا مساوی roughStep (الگوی ۱/۲/۵ × ۱۰^k) -
  /// برای این‌که خط‌های راهنمای محور Y روی اعدادی مثل ۵۰,۰۰۰,۰۰۰ بیفتند،
  /// نه اعداد عجیب مثل ۴۳,۷۵۰,۰۰۰.
  double _niceStep(double roughStep) {
    if (roughStep <= 0) return 1;
    final magnitude = math.pow(10, (math.log(roughStep) / math.ln10).floor()).toDouble();
    final residual = roughStep / magnitude;
    double niceResidual;
    if (residual <= 1) {
      niceResidual = 1;
    } else if (residual <= 2) {
      niceResidual = 2;
    } else if (residual <= 5) {
      niceResidual = 5;
    } else {
      niceResidual = 10;
    }
    return niceResidual * magnitude;
  }

  @override
  bool shouldRepaint(covariant _ComboChartPainter oldDelegate) {
    return oldDelegate.income != income ||
        oldDelegate.expense != expense ||
        oldDelegate.receipts != receipts ||
        oldDelegate.count != count ||
        oldDelegate.selectedIndex != selectedIndex;
  }
}
