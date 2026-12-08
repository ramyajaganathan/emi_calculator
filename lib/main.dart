import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'emi_logic.dart';

void main() => runApp(const EmiApp());

class EmiApp extends StatelessWidget {
  const EmiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EMI Calculator',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF1F6F5C),
      ),
      home: const EmiCalculatorPage(),
    );
  }
}

class EmiCalculatorPage extends StatelessWidget {
  const EmiCalculatorPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Loan EMI Calculator')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: const EmiCalculator(),
            ),
          ),
        ),
      ),
    );
  }
}

/// The reusable calculator widget (the "component").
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

  bool _tenureInYears = true;
  EmiResult? _result;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _rateCtrl.dispose();
    _tenureCtrl.dispose();
    super.dispose();
  }

  void _calculate() {
    if (!_formKey.currentState!.validate()) {
      setState(() => _result = null);
      return;
    }
    final tenure = int.parse(_tenureCtrl.text.trim());
    setState(() {
      _result = calculateEmi(
        principal: double.parse(_amountCtrl.text.trim()),
        annualRatePercent: double.parse(_rateCtrl.text.trim()),
        months: _tenureInYears ? tenure * 12 : tenure,
      );
    });
  }

  void _reset() {
    _amountCtrl.clear();
    _rateCtrl.clear();
    _tenureCtrl.clear();
    setState(() => _result = null);
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      // Validate as the user types, but only after they've touched a field.
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _amountCtrl,
            decoration: const InputDecoration(
              labelText: 'Loan amount',
              prefixText: '₹ ',
              border: OutlineInputBorder(),
            ),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
            ],
            textInputAction: TextInputAction.next,
            validator: validateAmount,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _rateCtrl,
            decoration: const InputDecoration(
              labelText: 'Annual interest rate',
              suffixText: '%',
              border: OutlineInputBorder(),
            ),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
            ],
            textInputAction: TextInputAction.next,
            validator: validateRate,
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  controller: _tenureCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Tenure',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _calculate(),
                  validator: (v) =>
                      validateTenure(v, tenureInYears: _tenureInYears),
                ),
              ),
              const SizedBox(width: 12),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: Text('Years')),
                  ButtonSegment(value: false, label: Text('Months')),
                ],
                selected: {_tenureInYears},
                onSelectionChanged: (s) {
                  setState(() {
                    _tenureInYears = s.first;
                    _result = null;
                  });
                  // Re-run validation since the allowed range depends on unit.
                  if (_tenureCtrl.text.isNotEmpty) {
                    _formKey.currentState!.validate();
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: _calculate,
                  child: const Text('Calculate'),
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton(onPressed: _reset, child: const Text('Reset')),
            ],
          ),
          const SizedBox(height: 24),
          if (_result != null) _ResultCard(result: _result!),
        ],
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.result});

  final EmiResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Monthly EMI', style: theme.textTheme.labelLarge),
            const SizedBox(height: 4),
            Text(
              formatInr(result.emi),
              style: theme.textTheme.headlineMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const Divider(height: 28),
            _row('Total interest', formatInr(result.totalInterest), theme),
            const SizedBox(height: 8),
            _row('Total payment', formatInr(result.totalPayment), theme),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value, ThemeData theme) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: theme.textTheme.bodyLarge),
          Text(value,
              style: theme.textTheme.bodyLarge
                  ?.copyWith(fontWeight: FontWeight.w600)),
        ],
      );
}
