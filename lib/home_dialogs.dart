import 'package:material_ui/material_ui.dart';

import 'domain.dart';
import 'store.dart';

class AddCategoryDialog extends StatefulWidget {
  final FinanceStore store;

  const AddCategoryDialog({super.key, required this.store});

  @override
  State<AddCategoryDialog> createState() => _AddCategoryDialogState();
}

class _AddCategoryDialogState extends State<AddCategoryDialog> {
  final _controller = TextEditingController();
  String? _errorText;
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _errorText = null;
    });

    try {
      await widget.store.addCategory(_controller.text);
      if (!mounted) return;
      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorText = error.toString().replaceFirst('Invalid argument(s): ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nueva categoría'),
      content: TextField(
        controller: _controller,
        enabled: !_saving,
        decoration: InputDecoration(labelText: 'Nombre', errorText: _errorText),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Guardando...' : 'Agregar'),
        ),
      ],
    );
  }
}

class BudgetDialog extends StatefulWidget {
  final FinanceStore store;
  final int year;
  final int month;
  final int? currentBudgetCents;

  const BudgetDialog({
    super.key,
    required this.store,
    required this.year,
    required this.month,
    required this.currentBudgetCents,
  });

  @override
  State<BudgetDialog> createState() => _BudgetDialogState();
}

class _BudgetDialogState extends State<BudgetDialog> {
  late final TextEditingController _controller;
  String? _errorText;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final cents = widget.currentBudgetCents;
    _controller = TextEditingController(
      text: cents == null
          ? ''
          : '${cents ~/ 100}.${(cents % 100).toString().padLeft(2, '0')}',
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final parsed = parseCents(_controller.text);
    if (parsed == null) {
      setState(() {
        _errorText = 'Ingresa un límite positivo válido.';
      });
      return;
    }

    setState(() {
      _saving = true;
      _errorText = null;
    });

    try {
      await widget.store.setBudgetCents(widget.year, widget.month, parsed);
      if (!mounted) return;
      Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorText = 'No se pudo guardar el presupuesto. Inténtalo de nuevo.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Presupuesto ${monthKey(widget.year, widget.month)}'),
      content: TextField(
        controller: _controller,
        enabled: !_saving,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: 'Límite mensual (USD)',
          errorText: _errorText,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Guardando...' : 'Guardar'),
        ),
      ],
    );
  }
}
