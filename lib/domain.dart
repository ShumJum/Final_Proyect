class Movement {
  final int? id;
  final String type; // 'ingreso' o 'gasto'
  final int cents; // siempre mayor que 0
  final String category;
  final DateTime date;
  final String note;

  Movement({
    this.id,
    required this.type,
    required this.cents,
    required this.category,
    required this.date,
    required this.note,
  });

  Map<String, dynamic> toMap() {
    final localDate = DateTime(date.year, date.month, date.day);
    return {
      'type': type,
      'cents': cents,
      'category': category,
      'date': localDate.toIso8601String(),
      'note': note,
    };
  }

  factory Movement.fromMap(int id, Map<dynamic, dynamic> map) {
    final rawDate = map['date']?.toString() ?? '';
    final parsedDate = DateTime.tryParse(rawDate) ?? DateTime.now();
    return Movement(
      id: id,
      type: map['type']?.toString() ?? 'gasto',
      cents: (map['cents'] as num?)?.toInt() ?? 0,
      category: map['category']?.toString() ?? '',
      date: DateTime(parsedDate.year, parsedDate.month, parsedDate.day),
      note: map['note']?.toString() ?? '',
    );
  }
}

int? parseCents(String input) {
  var text = input.trim();
  if (text.isEmpty) return null;

  // Cambiar coma decimal por punto, pero rechazar si hay separadores de miles
  if (text.contains(',') && text.contains('.')) return null;
  if (text.contains(',')) {
    final commaParts = text.split(',');
    if (commaParts.length != 2) return null;
    text = '${commaParts[0]}.${commaParts[1]}';
  }

  if (text.startsWith('+') || text.startsWith('-')) return null;

  final dotParts = text.split('.');
  if (dotParts.length > 2) return null;

  final intPart = dotParts[0];
  final decPart = dotParts.length == 2 ? dotParts[1] : '';

  if (intPart.isEmpty && decPart.isEmpty) return null;
  if (intPart.length > 9) return null;
  if (decPart.length > 2) return null;

  for (var i = 0; i < intPart.length; i++) {
    final code = intPart.codeUnitAt(i);
    if (code < 48 || code > 57) return null;
  }

  for (var i = 0; i < decPart.length; i++) {
    final code = decPart.codeUnitAt(i);
    if (code < 48 || code > 57) return null;
  }

  final whole = intPart.isEmpty ? 0 : int.parse(intPart);
  var paddedDec = decPart;
  while (paddedDec.length < 2) {
    paddedDec = '${paddedDec}0';
  }
  final centsDec = paddedDec.isEmpty ? 0 : int.parse(paddedDec);

  final totalCents = whole * 100 + centsDec;
  if (totalCents <= 0) return null;
  return totalCents;
}

bool inMonth(DateTime date, int year, int month) {
  return date.year == year && date.month == month;
}

int total(List<Movement> items, String type, int year, int month) {
  var sum = 0;
  for (final item in items) {
    if (item.type == type && inMonth(item.date, year, month)) {
      sum += item.cents;
    }
  }
  return sum;
}

Map<String, int> expensesByCategory(List<Movement> items, int year, int month) {
  final result = <String, int>{};
  for (final item in items) {
    if (item.type == 'gasto' && inMonth(item.date, year, month)) {
      final current = result[item.category] ?? 0;
      result[item.category] = current + item.cents;
    }
  }
  return result;
}

String monthKey(int year, int month) {
  final mm = month.toString().padLeft(2, '0');
  return '$year-$mm';
}

String shortDate(DateTime date) {
  final dd = date.day.toString().padLeft(2, '0');
  final mm = date.month.toString().padLeft(2, '0');
  return '$dd/$mm/${date.year}';
}

String formatUsd(int cents) {
  final negative = cents < 0;
  final absCents = cents.abs();
  final dollars = absCents ~/ 100;
  final rem = (absCents % 100).toString().padLeft(2, '0');
  final sign = negative ? '-' : '';
  return '$sign\$$dollars.$rem';
}