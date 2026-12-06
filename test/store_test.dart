import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:final_proyect/domain.dart';
import 'package:final_proyect/store.dart';

void main() {
  test(
    'FinanceStore crea, actualiza conservando id y persiste al reabrir',
    () async {
      final tempDir = await Directory.systemTemp.createTemp('hive_test_');
      Hive.init(tempDir.path);

      var mBox = await Hive.openBox(FinanceStore.movementsBoxName);
      var sBox = await Hive.openBox(FinanceStore.settingsBoxName);
      var store = FinanceStore(movementsBox: mBox, settingsBox: sBox);

      final id = await store.saveMovement(
        Movement(
          type: 'gasto',
          cents: 8500,
          category: 'Alimentación',
          date: DateTime(2026, 11, 12),
          note: 'Supermercado',
        ),
      );

      await store.saveMovement(
        Movement(
          id: id,
          type: 'gasto',
          cents: 9000,
          category: 'Alimentación',
          date: DateTime(2026, 11, 12),
          note: 'Supermercado editado',
        ),
      );

      await Hive.close();

      Hive.init(tempDir.path);
      mBox = await Hive.openBox(FinanceStore.movementsBoxName);
      sBox = await Hive.openBox(FinanceStore.settingsBoxName);
      store = FinanceStore(movementsBox: mBox, settingsBox: sBox);

      final all = store.getAllMovements();
      expect(all.length, 1);
      expect(all.first.id, id);
      expect(all.first.cents, 9000);
      expect(all.first.note, 'Supermercado editado');

      await Hive.close();
      await tempDir.delete(recursive: true);
    },
  );

  test('FinanceStore guarda y elimina presupuestos mensuales', () async {
    final tempDir = await Directory.systemTemp.createTemp('hive_budget_test_');
    Hive.init(tempDir.path);

    final mBox = await Hive.openBox(FinanceStore.movementsBoxName);
    final sBox = await Hive.openBox(FinanceStore.settingsBoxName);
    final store = FinanceStore(movementsBox: mBox, settingsBox: sBox);

    await store.setBudgetCents(2026, 12, 125050);
    expect(store.getBudgetCents(2026, 12), 125050);

    await store.setBudgetCents(2026, 12, null);
    expect(store.getBudgetCents(2026, 12), isNull);

    await Hive.close();
    await tempDir.delete(recursive: true);
  });
}
