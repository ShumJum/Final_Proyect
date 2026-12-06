import 'package:material_ui/material_ui.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'home.dart';
import 'store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();

  final movementsBox = await Hive.openBox(FinanceStore.movementsBoxName);
  final settingsBox = await Hive.openBox(FinanceStore.settingsBoxName);
  final store = FinanceStore(
    movementsBox: movementsBox,
    settingsBox: settingsBox,
  );

  runApp(MisFinanzasApp(store: store));
}

class MisFinanzasApp extends StatelessWidget {
  final FinanceStore store;

  const MisFinanzasApp({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Banco Guzman Movil',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: HomePage(store: store),
    );
  }
}
