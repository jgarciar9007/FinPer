import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/transaction_provider.dart';
import '../models/debt.dart';
import '../models/currency.dart';
import '../services/localization_service.dart';

class DebtFormScreen extends StatefulWidget {
  final Debt? debt;
  const DebtFormScreen({super.key, this.debt});

  @override
  State<DebtFormScreen> createState() => _DebtFormScreenState();
}

class _DebtFormScreenState extends State<DebtFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late String _contactName;
  late double _amount;
  late String _selectedCurrency;
  late DebtType _type;
  late DateTime _dueDate;
  late String _note;

  @override
  void initState() {
    super.initState();
    _contactName = widget.debt?.contactName ?? '';
    _amount = widget.debt?.amount ?? 0;
    _selectedCurrency = widget.debt?.currency ?? 'USD';
    _type = widget.debt?.type ?? DebtType.receivable;
    _dueDate = widget.debt?.dueDate ?? DateTime.now().add(const Duration(days: 7));
    _note = widget.debt?.note ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final loc = Provider.of<LocalizationService>(context);
    final transProvider = Provider.of<TransactionProvider>(context, listen: false);

    return Scaffold(
      appBar: AppBar(title: Text(loc.translate('new_debt'))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<DebtType>(
                segments: [
                  ButtonSegment(value: DebtType.receivable, label: Text(loc.translate('receivables'))),
                  ButtonSegment(value: DebtType.payable, label: Text(loc.translate('payables'))),
                ],
                selected: {_type},
                onSelectionChanged: (set) => setState(() => _type = set.first),
              ),
              const SizedBox(height: 24),
              TextFormField(
                initialValue: _contactName,
                decoration: InputDecoration(
                  labelText: loc.translate('contact_name'),
                  prefixIcon: const Icon(Icons.person_outline),
                ),
                onSaved: (val) => _contactName = val ?? '',
                validator: (val) => val == null || val.isEmpty ? 'Escriba un nombre' : null,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      initialValue: _amount == 0 ? '' : _amount.toString(),
                      decoration: InputDecoration(
                        labelText: loc.translate('amount'),
                        prefixIcon: const Icon(Icons.attach_money),
                      ),
                      keyboardType: TextInputType.number,
                      onSaved: (val) => _amount = double.tryParse(val ?? '0') ?? 0,
                      validator: (val) => double.tryParse(val ?? '') == null ? loc.translate('invalid_amount') : null,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _selectedCurrency,
                      items: Currency.common.map((c) => DropdownMenuItem(value: c.code, child: Text(c.code))).toList(),
                      onChanged: (val) => setState(() => _selectedCurrency = val!),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(loc.translate('due_date')),
                subtitle: Text('${_dueDate.day}/${_dueDate.month}/${_dueDate.year}'),
                trailing: const Icon(Icons.calendar_today),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _dueDate,
                    firstDate: DateTime.now().subtract(const Duration(days: 365)),
                    lastDate: DateTime.now().add(const Duration(days: 3650)),
                  );
                  if (picked != null) setState(() => _dueDate = picked);
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                initialValue: _note,
                decoration: InputDecoration(
                  labelText: loc.translate('note'),
                  prefixIcon: const Icon(Icons.notes),
                ),
                maxLines: 3,
                onSaved: (val) => _note = val ?? '',
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () {
                  if (_formKey.currentState!.validate()) {
                    _formKey.currentState!.save();
                    transProvider.addDebt(Debt(
                      contactName: _contactName,
                      amount: _amount,
                      currency: _selectedCurrency,
                      type: _type,
                      dueDate: _dueDate,
                      note: _note,
                      createdAt: DateTime.now(),
                    ));
                    Navigator.pop(context);
                  }
                },
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.all(16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: Text(loc.translate('save')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
