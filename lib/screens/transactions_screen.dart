import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/transaction_provider.dart';
import '../models/transaction.dart';
import '../models/category.dart';
import '../widgets/transaction_list_item.dart';
import 'transaction_form_screen.dart';
import 'package:intl/intl.dart';
import '../services/localization_service.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  String _searchQuery = '';
  TransactionType? _filterType;
  DateTime? _selectedMonth = DateTime.now();
  RangeValues _amountRange = const RangeValues(0, 5000000);
  bool _showFilters = false;

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<TransactionProvider>(context);
    final loc = Provider.of<LocalizationService>(context);
    final filteredTransactions = provider.transactions.where((t) {
      final matchesSearch = t.note.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesType = _filterType == null || t.type == _filterType;
      final matchesMonth = _selectedMonth == null || (t.date.month == _selectedMonth!.month && t.date.year == _selectedMonth!.year);
      final matchesAmount = t.amount >= _amountRange.start && t.amount <= _amountRange.end;
      return matchesSearch && matchesType && matchesMonth && matchesAmount;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(loc.translate('movements')),
        actions: [
          IconButton(
            icon: Icon(_showFilters ? Icons.filter_list_off : Icons.filter_list),
            onPressed: () => setState(() => _showFilters = !_showFilters),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_showFilters) _buildFilters(context, loc),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: TextField(
              decoration: InputDecoration(
                hintText: loc.translate('search_hint'),
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
              ),
              onChanged: (val) => setState(() => _searchQuery = val),
            ),
          ),
          Expanded(
            child: filteredTransactions.isEmpty
                ? _buildEmptyState(loc)
                : ListView.builder(
                    itemCount: filteredTransactions.length,
                    itemBuilder: (context, index) {
                      final trans = filteredTransactions[index];
                      return Dismissible(
                        key: Key(trans.id!),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          color: Colors.red,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        onDismissed: (_) {
                          provider.deleteTransaction(trans.id!);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(loc.translate('delete_msg'))),
                          );
                        },
                        child: TransactionListItem(
                          transaction: trans,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => TransactionFormScreen(transaction: trans),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters(BuildContext context, LocalizationService loc) {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.3),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: ListTile(
                  title: Text(loc.translate('filter_month')),
                  subtitle: Text(_selectedMonth == null ? loc.translate('all') : DateFormat('MMMM yyyy').format(_selectedMonth!)),
                  trailing: _selectedMonth != null ? IconButton(
                    icon: const Icon(Icons.clear, size: 18),
                    onPressed: () => setState(() => _selectedMonth = null),
                  ) : null,
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _selectedMonth ?? DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2101),
                    );
                    if (picked != null) setState(() => _selectedMonth = picked);
                  },
                ),
              ),
              Expanded(
                child: DropdownButton<TransactionType?>(
                  value: _filterType,
                  hint: Text(loc.translate('filter_type')),
                  isExpanded: true,
                  items: [
                    DropdownMenuItem(value: null, child: Text(loc.translate('all'))),
                    DropdownMenuItem(value: TransactionType.income, child: Text(loc.translate('income'))),
                    DropdownMenuItem(value: TransactionType.expense, child: Text(loc.translate('expenses'))),
                    DropdownMenuItem(value: TransactionType.transfer, child: Text(loc.translate('transfers'))),
                  ],
                  onChanged: (val) => setState(() => _filterType = val),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(loc.translate('filter_amount'), style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
          RangeSlider(
            values: _amountRange,
            min: 0,
            max: 5000000,
            divisions: 50,
            labels: RangeLabels(
              _amountRange.start.round().toString(),
              _amountRange.end.round().toString(),
            ),
            onChanged: (values) => setState(() => _amountRange = values),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(LocalizationService loc) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, size: 64, color: Colors.grey.withOpacity(0.5)),
          const SizedBox(height: 16),
          Text(loc.translate('no_movements')),
        ],
      ),
    );
  }
}
