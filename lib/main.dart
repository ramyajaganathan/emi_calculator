import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/scroll_behavior.dart';
import 'core/theme.dart';
import 'emi_logic.dart';
import 'ui/amortization_schedule_panel.dart';
import 'ui/calculator_formatters.dart';
import 'ui/calculator_panel.dart';

// ---------------------------------------------------------------------------
void main() => runApp(const EmiApp());

class EmiApp extends StatelessWidget {
  const EmiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EMI Calculator',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      scrollBehavior: const AppScrollBehavior(),
      home: const EmiCalculatorPage(),
    );
  }
}

// ---------------------------------------------------------------------------
// Page shell
// ---------------------------------------------------------------------------

class EmiCalculatorPage extends StatefulWidget {
  const EmiCalculatorPage({super.key});

  @override
  State<EmiCalculatorPage> createState() => _EmiCalculatorPageState();
}

class _EmiCalculatorPageState extends State<EmiCalculatorPage> {
  final _scrollController = ScrollController();
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (!node.hasPrimaryFocus ||
        (event is! KeyDownEvent && event is! KeyRepeatEvent) ||
        !_scrollController.hasClients) {
      return KeyEventResult.ignored;
    }

    final delta = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowDown => 80.0,
      LogicalKeyboardKey.arrowUp => -80.0,
      _ => null,
    };
    if (delta == null) return KeyEventResult.ignored;

    final position = _scrollController.position;
    final target = (_scrollController.offset + delta)
        .clamp(position.minScrollExtent, position.maxScrollExtent)
        .toDouble();
    _scrollController.animateTo(
      target,
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
    );
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      body: Focus(
        focusNode: _focusNode,
        autofocus: true,
        onKeyEvent: _handleKeyEvent,
        child: SingleChildScrollView(
          controller: _scrollController,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            children: [
              // Header band
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      scheme.primary,
                      Color.lerp(scheme.primary, scheme.onSurface, 0.3)!,
                    ],
                  ),
                ),
                child: SafeArea(
                  bottom: false,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1080),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
                        child: Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: scheme.onPrimary.withAlpha(30),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                Icons.account_balance_outlined,
                                color: scheme.onPrimary,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Loan EMI Calculator',
                                    style:
                                        theme.textTheme.headlineSmall?.copyWith(
                                      color: scheme.onPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Estimate your monthly EMI, total interest and full repayment schedule.',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: scheme.onPrimary.withAlpha(200),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1080),
                  child: const Padding(
                    padding: EdgeInsets.fromLTRB(16, 20, 16, 40),
                    child: EmiCalculator(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Input helpers
// ---------------------------------------------------------------------------

/// Formats digits as the user types: 1000000 -> 10,00,000 (whole rupees).
class IndianAmountFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return const TextEditingValue(text: '');

    final trimmed = digits.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    if (trimmed.length > 9) return oldValue; // max 10 crore

    final formatted = groupIndian(trimmed);

    // Keep the caret next to the same digit after commas are inserted.
    final rawCursor = newValue.selection.end;
    final cursor = rawCursor < 0
        ? newValue.text.length
        : math.min(rawCursor, newValue.text.length);
    final digitsBefore = newValue.text
        .substring(0, cursor)
        .replaceAll(RegExp(r'[^0-9]'), '')
        .length;
    var pos = 0;
    var seen = 0;
    while (pos < formatted.length && seen < digitsBefore) {
      if (formatted[pos] != ',') seen++;
      pos++;
    }
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: pos),
    );
  }
}

/// Slider ranges (the text fields accept the wider limits in [EmiLimits]).
class _SliderRange {
  static const double rateMin = 1;
  static const double rateMax = 30;
}

class _Preset {
  const _Preset(this.label, this.icon, this.amount, this.rate, this.years);
  final String label;
  final IconData icon;
  final int amount;
  final double rate;
  final int years;
}

// Illustrative starting points, not quotes from any lender.
const _presets = [
  _Preset('Home loan', Icons.home_outlined, 5000000, 8.5, 20),
  _Preset('Car loan', Icons.directions_car_outlined, 800000, 9.0, 5),
  _Preset('Personal loan', Icons.person_outline, 300000, 12.0, 3),
];

// ---------------------------------------------------------------------------
// The calculator component
// ---------------------------------------------------------------------------

class EmiCalculator extends StatefulWidget {
  const EmiCalculator({super.key});

