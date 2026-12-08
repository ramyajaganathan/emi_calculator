# Loan EMI Calculator (Flutter)

A small loan EMI calculator. Enter a loan amount, annual interest rate and tenure, and it shows the monthly EMI, total interest and total payment.

## Run it

```bash
flutter pub get
flutter run -d chrome        # or any device
flutter test                 # unit tests for the maths and validation
```

## How it works

EMI uses the standard reducing-balance formula:

```text
EMI = P × r × (1 + r)^n / ((1 + r)^n - 1)
```

- `P` is the principal loan amount.
- `r` is the monthly interest rate. It is calculated from the annual rate as `annual rate / 12 / 100`.
- `n` is the tenure in months.

For example, a loan of 100,000 at 12% annual interest for 12 months has:

- `r = 12 / 12 / 100 = 0.01`
- `n = 12`
- EMI ≈ 8,884.88

- Total payment = EMI x n
- Total interest = Total payment - P
- At 0% interest the formula divides by zero, so it falls back to P / n.

## Validation

| Field  | Rule |
|--------|------|
| Amount | Number between 1,000 and 10,00,00,000 |
| Rate   | Number between 0.1% and 50% |
| Tenure | Whole number, 1 to 30 years (or 1 to 360 months) |

Errors show under each field as you type (after you first touch it) and again on **Calculate**. Results are hidden while any input is invalid. Input filters also block letters and extra decimal places. Changing the Years/Months toggle re-validates the tenure.

## Structure

- `lib/emi_logic.dart` - pure Dart: EMI calculation, validators, INR formatting. No Flutter imports, so it is easy to test.
- `lib/main.dart` - UI (`EmiCalculator` widget plus the demo app).
- `test/emi_logic_test.dart` - checks EMI figures, validation edge cases and formatting.

## Design choices and trade-offs

- Logic is separated from UI so the maths can be tested without pumping widgets.
- Validators are plain functions of the string input, shared by the UI and tests.
- Amounts use `double`. That is fine for a display calculator, but a real lender would use a decimal type and defined rounding rules.
- Results are shown rounded to 2 decimals; banks may round EMI to the nearest rupee, so figures can differ slightly.
- Limits are assumptions I picked; they live in `EmiLimits` and are easy to change.

## Possible next steps

- Amortization schedule (principal vs interest per month)
- Slider inputs and a principal/interest pie chart
- Widget tests for the form flow
