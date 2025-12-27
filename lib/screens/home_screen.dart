import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/transaction_provider.dart';
import '../models/transaction.dart';
import '../models/currency.dart';
import '../models/category.dart';
import 'transaction_form_screen.dart';
import 'savings_screen.dart';
import 'support_screen.dart';
import '../widgets/summary_card.dart';
import '../widgets/transaction_list_item.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/localization_service.dart';
import '../models/account.dart';
import 'debts_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isInit = true;
  String _selectedCurrency = 'USD';
  String? _selectedAccountId; // null means 'All accounts'

  @override
  void didChangeDependencies() {
    if (_isInit) {
      Provider.of<TransactionProvider>(context, listen: false).fetchAndSetData();
    }
    _isInit = false;
    super.didChangeDependencies();
  }

  @override
  Widget build(BuildContext context) {
    final transProvider = Provider.of<TransactionProvider>(context);
    final loc = Provider.of<LocalizationService>(context);
    final now = DateTime.now();
    final income = transProvider.getMonthlyIncome(now.month, now.year, _selectedCurrency, accountId: _selectedAccountId);
    final expense = transProvider.getMonthlyExpense(now.month, now.year, _selectedCurrency, accountId: _selectedAccountId);
    final transfers = transProvider.getMonthlyTransfers(now.month, now.year, _selectedCurrency, accountId: _selectedAccountId);
    final balance = income - expense - transfers;

    final filteredTransactions = _selectedAccountId == null 
        ? transProvider.transactions 
        : transProvider.transactions.where((t) => t.accountId == _selectedAccountId || t.destinationAccountId == _selectedAccountId).toList();

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 120.0,
            floating: false,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                loc.translate('app_title'),
                style: GoogleFonts.outfit(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              centerTitle: false,
              titlePadding: const EdgeInsetsDirectional.only(start: 16, bottom: 16),
            ),
            actions: [
              Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceVariant,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String?>(
                    value: _selectedAccountId,
                    hint: Text(loc.translate('all_accounts'), style: const TextStyle(fontSize: 12)),
                    items: [
                      DropdownMenuItem<String?>(
                        value: null,
                        child: Text(loc.translate('all_accounts'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                      ...transProvider.accounts.map((acc) => DropdownMenuItem<String?>(
                        value: acc.id,
                        child: Text(acc.name, style: const TextStyle(fontSize: 12)),
                      )),
                    ],
                    onChanged: (val) {
                      setState(() {
                        _selectedAccountId = val;
                      });
                    },
                  ),
                ),
              ),
              Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceVariant,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedCurrency,
                    items: Currency.common.map((c) => DropdownMenuItem(
                      value: c.code,
                      child: Text(c.code, style: const TextStyle(fontWeight: FontWeight.bold)),
                    )).toList(),
                    onChanged: (val) {
                      setState(() {
                        _selectedCurrency = val!;
                      });
                    },
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.savings_outlined),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SavingsScreen()),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.help_outline_rounded),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SupportScreen()),
                ),
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SummaryCard(
                    income: income,
                    expense: expense,
                    balance: balance,
                    currency: _selectedCurrency,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildActionCard(
                          context,
                          loc.translate('debts'),
                          Icons.handshake_outlined,
                          Colors.orange,
                          () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const DebtsScreen()),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  _buildAccountsSection(transProvider, loc),
                  const SizedBox(height: 32),
                  _buildSectionHeader(loc.translate('income_vs_expense'), ''),
                  const SizedBox(height: 16),
                  _buildAnalysisSection(transProvider, loc),
                  const SizedBox(height: 32),
                  _buildSectionHeader(loc.translate('movements'), loc.translate('all')),
                  const SizedBox(height: 16),
                  filteredTransactions.isEmpty
                      ? _buildEmptyState(loc)
                      : ListView.builder(
                          shrinkWrap: true,
                          padding: EdgeInsets.zero,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: filteredTransactions.length > 5 ? 5 : filteredTransactions.length,
                          itemBuilder: (ctx, i) => TransactionListItem(
                            transaction: filteredTransactions[i],
                          ),
                        ),
                  const SizedBox(height: 80),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const TransactionFormScreen()),
        ),
        label: Text(loc.translate('add_record')),
        icon: const Icon(Icons.add_rounded),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  Widget _buildAnalysisSection(TransactionProvider provider, LocalizationService loc) {
    final now = DateTime.now();
    final expenses = provider.transactions.where((t) => 
      t.type == TransactionType.expense && 
      t.date.month == now.month && 
      t.date.year == now.year
    ).toList();

    if (expenses.isEmpty) {
      return Container(
        height: 200,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        ),
        child: Center(child: Text(loc.translate('no_data'))),
      );
    }

    // Group expenses by category
    final Map<String, double> categoryTotals = {};
    for (var e in expenses) {
      categoryTotals[e.categoryId] = (categoryTotals[e.categoryId] ?? 0) + e.amount;
    }

    final List<PieChartSectionData> sections = [];
    int colorIdx = 0;
    final colors = [Colors.blue, Colors.red, Colors.green, Colors.orange, Colors.purple, Colors.teal];

    categoryTotals.forEach((catId, total) {
      final category = provider.categories.firstWhere((c) => c.id == catId, orElse: () => Category(name: 'Otro', type: TransactionType.expense, icon: 'help'));
      sections.add(PieChartSectionData(
        value: total,
        title: '',
        radius: 50,
        color: colors[colorIdx % colors.length],
        badgeWidget: Icon(_getIconData(category.icon), size: 16, color: Colors.white),
        badgePositionPercentageOffset: .98,
      ));
      colorIdx++;
    });

    return Container(
      height: 240,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: PieChart(
              PieChartData(
                sections: sections,
                centerSpaceRadius: 40,
                sectionsSpace: 4,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: categoryTotals.entries.map((entry) {
                final category = provider.categories.firstWhere((c) => c.id == entry.key, orElse: () => Category(name: 'Otro', type: TransactionType.expense, icon: 'help'));
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Container(width: 12, height: 12, decoration: BoxDecoration(
                        color: colors[categoryTotals.keys.toList().indexOf(entry.key) % colors.length],
                        shape: BoxShape.circle,
                      )),
                      const SizedBox(width: 8),
                      Expanded(child: Text(category.name, style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis)),
                    ],
                  ),
                );
              }).toList().take(5).toList(),
            ),
          ),
        ],
      ),
    );
  }

  IconData _getIconData(String iconName) {
    switch (iconName) {
      case 'work': return Icons.work;
      case 'card_giftcard': return Icons.card_giftcard;
      case 'trending_up': return Icons.trending_up;
      case 'restaurant': return Icons.restaurant;
      case 'directions_car': return Icons.directions_car;
      case 'home': return Icons.home;
      case 'medical_services': return Icons.medical_services;
      case 'movie': return Icons.movie;
      case 'shopping_bag': return Icons.shopping_bag;
      default: return Icons.category;
    }
  }

  Widget _buildActionCard(BuildContext context, String title, IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 12),
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: color,
                fontSize: 16,
              ),
            ),
            const Spacer(),
            Icon(Icons.chevron_right, color: color, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildAccountsSection(TransactionProvider provider, LocalizationService loc) {
    if (provider.accounts.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(loc.translate('my_accounts'), ''),
        const SizedBox(height: 12),
        SizedBox(
          height: 100,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: provider.accounts.length,
            padding: EdgeInsets.zero,
            itemBuilder: (context, index) {
              final acc = provider.accounts[index];
              return Container(
                width: 160,
                margin: const EdgeInsets.only(right: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          acc.type == AccountType.savings 
                              ? Icons.savings_rounded 
                              : (acc.type == AccountType.bank ? Icons.account_balance_rounded : Icons.payments_rounded),
                          size: 16,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            acc.name,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '${acc.currency} ${acc.balance.toStringAsFixed(2)}',
                      style: GoogleFonts.outfit(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title, String action) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            letterSpacing: -0.5,
          ),
        ),
        TextButton(
          onPressed: () {},
          child: Text(action),
        ),
      ],
    );
  }

  Widget _buildEmptyState(LocalizationService loc) {
    return Center(
      child: Column(
        children: [
          const SizedBox(height: 20),
          Icon(Icons.receipt_long_outlined, size: 64, color: Colors.grey.withOpacity(0.3)),
          const SizedBox(height: 16),
          Text(
            loc.translate('no_movements'),
            style: TextStyle(color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }
}