  @override
  State<EmiCalculator> createState() => _EmiCalculatorState();
}

class _EmiCalculatorState extends State<EmiCalculator> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _rateCtrl = TextEditingController();
  final _tenureCtrl = TextEditingController();

  /// First instalment is assumed to fall next month.
  late final DateTime _firstEmi;

  bool _tenureInYears = true;

  EmiResult? _result;
  double _principal = 0;
  double _rate = 0;
  int _months = 0;
  List<ScheduleRow> _schedule = const [];
  List<YearSummary> _years = const [];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _firstEmi = DateTime(now.year, now.month + 1);
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _rateCtrl.dispose();
    _tenureCtrl.dispose();
    super.dispose();
  }

  /// Recomputes everything whenever an input changes. Results are shown only
  /// while all three inputs are valid.
  void _recalculate() {
    final valid = validateAmount(_amountCtrl.text) == null &&
        validateRate(_rateCtrl.text) == null &&
        validateTenure(_tenureCtrl.text, tenureInYears: _tenureInYears) == null;

    setState(() {
      if (!valid) {
        _result = null;
        _schedule = const [];
        _years = const [];
        return;
      }
      final tenure = int.parse(_tenureCtrl.text.trim());
      _principal = parseAmount(_amountCtrl.text)!;
      _rate = double.parse(_rateCtrl.text.trim());
      _months = _tenureInYears ? tenure * 12 : tenure;

      _result = calculateEmi(
        principal: _principal,
        annualRatePercent: _rate,
        months: _months,
      );
      _schedule = buildSchedule(
        principal: _principal,
        annualRatePercent: _rate,
        months: _months,
      );
      _years = groupByYear(_schedule);
    });
  }

  void _reset() {
    _amountCtrl.clear();
    _rateCtrl.clear();
    _tenureCtrl.clear();
    // Reset after clearing so no validation errors are left showing.
    _formKey.currentState?.reset();
    setState(() {
      _result = null;
      _schedule = const [];
      _years = const [];
    });
  }

  void _applyPreset(_Preset p) {
    _amountCtrl.text = groupIndian(p.amount.toString());
    _rateCtrl.text = p.rate.toString();
    _tenureCtrl.text = p.years.toString();
    _tenureInYears = true;
    _recalculate();
  }

  void _setTenureUnit(bool inYears) {
    if (inYears == _tenureInYears) return;
    final n = int.tryParse(_tenureCtrl.text.trim());
    if (n != null) {
      // Convert the entered value so the loan itself doesn't change.
      final converted = inYears ? math.max(1, (n / 12).round()) : n * 12;
      _tenureCtrl.text = converted.toString();
    }
    _tenureInYears = inYears;
    _recalculate();
    if (_tenureCtrl.text.isNotEmpty) _formKey.currentState?.validate();
  }

  double _sliderValue(double? v, double min, double max) {
    if (v == null) return min;
    return v.clamp(min, max).toDouble();
  }

  Future<void> _copySummary() async {
    final r = _result;
    if (r == null) return;
    final text = [
      'Loan EMI summary',
      'Loan amount: ${formatInr(_principal, decimals: 0)}',
      'Interest rate: $_rate% p.a.',
      'Tenure: $_months months',
      'Monthly EMI: ${formatInr(r.emi)}',
      'Total interest: ${formatInr(r.totalInterest)}',
      'Total payment: ${formatInr(r.totalPayment)}',
      'Last EMI: ${monthLabel(_firstEmi, _months)}',
    ].join('\n');

    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(
        content: Text('Summary copied to clipboard'),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 2),
      ));
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scheme = Theme.of(context).colorScheme;
        final inputs = _buildInputsPanel(context);
        final results = _buildResults(context);
        final wide = constraints.maxWidth >= 860;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (wide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 10, child: inputs),
                  const SizedBox(width: 20),
                  Expanded(flex: 9, child: results),
                ],
              )
            else ...[
              inputs,
              const SizedBox(height: 16),
              results,
            ],
            if (_result != null) ...[
              const SizedBox(height: 20),
              AmortizationSchedulePanel(
                schedule: _schedule,
                years: _years,
                principal: _principal,
                firstEmi: _firstEmi,
              ),
            ],
            const SizedBox(height: 20),
            Text(
              'Figures are indicative. They assume a fixed interest rate with '
              'EMIs paid at the end of each month. Actual amounts depend on '
              "your lender's terms, fees and rounding.",
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ],
        );
      },
    );
  }

  // ---- Inputs ----

  Widget _buildInputsPanel(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final amountValue = parseAmount(_amountCtrl.text);
    final amountValid = validateAmount(_amountCtrl.text) == null;
    final maxTenure = _tenureInYears ? 30.0 : 360.0;
    final tenureValue = int.tryParse(_tenureCtrl.text.trim())?.toDouble();
    final rateValue = double.tryParse(_rateCtrl.text.trim());
    final rateValid = validateRate(_rateCtrl.text) == null;
    final tenureValid =
        validateTenure(_tenureCtrl.text, tenureInYears: _tenureInYears) == null;
    final tenureMonths = tenureValue == null
        ? 0
        : (_tenureInYears ? tenureValue.toInt() * 12 : tenureValue.toInt());

    return CalculatorPanel(
      child: Form(
        key: _formKey,
        // Show errors as the user types, but only after they touch a field.
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Loan details',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              'Type a value or drag the slider.',
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 16),

            // Quick examples
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('Try an example:',
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 13,
                    )),
                for (final p in _presets)
                  ActionChip(
                    avatar: Icon(p.icon, size: 18),
                    label: Text(p.label),
                    onPressed: () => _applyPreset(p),
                  ),
              ],
            ),
            const SizedBox(height: 20),

            // ---- Amount ----
            _FieldLabel(
              'Loan amount',
              badge: amountValid ? compactInr(amountValue!) : null,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _amountCtrl,
              style: _inputTextStyle,
              decoration: _fieldDecoration(
                colorScheme: scheme,
                hint: 'e.g. 10,00,000',
                helper: 'Between ₹1,000 and ₹10 crore',
                leading: Text(
                  '₹',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: scheme.primary,
                  ),
                ),
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [IndianAmountFormatter()],
              textInputAction: TextInputAction.next,
              validator: validateAmount,
              onChanged: (_) => _recalculate(),
            ),
            const SizedBox(height: 20),

            // ---- Rate ----
            _FieldLabel(
              'Annual interest rate',
              badge: rateValid ? '${_rateLabel(rateValue!)} p.a.' : null,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _rateCtrl,
              style: _inputTextStyle,
              decoration: _fieldDecoration(
                colorScheme: scheme,
                hint: 'e.g. 8.5',
                suffix: '% p.a.',
                leading: Icon(
                  Icons.percent,
                  size: 20,
                  color: scheme.primary,
                ),
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
              ],
              textInputAction: TextInputAction.next,
              validator: validateRate,
              onChanged: (_) => _recalculate(),
            ),
            _LabeledSlider(
              value: _sliderValue(
                  rateValue, _SliderRange.rateMin, _SliderRange.rateMax),
              min: _SliderRange.rateMin,
              max: _SliderRange.rateMax,
              minLabel: '1%',
              maxLabel: '30%',
              onChanged: (v) {
                _rateCtrl.text = v.toStringAsFixed(1);
                _recalculate();
              },
            ),
            const SizedBox(height: 12),

            // ---- Tenure ----
            _FieldLabel(
              'Loan tenure',
              badge: tenureValid ? _tenureLabel(tenureMonths) : null,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _tenureCtrl,
              style: _inputTextStyle,
              decoration: _fieldDecoration(
                colorScheme: scheme,
                hint: _tenureInYears ? 'e.g. 5' : 'e.g. 60',
                suffix: _tenureInYears ? 'years' : 'months',
                leading: Icon(
                  Icons.calendar_month_outlined,
                  size: 20,
                  color: scheme.primary,
                ),
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              textInputAction: TextInputAction.done,
              validator: (v) =>
                  validateTenure(v, tenureInYears: _tenureInYears),
              onChanged: (_) => _recalculate(),
            ),
            _LabeledSlider(
              value: _sliderValue(tenureValue, 1, maxTenure),
              min: 1,
              max: maxTenure,
              divisions: maxTenure.toInt() - 1,
              minLabel: _tenureInYears ? '1 yr' : '1 mo',
              maxLabel: _tenureInYears ? '30 yrs' : '360 mo',
              onChanged: (v) {
                _tenureCtrl.text = v.round().toString();
                _recalculate();
              },
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerRight,
              child: SegmentedButton<bool>(
                showSelectedIcon: false,
                style: SegmentedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  selectedBackgroundColor: scheme.primary,
                  selectedForegroundColor: scheme.onPrimary,
                ),
                segments: const [
                  ButtonSegment(value: true, label: Text('Years')),
                  ButtonSegment(value: false, label: Text('Months')),
                ],
                selected: {_tenureInYears},
                onSelectionChanged: (s) => _setTenureUnit(s.first),
              ),
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: _reset,
              icon: const Icon(Icons.restart_alt),
              label: const Text('Reset'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---- Results ----

  Widget _buildResults(BuildContext context) {
    final result = _result;
    if (result == null) return const _EmptyResult();
    return _ResultPanel(
      result: result,
      principal: _principal,
      rate: _rate,
      months: _months,
      lastEmi: monthLabel(_firstEmi, _months),
      onCopy: _copySummary,
    );
  }
}

// ---------------------------------------------------------------------------
// Results
// ---------------------------------------------------------------------------

class _EmptyResult extends StatelessWidget {
  const _EmptyResult();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return CalculatorPanel(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
      child: Column(
        children: [
          Icon(Icons.insights_outlined,
              size: 40, color: theme.colorScheme.primary),
          const SizedBox(height: 12),
          Text(
            'Your EMI will appear here',
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Enter a valid amount, rate and tenure, or pick an example to get started.',
            textAlign: TextAlign.center,
            style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _ResultPanel extends StatelessWidget {
  const _ResultPanel({
    required this.result,
    required this.principal,
    required this.rate,
    required this.months,
    required this.lastEmi,
    required this.onCopy,
  });

  final EmiResult result;
  final double principal;
  final double rate;
  final int months;
  final String lastEmi;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final principalFraction =
        result.totalPayment == 0 ? 1.0 : principal / result.totalPayment;
    final interestPercent = ((1 - principalFraction) * 100).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Hero: monthly EMI
        Container(
          padding: const EdgeInsets.fromLTRB(24, 20, 12, 24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                scheme.primary,
                Color.lerp(scheme.primary, scheme.onSurface, 0.22)!,
              ],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Monthly EMI',
                      style: theme.textTheme.labelLarge
                          ?.copyWith(color: scheme.onPrimary.withAlpha(210)),
                    ),
                  ),
                  IconButton(
                    onPressed: onCopy,
                    tooltip: 'Copy summary',
                    icon: const Icon(Icons.copy_outlined, size: 20),
                    color: scheme.onPrimary,
                  ),
                ],
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  formatInr(result.emi),
                  style: theme.textTheme.displaySmall?.copyWith(
                    color: scheme.onPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Text(
                  '$months monthly payments at $rate% p.a. · last EMI $lastEmi',
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: scheme.onPrimary.withAlpha(210)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Breakdown: donut + legend
        CalculatorPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Payment breakdown',
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 20),
              Center(
                child: SizedBox(
                  width: 160,
                  height: 160,
                  child: CustomPaint(
                    painter: _DonutPainter(
                      principalFraction: principalFraction,
                      principalColor: scheme.primary,
                      interestColor: scheme.tertiary,
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$interestPercent%',
                            style: theme.textTheme.headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            'interest',
                            style: TextStyle(
                              color: scheme.onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              _LegendRow(
                color: scheme.primary,
                label: 'Principal amount',
                value: formatInr(principal),
              ),
              const SizedBox(height: 12),
              _LegendRow(
                color: scheme.tertiary,
                label: 'Total interest',
                value: formatInr(result.totalInterest),
              ),
              const Divider(height: 28),
              _LegendRow(
                color: null,
                label: 'Total payment',
                value: formatInr(result.totalPayment),
                bold: true,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({
    required this.color,
    required this.label,
    required this.value,
    this.bold = false,
  });

  final Color? color;
  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyLarge?.copyWith(
          fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
        );
    return Row(
      children: [
        if (color != null)
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          )
        else
          const SizedBox(width: 12),
        const SizedBox(width: 10),
        Expanded(child: Text(label, style: style)),
        Text(value, style: style),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({
    required this.principalFraction,
    required this.principalColor,
    required this.interestColor,
  });

  final double principalFraction;
  final Color principalColor;
  final Color interestColor;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 18.0;
    final rect = const Offset(stroke / 2, stroke / 2) &
        Size(size.width - stroke, size.height - stroke);

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    const start = -math.pi / 2;
    final principalSweep = 2 * math.pi * principalFraction;

    paint.color = principalColor;
    canvas.drawArc(rect, start, principalSweep, false, paint);

    paint.color = interestColor;
    canvas.drawArc(rect, start + principalSweep, 2 * math.pi - principalSweep,
        false, paint);
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.principalFraction != principalFraction ||
      old.principalColor != principalColor ||
      old.interestColor != interestColor;
}

// ---------------------------------------------------------------------------
// Field and slider building blocks
// ---------------------------------------------------------------------------

const _inputTextStyle = TextStyle(fontSize: 18, fontWeight: FontWeight.w600);

/// Decoration for the big input fields: icon badge on the left, optional unit
/// on the right. The label lives above the field in [_FieldLabel].
InputDecoration _fieldDecoration({
  required ColorScheme colorScheme,
  required String hint,
  required Widget leading,
  String? suffix,
  String? helper,
}) {
  return InputDecoration(
    hintText: hint,
    helperText: helper,
    prefixIcon: Padding(
      padding: const EdgeInsets.all(10),
      child: Container(
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(10),
        ),
        child: leading,
      ),
    ),
    prefixIconConstraints: const BoxConstraints(minWidth: 56, minHeight: 56),
    suffixText: suffix,
    errorMaxLines: 2,
  );
}

/// "8.5" for 8.5, "12" for 12.0.
String _rateLabel(double v) => v % 1 == 0 ? '${v.toStringAsFixed(0)}%' : '$v%';

/// 60 -> "5 yrs", 18 -> "1y 6m", 8 -> "8 mo".
String _tenureLabel(int months) {
  if (months < 12) return '$months mo';
  final y = months ~/ 12;
  final m = months % 12;
  if (m == 0) return '$y ${y == 1 ? 'yr' : 'yrs'}';
  return '${y}y ${m}m';
}

/// Field title with a small pill on the right that echoes the current value.
class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text, {this.badge});

  final String text;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 28,
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 150),
            child: badge == null
                ? const SizedBox.shrink(key: ValueKey('no-badge'))
                : Container(
                    key: ValueKey(badge),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      badge!,
                      style: TextStyle(
                        color: scheme.onPrimaryContainer,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Slider with a thick rounded track, ring-style thumb and min/max captions.
class _LabeledSlider extends StatelessWidget {
  const _LabeledSlider({
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    required this.minLabel,
    required this.maxLabel,
    this.divisions,
  });

  final double value;
  final double min;
  final double max;
  final int? divisions;
  final String minLabel;
  final String maxLabel;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final caption = TextStyle(
      color: scheme.onSurfaceVariant,
      fontSize: 12,
    );

    return Column(
      children: [
        const SizedBox(height: 6),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 8,
            trackShape: const RoundedRectSliderTrackShape(),
            activeTrackColor: scheme.primary,
            inactiveTrackColor: scheme.outlineVariant,
            thumbColor: scheme.primary,
            thumbShape: _RingThumbShape(
              surfaceColor: scheme.surface,
              ringColor: scheme.primary,
              shadowColor: scheme.shadow.withAlpha(50),
            ),
            overlayColor: scheme.primary.withAlpha(28),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 22),
            tickMarkShape: SliderTickMarkShape.noTickMark,
            showValueIndicator: ShowValueIndicator.never,
          ),
          child: Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
        ),
        // 22px matches the slider's overlay inset so captions sit under the
        // ends of the track.
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(minLabel, style: caption),
              Text(maxLabel, style: caption),
            ],
          ),
        ),
      ],
    );
  }
}

/// White knob with a coloured ring and soft shadow; grows slightly when held.
class _RingThumbShape extends SliderComponentShape {
  const _RingThumbShape({
    required this.surfaceColor,
    required this.ringColor,
    required this.shadowColor,
  });

  static const double _radius = 11;
  final Color surfaceColor;
  final Color ringColor;
  final Color shadowColor;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      const Size.fromRadius(_radius + 2);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    final r = _radius + 2 * activationAnimation.value;

    // Soft shadow
    canvas.drawCircle(
      center.translate(0, 1.5),
      r,
      Paint()
        ..color = shadowColor
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.drawCircle(center, r, Paint()..color = surfaceColor);
    // Coloured ring (stroke is centred on its radius, so inset by half)
    canvas.drawCircle(
      center,
      r - 2,
      Paint()
        ..color = ringColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
  }
}
