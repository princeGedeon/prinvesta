import 'finance_data.dart';

class ExportOptions {
  const ExportOptions({
    required this.currency,
    this.from,
    this.to,
    this.includeJournal = true,
    this.includeLogo = true,
  });
  final Currency currency;
  final DateTime? from, to;
  final bool includeJournal, includeLogo;

  bool contains(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    final start = from == null
        ? null
        : DateTime(from!.year, from!.month, from!.day);
    final end = to == null ? null : DateTime(to!.year, to!.month, to!.day);
    return (start == null || !day.isBefore(start)) &&
        (end == null || !day.isAfter(end));
  }

  void validate() {
    if (from != null &&
        to != null &&
        DateTime(
          from!.year,
          from!.month,
          from!.day,
        ).isAfter(DateTime(to!.year, to!.month, to!.day))) {
      throw const FormatException('La fin de la période doit suivre le début.');
    }
  }
}
