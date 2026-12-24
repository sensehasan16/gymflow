import 'package:intl/intl.dart';

/// Utilitas pemformatan tanggal dan waktu Indonesia (WIB).
class DateFormatter {
  DateFormatter._();

  static final DateFormat _shortDate = DateFormat('d MMM yyyy', 'id_ID');
  static final DateFormat _fullDate = DateFormat('d MMMM yyyy', 'id_ID');
  static final DateFormat _timeWib = DateFormat('HH:mm', 'id_ID');

  static String shortDate(DateTime date) => _shortDate.format(date.toLocal());

  static String fullDate(DateTime date) => _fullDate.format(date.toLocal());

  static String timeWib(DateTime date) =>
      '${_timeWib.format(date.toLocal())} WIB';
}
