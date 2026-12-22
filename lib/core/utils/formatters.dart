import 'package:intl/intl.dart';

class AppFormatters {
  AppFormatters._();

  static final NumberFormat _currency = NumberFormat.currency(
    locale: 'tr_TR',
    symbol: '₺',
    decimalDigits: 0,
  );

  static String currency(num amount) => _currency.format(amount);

  static String date(DateTime? dt) {
    if (dt == null) return '—';
    return DateFormat('dd.MM.yyyy').format(dt.toLocal());
  }

  static String dateTime(DateTime? dt) {
    if (dt == null) return '—';
    return DateFormat('dd.MM.yyyy HH:mm').format(dt.toLocal());
  }

  static String time(DateTime? dt) {
    if (dt == null) return '—';
    return DateFormat('HH:mm').format(dt.toLocal());
  }

  static String relativeTime(DateTime dt) {
    final diff = DateTime.now().difference(dt.toLocal());
    if (diff.inMinutes < 1) return 'Şimdi';
    if (diff.inMinutes < 60) return '${diff.inMinutes} dk önce';
    if (diff.inHours < 24) return '${diff.inHours} sa önce';
    if (diff.inDays < 7) return '${diff.inDays} gün önce';
    return date(dt);
  }
}
