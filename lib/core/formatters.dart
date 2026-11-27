import 'package:intl/intl.dart';

import '../domain/entity.dart';

/// Formatação de datas, horas e números em português (pt_PT).
const appLocale = 'pt_PT';

String formatMinutes(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';

String formatTime(DateTime value) => DateFormat.Hm(appLocale).format(value);

/// "sexta-feira, 27 de novembro"
String formatDateLong(DateTime value) => capitalize(DateFormat("EEEE, d 'de' MMMM", appLocale).format(value));

/// "27 nov. 2026"
String formatDateShort(DateTime value) => DateFormat('d MMM y', appLocale).format(value);

/// "27/11"
String formatDayMonth(DateTime value) => DateFormat('d/M', appLocale).format(value);

/// "Seg", "Ter", "Dom" (sempre 3 letras, para caber nos seletores de dia).
String formatWeekdayShort(DateTime value) {
  final name = DateFormat.EEEE(appLocale).format(value);
  return capitalize(name.substring(0, name.length < 3 ? name.length : 3));
}

String formatMonthShort(DateTime value) => DateFormat.MMM(appLocale).format(value).replaceAll('.', '').toUpperCase();

/// "Hoje", "Amanhã", "Ontem" ou a data curta.
String formatRelativeDay(DateTime value, DateTime now) {
  final diff = dateOnly(value).difference(dateOnly(now)).inDays;
  return switch (diff) {
    0 => 'Hoje',
    1 => 'Amanhã',
    -1 => 'Ontem',
    _ => formatDateShort(value),
  };
}

/// Número com vírgula decimal: 66,4 · 1,02.
String formatNumber(double value, {int decimals = 1}) {
  final pattern = decimals == 0 ? '0' : '0.${'#' * decimals}';
  return NumberFormat(pattern, appLocale).format(value);
}

String capitalize(String value) => value.isEmpty ? value : value[0].toUpperCase() + value.substring(1);

String greetingFor(DateTime now) {
  if (now.hour < 12) return 'Bom dia';
  if (now.hour < 19) return 'Boa tarde';
  return 'Boa noite';
}
