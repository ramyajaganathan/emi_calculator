import 'package:flutter/material.dart';

import '../emi_logic.dart';
import 'calculator_formatters.dart';
import 'calculator_panel.dart';

class AmortizationSchedulePanel extends StatelessWidget {
  const AmortizationSchedulePanel({
    super.key,
    required this.schedule,
    required this.years,
    required this.principal,
    required this.firstEmi,
  });

  final List<ScheduleRow> schedule;
  final List<YearSummary> years;
  final double principal;
  final DateTime firstEmi;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final balances = schedule.map((row) => row.balance).toList();

    return CalculatorPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Repayment schedule',
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Outstanding balance over the life of the loan, and what each year pays off.',
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Outstanding balance',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              Text(
                compactInr(principal),
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 140,
            width: double.infinity,
            child: CustomPaint(
              painter: _BalancePainter(
                balances: balances,
                principal: principal,
                color: scheme.primary,
                gridColor: scheme.outlineVariant,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                monthLabel(firstEmi, 1),
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
              Text(
                monthLabel(firstEmi, schedule.length),
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Divider(height: 1),
          Theme(
            data: theme.copyWith(dividerColor: Colors.transparent),
            child: Column(
              children: [
                for (var i = 0; i < years.length; i++)
                  _YearTile(
                    summary: years[i],
                    firstEmi: firstEmi,
                    initiallyExpanded: i == 0,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _YearTile extends StatefulWidget {
  const _YearTile({
    required this.summary,
    required this.firstEmi,
    required this.initiallyExpanded,
  });

  final YearSummary summary;
  final DateTime firstEmi;
  final bool initiallyExpanded;

  @override
  State<_YearTile> createState() => _YearTileState();
}

class _YearTileState extends State<_YearTile> {
  late bool _expanded = widget.initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final small = TextStyle(color: scheme.onSurfaceVariant, fontSize: 12);
    final summary = widget.summary;
    final first = summary.rows.first.month;
    final last = summary.rows.last.month;

    return Column(
      children: [
        InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Year ${summary.year}  ·  '
                        '${monthLabel(widget.firstEmi, first)} – '
                        '${monthLabel(widget.firstEmi, last)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 16,
                        runSpacing: 2,
                        children: [
                          Text(
                            'Principal ${formatInr(summary.principalPaid, decimals: 0)}',
                            style: small,
                          ),
                          Text(
                            'Interest ${formatInr(summary.interestPaid, decimals: 0)}',
                            style: small,
                          ),
                          Text(
                            'Balance ${formatInr(summary.closingBalance, decimals: 0)}',
                            style: small,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Icon(
                  _expanded ? Icons.expand_less : Icons.expand_more,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
        if (_expanded)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              children: [
                const _MonthRow.header(),
                const SizedBox(height: 4),
                for (final row in summary.rows)
                  _MonthRow(
                    label: monthLabel(widget.firstEmi, row.month),
                    interest: row.interest,
                    principal: row.principal,
                    balance: row.balance,
                  ),
              ],
            ),
          ),
        const Divider(height: 1),
      ],
    );
  }
}

class _MonthRow extends StatelessWidget {
  const _MonthRow({
    required this.label,
    required this.interest,
    required this.principal,
    required this.balance,
  }) : isHeader = false;

  const _MonthRow.header()
      : isHeader = true,
        label = 'Month',
        interest = null,
        principal = null,
        balance = null;

  final bool isHeader;
  final String label;
  final double? interest;
  final double? principal;
  final double? balance;

  Widget _cell(String text, TextStyle style) => Expanded(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerRight,
          child: Text(text, style: style),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = TextStyle(
      fontSize: 12.5,
      fontWeight: isHeader ? FontWeight.w700 : FontWeight.w400,
      color: isHeader ? scheme.onSurfaceVariant : null,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(width: 76, child: Text(label, style: style)),
          _cell(
            isHeader ? 'Interest' : formatInr(interest!, decimals: 0),
            style,
          ),
          _cell(
            isHeader ? 'Principal' : formatInr(principal!, decimals: 0),
            style,
          ),
          _cell(
            isHeader ? 'Balance' : formatInr(balance!, decimals: 0),
            style,
          ),
        ],
      ),
    );
  }
}

class _BalancePainter extends CustomPainter {
  _BalancePainter({
    required this.balances,
    required this.principal,
    required this.color,
    required this.gridColor,
  });

  final List<double> balances;
  final double principal;
  final Color color;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = size.height * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    if (balances.isEmpty || principal <= 0) return;

    final n = balances.length;
    Offset at(int i, double balance) => Offset(
          size.width * i / n,
          size.height * (1 - balance / principal),
        );

    final line = Path()..moveTo(0, 0);
    for (var i = 1; i <= n; i++) {
      final point = at(i, balances[i - 1]);
      line.lineTo(point.dx, point.dy);
    }

    final area = Path.from(line)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(area, Paint()..color = color.withAlpha(36));
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_BalancePainter old) =>
      old.balances != balances ||
      old.principal != principal ||
      old.color != color ||
      old.gridColor != gridColor;
}
