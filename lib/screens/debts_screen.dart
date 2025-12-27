import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/transaction_provider.dart';
import '../models/debt.dart';
import '../services/localization_service.dart';
import 'debt_form_screen.dart';
import 'package:intl/intl.dart';

class DebtsScreen extends StatelessWidget {
  const DebtsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final transProvider = Provider.of<TransactionProvider>(context);
    final loc = Provider.of<LocalizationService>(context);

    final receivables = transProvider.debts.where((d) => d.type == DebtType.receivable).toList();
    final payables = transProvider.debts.where((d) => d.type == DebtType.payable).toList();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(loc.translate('debts')),
          bottom: TabBar(
            tabs: [
              Tab(text: loc.translate('receivables')),
              Tab(text: loc.translate('payables')),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildDebtList(context, receivables, loc),
            _buildDebtList(context, payables, loc),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const DebtFormScreen()),
          ),
          child: const Icon(Icons.add),
        ),
      ),
    );
  }

  Widget _buildDebtList(BuildContext context, List<Debt> debts, LocalizationService loc) {
    if (debts.isEmpty) {
      return Center(child: Text(loc.translate('no_data')));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: debts.length,
      itemBuilder: (ctx, i) {
        final debt = debts[i];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            title: Text(debt.contactName, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${loc.translate('due_date')}: ${DateFormat.yMd().format(debt.dueDate)}'),
                if (debt.note.isNotEmpty) Text(debt.note, style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic)),
              ],
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${debt.currency} ${debt.amount.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: debt.isPaid ? Colors.grey : (debt.type == DebtType.receivable ? Colors.green : Colors.red),
                    fontSize: 16,
                  ),
                ),
                Text(
                  debt.isPaid ? loc.translate('paid') : loc.translate('pending'),
                  style: TextStyle(
                    fontSize: 12,
                    color: debt.isPaid ? Colors.grey : Colors.orange,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            onTap: () => _showDebtActions(context, debt, loc),
          ),
        );
      },
    );
  }

  void _showDebtActions(BuildContext context, Debt debt, LocalizationService loc) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!debt.isPaid)
              ListTile(
                leading: const Icon(Icons.check_circle_outline, color: Colors.green),
                title: Text(loc.translate('mark_as_paid')),
                onTap: () {
                  Navigator.pop(ctx);
                  _showPaymentAccountDialog(context, debt, loc);
                },
              ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: const Text('Eliminar'),
              onTap: () {
                Provider.of<TransactionProvider>(context, listen: false).deleteDebt(debt.id!);
                Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showPaymentAccountDialog(BuildContext context, Debt debt, LocalizationService loc) {
    final transProvider = Provider.of<TransactionProvider>(context, listen: false);
    
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(loc.translate('select_pay_account')),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: transProvider.accounts.length,
            itemBuilder: (context, index) {
              final acc = transProvider.accounts[index];
              return ListTile(
                leading: const Icon(Icons.account_balance_wallet),
                title: Text(acc.name),
                subtitle: Text(acc.currency),
                onTap: () {
                  transProvider.payDebt(debt.id!, acc.id!);
                  Navigator.pop(ctx);
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
