import 'package:flutter_test/flutter_test.dart';
import 'package:final_proyect/domain.dart';

void main() {
  test('parseCents valida cantidades en USD sin double ni miles', () {
    expect(parseCents('2400'), 240000);
    expect(parseCents('12.35'), 1235);
    expect(parseCents('12,50'), 1250);
    expect(parseCents('-5'), isNull);
    expect(parseCents('0'), isNull);
    expect(parseCents('2.345'), isNull);
    expect(parseCents('1,000.00'), isNull);
  });

  test('inMonth, total y expensesByCategory filtran por año y mes', () {
    final items = [
      Movement(
        id: 1,
        type: 'ingreso',
        cents: 150000,
        category: 'Salario',
        date: DateTime(2026, 11, 5),
        note: '',
      ),
      Movement(
        id: 2,
        type: 'gasto',
        cents: 8500,
        category: 'Alimentación',
        date: DateTime(2026, 11, 10),
        note: 'Compra',
      ),
      Movement(
        id: 3,
        type: 'gasto',
        cents: 4000,
        category: 'Alimentación',
        date: DateTime(2025, 11, 10),
        note: 'Año pasado',
      ),
    ];

    expect(total(items, 'ingreso', 2026, 11), 150000);
    expect(total(items, 'gasto', 2026, 11), 8500);
    expect(expensesByCategory(items, 2026, 11), {'Alimentación': 8500});
  });
}
