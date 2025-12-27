import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/transaction_provider.dart';
import '../models/transaction.dart';
import '../models/category.dart';
import '../models/account.dart';
import '../models/currency.dart';
import '../services/localization_service.dart';

class TransactionFormScreen extends StatefulWidget {
  final Transaction? transaction;
  const TransactionFormScreen({super.key, this.transaction});

  @override
  State<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends State<TransactionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late double _amount;
  late String _currency;
  late String? _categoryId;
  late String? _accountId;
  late String? _destinationAccountId;
  late TransactionType _type;
  late DateTime _date;
  late String _note;
  late bool _isRecurring;
  late RecurrenceInterval _recurrence;

  @override
  void initState() {
    super.initState();
    _amount = widget.transaction?.amount ?? 0.0;
    _currency = widget.transaction?.currency ?? 'USD';
    _categoryId = widget.transaction?.categoryId;
    _accountId = widget.transaction?.accountId;
    _destinationAccountId = widget.transaction?.destinationAccountId;
    _type = widget.transaction?.type ?? TransactionType.expense;
    _date = widget.transaction?.date ?? DateTime.now();
    _note = widget.transaction?.note ?? '';
    _isRecurring = widget.transaction?.isRecurring ?? false;
    _recurrence = widget.transaction?.recurrenceInterval ?? RecurrenceInterval.none;
  }

