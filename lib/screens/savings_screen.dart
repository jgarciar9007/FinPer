import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/transaction_provider.dart';
import '../models/account.dart';
import '../models/currency.dart';
import 'package:intl/intl.dart';
import '../services/localization_service.dart';

class SavingsScreen extends StatelessWidget {
  const SavingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final transProvider = Provider.of<TransactionProvider>(context);
    final loc = Provider.of<LocalizationService>(context);
    final savingsAccounts = transProvider.accounts.where((a) => a.type == AccountType.savings).toList();
    final otherAccounts = transProvider.accounts.where((a) => a.type != AccountType.savings).toList();

    return Scaffold(
      appBar: AppBar(title: Text(loc.translate('my_accounts'))),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          _buildSectionHeader(context, loc.translate('savings_accounts')),
          ...savingsAccounts.map((acc) => _buildAccountCard(context, acc, loc)),
          if (savingsAccounts.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(loc.translate('no_savings'))),
          
          const SizedBox(height: 24),
          _buildSectionHeader(context, loc.translate('bank_and_cash')),
          ...otherAccounts.map((acc) => _buildAccountCard(context, acc, loc)),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddAccountDialog(context, loc),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: Colors.grey),
      ),
    );
  }

  Widget _buildAccountCard(BuildContext context, Account account, LocalizationService loc) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primaryContainer.withOpacity(0.3),
            shape: BoxShape.circle,
          ),
          child: Icon(
            account.type == AccountType.savings ? Icons.savings_rounded : (account.type == AccountType.bank ? Icons.account_balance_rounded : Icons.payments_rounded),
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        title: Text(account.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        subtitle: Text(
          loc.translate(account.type.name).toUpperCase(),
          style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.secondary, fontWeight: FontWeight.w600),
        ),
        trailing: Text(
          NumberFormat.simpleCurrency(name: account.currency).format(account.balance),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),
    );
  }

  void _showAddAccountDialog(BuildContext context, LocalizationService loc) {
    final nameController = TextEditingController();
    AccountType selectedType = AccountType.cash;
    String selectedCurrency = 'USD';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(loc.translate('new_account')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameController, decoration: InputDecoration(labelText: loc.translate('name'))),
              const SizedBox(height: 16),
              DropdownButtonFormField<AccountType>(
                value: selectedType,
                decoration: InputDecoration(labelText: loc.translate('account_type')),
                items: AccountType.values.map((t) => DropdownMenuItem(value: t, child: Text(loc.translate(t.name).toUpperCase()))).toList(),
                onChanged: (val) => setState(() => selectedType = val!),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: selectedCurrency,
                decoration: InputDecoration(labelText: loc.translate('currency')),
                items: Currency.common.map((c) => DropdownMenuItem(value: c.code, child: Text(c.code))).toList(),
                onChanged: (val) => setState(() => selectedCurrency = val!),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(loc.translate('cancel'))),
            TextButton(
              onPressed: () {
                if (nameController.text.isNotEmpty) {
                  Provider.of<TransactionProvider>(context, listen: false).addAccount(Account(
                    name: nameController.text,
                    type: selectedType,
                    currency: selectedCurrency,
                  ));
                  Navigator.pop(ctx);
                }
              },
              child: Text(loc.translate('save')),
            ),
          ],
        ),
      ),
    );
  }
}
