import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/transaction_provider.dart';
import '../models/transaction.dart';
import '../models/category.dart';
import '../models/currency.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/localization_service.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String _selectedCurrency = 'USD';
  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<TransactionProvider>(context);
    final loc = Provider.of<LocalizationService>(context);
    final income = provider.getMonthlyIncome(_selectedMonth, _selectedYear, _selectedCurrency);
    final expense = provider.getMonthlyExpense(_selectedMonth, _selectedYear, _selectedCurrency);
    final transfers = provider.getMonthlyTransfers(_selectedMonth, _selectedYear, _selectedCurrency);
    final totalExpenseForReport = expense + transfers;

    return Scaffold(
      appBar: AppBar(
        title: Text(loc.translate('reports')),
        actions: [
          DropdownButton<String>(
            value: _selectedCurrency,
            underline: const SizedBox(),
            items: Currency.common.map((c) => DropdownMenuItem(value: c.code, child: Text(c.code))).toList(),
            onChanged: (val) => setState(() => _selectedCurrency = val!),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildPeriodSelector(loc),
          const SizedBox(height: 24),
          _buildOverviewCard(income, totalExpenseForReport, loc),
          const SizedBox(height: 24),
          Text(
            loc.translate('income_vs_expense'),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          _buildGeneralComparison(income, totalExpenseForReport, loc),
          const SizedBox(height: 24),
          Text(
            loc.translate('category_expenses'),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          _buildCategoryChart(provider, loc),
          const SizedBox(height: 24),
          _buildBalanceReport(provider, loc),
        ],
      ),
    );
  }

  Widget _buildPeriodSelector(LocalizationService loc) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left),
          onPressed: () {
            setState(() {
              if (_selectedMonth == 1) {
                _selectedMonth = 12;
                _selectedYear--;
              } else {
                _selectedMonth--;
              }
            });
          },
        ),
        Text(
          '${_getMonthName(_selectedMonth, loc)} $_selectedYear',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        IconButton(
          icon: const Icon(Icons.chevron_right),
          onPressed: () {
            setState(() {
              if (_selectedMonth == 12) {
                _selectedMonth = 1;
                _selectedYear++;
              } else {
                _selectedMonth++;
              }
            });
          },
        ),
      ],
    );
  }

  Widget _buildOverviewCard(double income, double expense, LocalizationService loc) {
    return Card(
      elevation: 0,
      color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.3),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildOverviewItem(loc.translate('income'), income, Colors.green),
                _buildOverviewItem(loc.translate('expenses'), expense, Colors.red),
              ],
            ),
            const Divider(height: 32),
            Text(
              '${loc.translate('net_balance')}: ${_selectedCurrency} ${(income - expense).toStringAsFixed(2)}',
              style: GoogleFonts.outfit(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: (income - expense) >= 0 ? Colors.green : Colors.red,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGeneralComparison(double income, double expense, LocalizationService loc) {
    final maxVal = (income > expense ? income : expense) * 1.2;
    return Container(
      height: 200,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: maxVal == 0 ? 100 : maxVal,
          barTouchData: BarTouchData(enabled: false),
          titlesData: FlTitlesData(
            show: true,
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  switch (value.toInt()) {
                    case 0: return Text(loc.translate('income'));
                    case 1: return Text(loc.translate('expenses'));
                    default: return const Text('');
                  }
                },
              ),
            ),
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          barGroups: [
            BarChartGroupData(
              x: 0,
              barRods: [
                BarChartRodData(
                  toY: income,
                  color: Colors.green,
                  width: 40,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                ),
              ],
            ),
            BarChartGroupData(
              x: 1,
              barRods: [
                BarChartRodData(
                  toY: expense,
                  color: Colors.red,
                  width: 40,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewItem(String label, double amount, Color color) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.grey)),
        const SizedBox(height: 8),
        Text(
          '${_selectedCurrency} ${amount.toStringAsFixed(2)}',
          style: GoogleFonts.outfit(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryChart(TransactionProvider provider, LocalizationService loc) {
    final expenses = provider.transactions.where((t) => 
      (t.type == TransactionType.expense || t.type == TransactionType.transfer) && 
      t.date.month == _selectedMonth && 
      t.date.year == _selectedYear
    ).toList();

    if (expenses.isEmpty) {
      return SizedBox(
        height: 200,
        child: Center(child: Text(loc.translate('no_data'))),
      );
    }

    final Map<String, double> categoryTotals = {};
    for (var e in expenses) {
      categoryTotals[e.categoryId] = (categoryTotals[e.categoryId] ?? 0) + e.amount;
    }

    final List<PieChartSectionData> sections = [];
    int colorIdx = 0;
    final colors = [Colors.blue, Colors.red, Colors.green, Colors.orange, Colors.purple, Colors.teal];

    categoryTotals.forEach((catId, total) {
      final category = provider.categories.firstWhere((c) => c.id == catId, orElse: () => Category(name: 'Otro', type: TransactionType.expense, icon: 'help'));
      String catName = category.name;
      // Localize category names for default ones
      if (catName == 'Transferencia') catName = loc.translate('transfers');
      if (catName == 'Comida') catName = loc.translate('Comida'); // I should add these to loc service if I want full coverage
      
      sections.add(PieChartSectionData(
        value: total,
        title: '${(total / expenses.fold(0.0, (sum, e) => sum + e.amount) * 100).toStringAsFixed(0)}%',
        radius: 60,
        color: colors[colorIdx % colors.length],
        titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
        badgeWidget: Text(catName, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
        badgePositionPercentageOffset: 1.3,
      ));
      colorIdx++;
    });

    return SizedBox(
      height: 200,
      child: PieChart(
        PieChartData(
          sections: sections,
          centerSpaceRadius: 40,
          sectionsSpace: 2,
        ),
      ),
    );
  }

  Widget _buildBalanceReport(TransactionProvider provider, LocalizationService loc) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          loc.translate('accounts_status'),
          style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        ...provider.accounts.map((acc) {
          return ListTile(
            leading: const CircleAvatar(child: Icon(Icons.account_balance_wallet)),
            title: Text(acc.name),
            subtitle: Text(loc.translate(acc.type.name).toUpperCase()),
            trailing: Text(
              '${acc.currency} ${acc.balance.toStringAsFixed(2)}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          );
        }).toList(),
      ],
    );
  }

  String _getMonthName(int month, LocalizationService loc) {
    if (loc.currentLocale == 'en') {
      return [
        'January', 'February', 'March', 'April', 'May', 'June',
        'July', 'August', 'September', 'October', 'November', 'December'
      ][month - 1];
    }
    return [
      'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
      'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre'
    ][month - 1];
  }
}
