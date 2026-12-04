import 'package:intl/intl.dart';

class AppFormatters {
  static final NumberFormat _idrFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static final NumberFormat _numberFormat = NumberFormat('#,##0.##', 'id_ID');

  static const List<String> _hariIndo = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  static const List<String> _bulanIndo = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static DateTime toWib(DateTime dt) =>
      dt.toUtc().add(const Duration(hours: 7));

  static DateTime nowWib() => toWib(DateTime.now());

  static String formatIndoDateWib(DateTime wib) {
    final hari = _hariIndo[wib.weekday - 1];
    final tgl = wib.day.toString().padLeft(2, '0');
    final bln = _bulanIndo[wib.month - 1];
    return '$hari, $tgl $bln ${wib.year}';
  }

  static String formatClockWib(DateTime wib) {
    final hh = wib.hour.toString().padLeft(2, '0');
    final mm = wib.minute.toString().padLeft(2, '0');
    final ss = wib.second.toString().padLeft(2, '0');
    return '$hh:$mm:$ss WIB';
  }

  static String rupiah(num value) => _idrFormat.format(value);

  static String kg(num value) => '${_numberFormat.format(value)} kg';

  static String number(num value) => _numberFormat.format(value);

  static String apiDate(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

  static String displayDate(String isoDate) {
    try {
      final parsed = DateTime.parse(isoDate);
      return DateFormat('dd MMM yyyy').format(parsed);
    } catch (_) {
      return isoDate;
    }
  }

  static double toDouble(dynamic value, [double fallback = 0.0]) {
    if (value == null) return fallback;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? fallback;
  }

  static int toInt(dynamic value, [int fallback = 0]) {
    if (value == null) return fallback;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString()) ?? fallback;
  }
}
