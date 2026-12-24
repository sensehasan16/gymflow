import 'package:intl/intl.dart';

/// Utilitas pemformatan mata uang Rupiah.
class CurrencyFormatter {
  CurrencyFormatter._();

  static final NumberFormat _rupiahFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp',
    decimalDigits: 0,
  );

  static String format(int amount) => _rupiahFormat.format(amount);
}
