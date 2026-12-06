import 'package:material_ui/material_ui.dart';
import 'domain.dart';
import 'store.dart';

class MovementFormPage extends StatefulWidget {
  final FinanceStore store;
  final Movement? existing;
  final DateTime? initialMonth;

  const MovementFormPage({
    super.key,
    required this.store,
    this.existing,
    this.initialMonth,
  });

  @override
  State<MovementFormPage> createState() => _MovementFormPageState();
}

class _MovementFormPageState extends State<MovementFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountCtrl;
  late final TextEditingController _noteCtrl;

  late String _type;
  late String _category;
  late DateTime _date;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    final categories = widget.store.getCategories();

    if (existing != null) {
      _type = existing.type;
      _category = categories.contains(existing.category)
          ? existing.category
          : categories.first;
      _date = existing.date;
      final dollars = existing.cents ~/ 100;
      final rem = (existing.cents % 100).toString().padLeft(2, '0');
      _amountCtrl = TextEditingController(text: '$dollars.$rem');
      _noteCtrl = TextEditingController(text: existing.note);
    } else {
      _type = 'gasto';
      _category = categories.first;
      final now = DateTime.now();
      final baseMonth = widget.initialMonth ?? now;
      if (baseMonth.year == now.year && baseMonth.month == now.month) {
        _date = DateTime(now.year, now.month, now.day);
      } else {
        _date = DateTime(baseMonth.year, baseMonth.month, 1);
      }
      _amountCtrl = TextEditingController();
      _noteCtrl = TextEditingController();
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000, 1, 1),
      lastDate: DateTime(2100, 12, 31),
    );
    if (picked != null && mounted) {
      setState(() {
        _date = DateTime(picked.year, picked.month, picked.day);
      });
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid) return;

    final cents = parseCents(_amountCtrl.text);
    if (cents == null) return;

    setState(() {
      _saving = true;
    });

    try {
      final movement = Movement(
        id: widget.existing?.id,
        type: _type,
        cents: cents,
        category: _category,
        date: _date,
        note: _noteCtrl.text,
      );
      await widget.store.saveMovement(movement);
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo guardar: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = widget.store.getCategories();
    if (!categories.contains(_category)) {
      _category = categories.first;
    }

    final isEditing = widget.existing != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Editar movimiento' : 'Nuevo movimiento'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _type,
                decoration: const InputDecoration(
                  labelText: 'Tipo',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'gasto', child: Text('Gasto')),
                  DropdownMenuItem(value: 'ingreso', child: Text('Ingreso')),
                ],
                onChanged: _saving
                    ? null
                    : (val) {
                        if (val != null) {
                          setState(() => _type = val);
                        }
                      },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _amountCtrl,
                enabled: !_saving,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Cantidad (USD)',
                  hintText: 'Ej. 12.35 o 12,50',
                  border: OutlineInputBorder(),
                ),
                validator: (val) {
                  final parsed = parseCents(val ?? '');
                  if (parsed == null) {
                    return 'Ingresa un monto positivo hasta 2 decimales (sin miles).';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(
                  labelText: 'Categoría',
                  border: OutlineInputBorder(),
                ),
                items: categories
                    .map(
                      (c) => DropdownMenuItem(value: c, child: Text(c)),
                    )
                    .toList(),
                onChanged: _saving
                    ? null
                    : (val) {
                        if (val != null) {
                          setState(() => _category = val);
                        }
                      },
              ),
              const SizedBox(height: 12),
              ListTile(
                shape: RoundedRectangleBorder(
                  side: const BorderSide(color: Colors.grey),
                  borderRadius: BorderRadius.circular(4),
                ),
                title: const Text('Fecha'),
                subtitle: Text(shortDate(_date)),
                trailing: const Icon(Icons.calendar_today),
                onTap: _saving ? null : _pickDate,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _noteCtrl,
                enabled: !_saving,
                maxLength: 120,
                decoration: const InputDecoration(
                  labelText: 'Descripción (opcional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Guardando...' : 'Guardar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}