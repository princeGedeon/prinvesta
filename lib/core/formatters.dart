import 'package:intl/intl.dart';

import '../models/enums.dart';

/// Formate une valeur exprimée en unités mineures de [currency].
String money(num value, {Currency currency = Currency.xof}) {
  final major = value / currency.factor;
  final formatted = NumberFormat.decimalPatternDigits(
    locale: 'fr_FR',
    decimalDigits: currency.decimals,
  ).format(major);
  return '${formatted} ${currency.symbol}';
}

/// Saisie compacte d'un montant : sans séparateur de milliers.
String moneyInput(num value, {Currency currency = Currency.xof}) {
  final major = value / currency.factor;
  if (currency.decimals == 0) return major.round().toString();
  return major.toStringAsFixed(currency.decimals).replaceAll('.', ',');
}

String monthLabel(DateTime date) =>
    DateFormat('MMMM yyyy', 'fr_FR').format(date);
String shortDate(DateTime date) =>
    DateFormat('dd/MM/yyyy', 'fr_FR').format(date);
DateTime monthOf(DateTime date) => DateTime(date.year, date.month);
bool sameMonth(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month;

/// Convertit un montant saisi vers les unités mineures de [currency].
int parseMoney(String text, {Currency currency = Currency.xof}) {
  final normalized = text
      .replaceAll(RegExp(r'[\s\u00a0\u202f]'), '')
      .replaceAll(',', '.');
  final value = double.tryParse(normalized);
  if (value == null || !value.isFinite) {
    throw FormatException('Saisissez un montant valide en ${currency.label}.');
  }
  if (currency.decimals == 0 && value != value.roundToDouble()) {
    throw FormatException('Le ${currency.label} se saisit en unités entières.');
  }
  final minor = (value * currency.factor).round();
  if (minor.abs() > 9000000000000) {
    throw FormatException('Montant trop élevé en ${currency.label}.');
  }
  return minor;
}

/// Convertit un montant majeur (ex. 12,50 €) vers les unités mineures.
int parseDecimalToMinor(String text, {Currency currency = Currency.xof}) =>
    parseMoney(text, currency: currency);
