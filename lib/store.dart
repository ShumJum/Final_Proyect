import 'package:hive_flutter/hive_flutter.dart';
import 'domain.dart';

class FinanceStore {
  static const String movementsBoxName = 'movements_v1';
  static const String settingsBoxName = 'settings_v1';
  static const String categoriesKey = 'categories';

  static const List<String> defaultCategories = [
    'Salario',
    'Alimentación',
    'Transporte',
    'Hogar',
    'Salud',
    'Ocio',
  ];

  final Box movementsBox;
  final Box settingsBox;

  FinanceStore({
    required this.movementsBox,
    required this.settingsBox,
  });

  List<String> getCategories() {
    final stored = settingsBox.get(categoriesKey);
    if (stored is List) {
      final list = <String>[];
      for (final item in stored) {
        final name = item.toString().trim();
        if (name.isNotEmpty &&
            name.toLowerCase() != 'todas' &&
            !list.contains(name)) {
          list.add(name);
        }
      }
      if (list.isNotEmpty) return list;
    }
    return List<String>.from(defaultCategories);
  }

  Future<void> addCategory(String rawName) async {
    final name = rawName.trim();
    if (name.isEmpty) {
      throw ArgumentError('La categoría no puede estar vacía.');
    }
    if (name.toLowerCase() == 'todas') {
      throw ArgumentError('"Todas" es un nombre reservado del filtro.');
    }
    final current = getCategories();
    for (final existing in current) {
      if (existing.toLowerCase() == name.toLowerCase()) {
        return;
      }
    }
    current.add(name);
    await settingsBox.put(categoriesKey, current);
  }

  int? getBudgetCents(int year, int month) {
    final key = 'budget:${monthKey(year, month)}';
    final value = settingsBox.get(key);
    if (value is int && value > 0) return value;
    if (value is num && value.toInt() > 0) return value.toInt();
    return null;
  }

  Future<void> setBudgetCents(int year, int month, int? cents) async {
    final key = 'budget:${monthKey(year, month)}';
    if (cents == null || cents <= 0) {
      await settingsBox.delete(key);
      return;
    }
    await settingsBox.put(key, cents);
  }

  List<Movement> getAllMovements() {
    final items = <Movement>[];
    for (final key in movementsBox.keys) {
      if (key is int) {
        final raw = movementsBox.get(key);
        if (raw is Map) {
          items.add(Movement.fromMap(key, raw));
        }
      }
    }

    items.sort((a, b) {
      final byDate = b.date.compareTo(a.date);
      if (byDate != 0) return byDate;
      final idA = a.id ?? 0;
      final idB = b.id ?? 0;
      return idB.compareTo(idA);
    });

    return items;
  }

  void _validateMovement(Movement item) {
    if (item.type != 'ingreso' && item.type != 'gasto') {
      throw ArgumentError('Tipo de movimiento inválido.');
    }
    if (item.cents <= 0) {
      throw ArgumentError('La cantidad debe ser mayor que cero.');
    }
    final cats = getCategories();
    if (!cats.contains(item.category)) {
      throw ArgumentError('La categoría no existe.');
    }
  }

  Future<int> saveMovement(Movement item) async {
    _validateMovement(item);
    final trimmedNote = item.note.trim();
    final safeNote = trimmedNote.length > 120
        ? trimmedNote.substring(0, 120)
        : trimmedNote;

    final cleanItem = Movement(
      id: item.id,
      type: item.type,
      cents: item.cents,
      category: item.category,
      date: DateTime(item.date.year, item.date.month, item.date.day),
      note: safeNote,
    );

    if (cleanItem.id == null) {
      final newKey = await movementsBox.add(cleanItem.toMap());
      return newKey;
    } else {
      await movementsBox.put(cleanItem.id!, cleanItem.toMap());
      return cleanItem.id!;
    }
  }

  Future<void> deleteMovement(int id) async {
    await movementsBox.delete(id);
  }
}