  @override
  Widget build(BuildContext context) {
    final transProvider = Provider.of<TransactionProvider>(context);
    final loc = Provider.of<LocalizationService>(context);
    final filteredCategories = transProvider.categories.where((c) => c.type == _type).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.transaction != null 
            ? loc.translate('edit_record') 
            : (_type == TransactionType.income 
                ? loc.translate('new_income') 
                : (_type == TransactionType.expense ? loc.translate('new_expense') : loc.translate('new_transfer')))),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            SegmentedButton<TransactionType>(
              segments: [
                ButtonSegment(value: TransactionType.income, label: Text(loc.translate('income')), icon: const Icon(Icons.add)),
                ButtonSegment(value: TransactionType.expense, label: Text(loc.translate('expenses')), icon: const Icon(Icons.remove)),
                ButtonSegment(value: TransactionType.transfer, label: Text(loc.translate('transfers')), icon: const Icon(Icons.swap_horiz)),
              ],
              selected: {_type},
              onSelectionChanged: (Set<TransactionType> newSelection) {
                setState(() {
                  _type = newSelection.first;
                  if (_type == TransactionType.transfer) {
                    final transferCat = transProvider.categories.firstWhere(
                      (c) => c.type == TransactionType.transfer,
                      orElse: () => transProvider.categories.first,
                    );
                    _categoryId = transferCat.id;
                  } else {
                    _categoryId = null;
                  }
                });
              },
            ),
            TextFormField(
              initialValue: _amount > 0 ? _amount.toString() : '',
              decoration: InputDecoration(
                labelText: loc.translate('amount'),
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.attach_money),
              ),
              keyboardType: TextInputType.number,
              onSaved: (val) => _amount = double.parse(val!),
              validator: (val) => (val == null || double.tryParse(val) == null) ? loc.translate('invalid_amount') : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _currency,
              decoration: InputDecoration(labelText: loc.translate('currency'), border: const OutlineInputBorder()),
              items: Currency.common.map((c) => DropdownMenuItem(value: c.code, child: Text('${c.code} - ${c.name}'))).toList(),
              onChanged: (val) => setState(() => _currency = val!),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _accountId,
              decoration: InputDecoration(labelText: loc.translate('account_source'), border: const OutlineInputBorder()),
              items: transProvider.accounts.map((a) => DropdownMenuItem(value: a.id, child: Text(a.name))).toList(),
              onChanged: (val) => setState(() => _accountId = val),
              validator: (val) => val == null ? loc.translate('select_account') : null,
            ),
            if (_type == TransactionType.transfer) ...[
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _destinationAccountId,
                decoration: InputDecoration(labelText: loc.translate('account_dest'), border: const OutlineInputBorder()),
                items: transProvider.accounts
                    .where((a) => a.id != _accountId)
                    .map((a) => DropdownMenuItem(value: a.id, child: Text(a.name)))
                    .toList(),
                onChanged: (val) => setState(() => _destinationAccountId = val),
                validator: (val) => val == null ? loc.translate('select_dest_account') : null,
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _categoryId,
                    decoration: const InputDecoration(labelText: 'Categoría', border: OutlineInputBorder()),
                    items: filteredCategories.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name))).toList(),
                    onChanged: (val) => setState(() => _categoryId = val!),
                    validator: (val) => val == null ? 'Seleccione una categoría' : null,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: () => _showAddCategoryDialog(context),
                )
              ],
            ),
            const SizedBox(height: 16),
            ListTile(
              title: const Text('Fecha'),
              subtitle: Text('${_date.day}/${_date.month}/${_date.year}'),
              trailing: const Icon(Icons.calendar_today),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2101),
                );
                if (picked != null) setState(() => _date = picked);
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              initialValue: _note,
              decoration: const InputDecoration(labelText: 'Nota (Opcional)', border: OutlineInputBorder()),
              onSaved: (val) => _note = val ?? '',
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Repetitivo'),
              value: _isRecurring,
              onChanged: (val) => setState(() => _isRecurring = val),
            ),
            if (_isRecurring)
              DropdownButtonFormField<RecurrenceInterval>(
                value: _recurrence == RecurrenceInterval.none ? RecurrenceInterval.monthly : _recurrence,
                decoration: const InputDecoration(labelText: 'Intervalo', border: OutlineInputBorder()),
                items: RecurrenceInterval.values
                    .where((r) => r != RecurrenceInterval.none)
                    .map((r) => DropdownMenuItem(value: r, child: Text(r.name))).toList(),
                onChanged: (val) => setState(() => _recurrence = val!),
              ),
            const SizedBox(height: 32),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 56),
                backgroundColor: Theme.of(context).colorScheme.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 0,
              ),
              onPressed: () {
                if (_formKey.currentState!.validate()) {
                  _formKey.currentState!.save();
                  final trans = Transaction(
                    id: widget.transaction?.id,
                    amount: _amount,
                    currency: _currency,
                    categoryId: _categoryId!,
                    accountId: _accountId!,
                    destinationAccountId: _destinationAccountId,
                    type: _type,
                    date: _date,
                    note: _note,
                    isRecurring: _isRecurring,
                    recurrenceInterval: _recurrence,
                  );

                  if (widget.transaction != null) {
                    Provider.of<TransactionProvider>(context, listen: false).updateTransaction(trans);
                  } else {
                    Provider.of<TransactionProvider>(context, listen: false).addTransaction(trans);
                  }
                  Navigator.of(context).pop();
                }
              },
              child: Text(widget.transaction != null 
                  ? loc.translate('update') 
                  : loc.translate('save'), 
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddCategoryDialog(BuildContext context) {
    final nameController = TextEditingController();
    String selectedIcon = 'shopping_bag';
    final icons = {
      'work': Icons.work,
      'card_giftcard': Icons.card_giftcard,
      'trending_up': Icons.trending_up,
      'restaurant': Icons.restaurant,
      'directions_car': Icons.directions_car,
      'home': Icons.home,
      'medical_services': Icons.medical_services,
      'movie': Icons.movie,
      'shopping_bag': Icons.shopping_bag,
    };

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Nueva Categoría'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Nombre')),
              const SizedBox(height: 16),
              const Text('Icono', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: icons.entries
                    .map((e) => IconButton(
                          icon: Icon(e.value,
                              color: selectedIcon == e.key
                                  ? Theme.of(context).colorScheme.primary
                                  : Colors.grey),
                          onPressed: () => setState(() => selectedIcon = e.key),
                        ))
                    .toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancelar')),
            TextButton(
              onPressed: () {
                if (nameController.text.isNotEmpty) {
                  Provider.of<TransactionProvider>(context, listen: false)
                      .addCategory(Category(
                    name: nameController.text,
                    type: _type,
                    icon: selectedIcon,
                  ));
                  Navigator.pop(ctx);
                }
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }
}
