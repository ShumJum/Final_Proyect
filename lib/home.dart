import 'package:material_ui/material_ui.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'domain.dart';
import 'movement_form.dart';
import 'store.dart';

class HomePage extends StatefulWidget {
  final FinanceStore store;

  const HomePage({super.key, required this.store});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tabIndex = 0;
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  late final Listenable _movementsListenable;
  late final Listenable _settingsListenable;

  // Estado temporal del historial
  String _searchQuery = '';
  String _typeFilter = 'Todos'; // 'Todos', 'ingreso', 'gasto'
  String _categoryFilter = 'Todas';

  @override
  void initState() {
    super.initState();
    _movementsListenable = widget.store.movementsBox.listenable();
    _settingsListenable = widget.store.settingsBox.listenable();
  }

  void _changeMonth(int deltaMonths) {
    setState(() {
      _selectedMonth = DateTime(
        _selectedMonth.year,
        _selectedMonth.month + deltaMonths,
      );
    });
  }

  Future<void> _openForm({Movement? existing}) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MovementFormPage(
          store: widget.store,
          existing: existing,
          initialMonth: _selectedMonth,
        ),
      ),
    );
  }

  Future<void> _confirmDelete(Movement item) async {
    final id = item.id;
    if (id == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmar eliminación'),
        content: Text(
          '¿Borrar el movimiento de ${item.category} por ${formatUsd(item.cents)}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await widget.store.deleteMovement(id);
    }
  }

  Future<void> _showAddCategoryDialog() async {
    final controller = TextEditingController();
    String? errorText;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Nueva categoría'),
          content: TextField(
            controller: controller,
            decoration: InputDecoration(
              labelText: 'Nombre',
              errorText: errorText,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () async {
                try {
                  await widget.store.addCategory(controller.text);
                  if (!ctx.mounted) return;
                  Navigator.pop(ctx);
                } catch (e) {
                  setDialogState(() {
                    errorText = e.toString().replaceFirst(
                      'Invalid argument(s): ',
                      '',
                    );
                  });
                }
              },
              child: const Text('Agregar'),
            ),
          ],
        ),
      ),
    );

    controller.dispose();
  }

  Future<void> _showBudgetDialog(int? currentBudgetCents) async {
    final controller = TextEditingController(
      text: currentBudgetCents != null
          ? '${currentBudgetCents ~/ 100}.${(currentBudgetCents % 100).toString().padLeft(2, '0')}'
          : '',
    );
    String? errorText;
    bool saving = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            'Presupuesto ${monthKey(_selectedMonth.year, _selectedMonth.month)}',
          ),
          content: TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Límite mensual (USD)',
              errorText: errorText,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () async {
                if (saving) return;

                final parsed = parseCents(controller.text);
                if (parsed == null) {
                  setDialogState(() {
                    errorText = 'Ingresa un límite positivo válido.';
                  });
                  return;
                }

                setDialogState(() {
                  saving = true;
                  errorText = null;
                });

                try {
                  await widget.store.setBudgetCents(
                    _selectedMonth.year,
                    _selectedMonth.month,
                    parsed,
                  );
                  if (!ctx.mounted) return;
                  Navigator.pop(ctx);
                } catch (_) {
                  if (!ctx.mounted) return;
                  setDialogState(() {
                    saving = false;
                    errorText = 'No se pudo guardar el presupuesto. Inténtalo de nuevo.';
                  });
                }
              },
              child: Text(saving ? 'Guardando...' : 'Guardar'),
            ),
          ],
        ),
      ),
    );

    controller.dispose();
  }

  Widget _movementTile(Movement item) {
    final isExpense = item.type == 'gasto';
    return Card(
      child: ListTile(
        title: Text('${item.category} · ${formatUsd(item.cents)}'),
        subtitle: Text(
          item.note.isEmpty
              ? '${item.type} · ${shortDate(item.date)}'
              : '${item.type} · ${shortDate(item.date)} · ${item.note}',
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.edit),
              tooltip: 'Editar',
              onPressed: () => _openForm(existing: item),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Eliminar',
              onPressed: () => _confirmDelete(item),
            ),
          ],
        ),
        leading: Icon(
          isExpense ? Icons.arrow_downward : Icons.arrow_upward,
          color: isExpense ? Colors.red : Colors.green,
        ),
      ),
    );
  }

  Widget _buildInicio(List<Movement> allMovements) {
    final y = _selectedMonth.year;
    final m = _selectedMonth.month;

    final incomeCents = total(allMovements, 'ingreso', y, m);
    final expenseCents = total(allMovements, 'gasto', y, m);
    final balanceCents = incomeCents - expenseCents;

    final monthMovements = allMovements
        .where((item) => inMonth(item.date, y, m))
        .take(5)
        .toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Ingresos del mes: ${formatUsd(incomeCents)}'),
                const SizedBox(height: 6),
                Text('Gastos del mes: ${formatUsd(expenseCents)}'),
                const Divider(),
                Text(
                  'Balance del mes: ${formatUsd(balanceCents)}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Últimos 5 movimientos del mes',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 8),
        if (monthMovements.isEmpty)
          const Text('No hay movimientos registrados en este mes.')
        else
          for (final item in monthMovements) _movementTile(item),
      ],
    );
  }

  Widget _buildHistorial(List<Movement> allMovements) {
    final y = _selectedMonth.year;
    final m = _selectedMonth.month;
    final categories = widget.store.getCategories();

    final safeCategoryFilter =
        _categoryFilter == 'Todas' || categories.contains(_categoryFilter)
        ? _categoryFilter
        : 'Todas';

    final queryLower = _searchQuery.trim().toLowerCase();

    final filtered = allMovements.where((item) {
      final matchesMonth = inMonth(item.date, y, m);
      final matchesType = _typeFilter == 'Todos' || item.type == _typeFilter;
      final matchesCategory =
          safeCategoryFilter == 'Todas' || item.category == safeCategoryFilter;
      final matchesSearch =
          queryLower.isEmpty ||
          item.note.toLowerCase().contains(queryLower) ||
          item.category.toLowerCase().contains(queryLower);

      return matchesMonth && matchesType && matchesCategory && matchesSearch;
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          decoration: const InputDecoration(
            labelText: 'Buscar por descripción o categoría',
            prefixIcon: Icon(Icons.search),
            border: OutlineInputBorder(),
          ),
          onChanged: (val) => setState(() => _searchQuery = val),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _typeFilter,
                decoration: const InputDecoration(
                  labelText: 'Tipo',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'Todos', child: Text('Todos')),
                  DropdownMenuItem(value: 'ingreso', child: Text('Ingreso')),
                  DropdownMenuItem(value: 'gasto', child: Text('Gasto')),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _typeFilter = val);
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: safeCategoryFilter,
                decoration: const InputDecoration(
                  labelText: 'Categoría',
                  border: OutlineInputBorder(),
                ),
                items: [
                  const DropdownMenuItem(value: 'Todas', child: Text('Todas')),
                  for (final c in categories)
                    DropdownMenuItem(value: c, child: Text(c)),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _categoryFilter = val);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          const Text('No hay movimientos que coincidan con el filtro.')
        else
          for (final item in filtered) _movementTile(item),
      ],
    );
  }

  Widget _buildPresupuesto(List<Movement> allMovements) {
    final y = _selectedMonth.year;
    final m = _selectedMonth.month;
    final spentCents = total(allMovements, 'gasto', y, m);
    final budgetCents = widget.store.getBudgetCents(y, m);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        FilledButton.icon(
          onPressed: () => _showBudgetDialog(budgetCents),
          icon: const Icon(Icons.savings),
          label: Text(
            budgetCents == null
                ? 'Definir presupuesto del mes'
                : 'Cambiar presupuesto del mes',
          ),
        ),
        const SizedBox(height: 16),
        if (budgetCents == null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Este mes no tiene presupuesto definido. Gastos actuales: ${formatUsd(spentCents)}.',
              ),
            ),
          )
        else ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Límite del mes: ${formatUsd(budgetCents)}'),
                  const SizedBox(height: 6),
                  Text('Gastado: ${formatUsd(spentCents)}'),
                  const SizedBox(height: 6),
                  if (spentCents <= budgetCents)
                    Text('Disponible: ${formatUsd(budgetCents - spentCents)}')
                  else
                    Text(
                      'Exceso: ${formatUsd(spentCents - budgetCents)}',
                      style: const TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: (spentCents / budgetCents).clamp(0.0, 1.0),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Uso: ${((spentCents * 100) / budgetCents).toStringAsFixed(1)}%',
                  ),
                  if (spentCents > budgetCents) ...[
                    const SizedBox(height: 8),
                    const Text(
                      'Aviso: superaste el presupuesto mensual. Puedes seguir registrando gastos.',
                      style: TextStyle(color: Colors.red),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildReportes(List<Movement> allMovements) {
    final y = _selectedMonth.year;
    final m = _selectedMonth.month;

    final currentExpenses = total(allMovements, 'gasto', y, m);
    final prevDate = DateTime(y, m - 1);
    final prevExpenses = total(
      allMovements,
      'gasto',
      prevDate.year,
      prevDate.month,
    );
    final diffCents = currentExpenses - prevExpenses;

    final byCat = expensesByCategory(allMovements, y, m);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Gastos este mes: ${formatUsd(currentExpenses)}'),
                const SizedBox(height: 4),
                Text(
                  'Gastos mes anterior (${monthKey(prevDate.year, prevDate.month)}): ${formatUsd(prevExpenses)}',
                ),
                const SizedBox(height: 4),
                Text('Diferencia: ${formatUsd(diffCents)}'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Gastos por categoría',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 8),
        if (currentExpenses == 0 || byCat.isEmpty)
          const Text('No hay gastos en este mes para mostrar porcentajes.')
        else
          for (final entry in byCat.entries) ...[
            Builder(
              builder: (_) {
                final catCents = entry.value;
                final ratio = (catCents / currentExpenses).clamp(0.0, 1.0);
                final pct = (catCents * 100) / currentExpenses;
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${entry.key}: ${formatUsd(catCents)} (${pct.toStringAsFixed(1)}%)',
                        ),
                        const SizedBox(height: 6),
                        LinearProgressIndicator(value: ratio),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Banco Guzman Movil'),
        actions: [
          IconButton(
            icon: const Icon(Icons.folder_open),
            tooltip: 'Agregar categoría',
            onPressed: _showAddCategoryDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  tooltip: 'Mes anterior',
                  onPressed: () => _changeMonth(-1),
                ),
                Text(
                  'Mes: ${monthKey(_selectedMonth.year, _selectedMonth.month)}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  tooltip: 'Mes siguiente',
                  onPressed: () => _changeMonth(1),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListenableBuilder(
              listenable: _movementsListenable,
              builder: (context, _) {
                return ListenableBuilder(
                  listenable: _settingsListenable,
                  builder: (context, _) {
                    final allMovements = widget.store.getAllMovements();
                    if (_tabIndex == 0) return _buildInicio(allMovements);
                    if (_tabIndex == 1) return _buildHistorial(allMovements);
                    if (_tabIndex == 2) return _buildPresupuesto(allMovements);
                    return _buildReportes(allMovements);
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(),
        tooltip: 'Nuevo movimiento',
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: 'Inicio'),
          NavigationDestination(icon: Icon(Icons.list), label: 'Historial'),
          NavigationDestination(
            icon: Icon(Icons.savings),
            label: 'Presupuesto',
          ),
          NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Reportes'),
        ],
      ),
    );
  }
}
