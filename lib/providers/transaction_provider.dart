import 'package:flutter/foundation.dart' hide Category;
import '../models/transaction.dart';
import '../models/category.dart';
import '../models/account.dart';
import '../models/debt.dart';
import '../data/database_helper.dart';
import '../services/currency_service.dart';
import 'package:intl/intl.dart';

class TransactionProvider with ChangeNotifier {
  List<Transaction> _transactions = [];
  List<Category> _categories = [];
  List<Account> _accounts = [];
  List<Debt> _debts = [];
  final DatabaseHelper _dbHelper = DatabaseHelper();
  final CurrencyService _currencyService = CurrencyService();

  List<Transaction> get transactions => [..._transactions];
  List<Category> get categories => [..._categories];
  List<Account> get accounts => [..._accounts];
  List<Debt> get debts => [..._debts];

  Future<void> fetchAndSetData() async {
    final transData = await _dbHelper.queryAll('transactions');
    _transactions = transData.map((item) => Transaction.fromMap(item)).toList();

    final catData = await _dbHelper.queryAll('categories');
    _categories = catData.map((item) => Category.fromMap(item)).toList();

    final accData = await _dbHelper.queryAll('accounts');
    _accounts = accData.map((item) => Account.fromMap(item)).toList();

    final debtData = await _dbHelper.queryAll('debts');
    _debts = debtData.map((item) => Debt.fromMap(item)).toList();

    await _processRecurringTransactions();

    notifyListeners();
  }

  Future<void> _processRecurringTransactions() async {
    final now = DateTime.now();
    List<Transaction> pendingRecurrences = [];

    for (var transaction in _transactions.where((t) => t.isRecurring)) {
      DateTime nextDate = _calculateNextOccurrence(transaction.date, transaction.recurrenceInterval);
      
      while (nextDate.isBefore(now) || nextDate.isAtSameMomentAs(now)) {
        // Check if this recurrence already exists (avoid duplicates if app restarts)
        bool alreadyExists = _transactions.any((t) => 
          t.categoryId == transaction.categoryId && 
          t.amount == transaction.amount && 
          t.date.year == nextDate.year &&
          t.date.month == nextDate.month &&
          t.date.day == nextDate.day
        );

        if (!alreadyExists) {
          final newTrans = Transaction(
            amount: transaction.amount,
            currency: transaction.currency,
            categoryId: transaction.categoryId,
            accountId: transaction.accountId,
            type: transaction.type,
            date: nextDate,
            note: 'Recurrencia de: ${transaction.note}',
            isRecurring: false, // Individual instances are not marked as recurring templates
          );
          pendingRecurrences.add(newTrans);
        }
        nextDate = _calculateNextOccurrence(nextDate, transaction.recurrenceInterval);
      }
    }

    for (var trans in pendingRecurrences) {
      await addTransaction(trans);
    }
  }

  DateTime _calculateNextOccurrence(DateTime current, RecurrenceInterval interval) {
    switch (interval) {
      case RecurrenceInterval.daily:
        return current.add(const Duration(days: 1));
      case RecurrenceInterval.weekly:
        return current.add(const Duration(days: 7));
      case RecurrenceInterval.biweekly:
        return current.add(const Duration(days: 14));
      case RecurrenceInterval.monthly:
        return DateTime(current.year, current.month + 1, current.day);
      case RecurrenceInterval.yearly:
        return DateTime(current.year + 1, current.month, current.day);
      case RecurrenceInterval.none:
      default:
        return current;
    }
  }

  Future<void> addTransaction(Transaction transaction) async {
    final id = await _dbHelper.insert('transactions', transaction.toMap());
    final newTransaction = Transaction(
      id: id.toString(),
      amount: transaction.amount,
      currency: transaction.currency,
      categoryId: transaction.categoryId,
      accountId: transaction.accountId,
      destinationAccountId: transaction.destinationAccountId,
      type: transaction.type,
      date: transaction.date,
      note: transaction.note,
      isRecurring: transaction.isRecurring,
      recurrenceInterval: transaction.recurrenceInterval,
    );
    _transactions.insert(0, newTransaction);
    await _updateAccountBalance(transaction, isAddition: true);
    notifyListeners();
  }

  Future<void> deleteTransaction(String id) async {
    final index = _transactions.indexWhere((t) => t.id == id);
    if (index != -1) {
      final transaction = _transactions[index];
      await _dbHelper.delete('transactions', int.parse(id));
      _transactions.removeAt(index);
      await _updateAccountBalance(transaction, isAddition: false);
      notifyListeners();
    }
  }

  Future<void> updateTransaction(Transaction updatedTransaction) async {
    final index = _transactions.indexWhere((t) => t.id == updatedTransaction.id);
    if (index != -1) {
      final oldTransaction = _transactions[index];
      
      // Reverse old transaction impact
      await _updateAccountBalance(oldTransaction, isAddition: false);
      
      // Update database
      await _dbHelper.update('transactions', updatedTransaction.toMap(), int.parse(updatedTransaction.id!));
      
      // Update local state
      _transactions[index] = updatedTransaction;
      
      // Apply new transaction impact
      await _updateAccountBalance(updatedTransaction, isAddition: true);
      
      notifyListeners();
    }
  }

  Future<void> _updateAccountBalance(Transaction transaction, {required bool isAddition}) async {
    final accountIndex = _accounts.indexWhere((acc) => acc.id == transaction.accountId);
    if (accountIndex == -1) return;

    final account = _accounts[accountIndex];
    double amountInAccountCurrency = transaction.amount;
    
    if (transaction.currency != account.currency) {
      amountInAccountCurrency = _currencyService.convert(
        transaction.amount, 
        transaction.currency, 
        account.currency
      );
    }

    double newBalance = account.balance;
    bool isIncome = transaction.type == TransactionType.income;
    bool isExpense = transaction.type == TransactionType.expense;
    bool isTransfer = transaction.type == TransactionType.transfer;

    if (isAddition) {
      if (isIncome) {
        newBalance += amountInAccountCurrency;
      } else if (isExpense || isTransfer) {
        newBalance -= amountInAccountCurrency;
      }
    } else {
      // Reversing
      if (isIncome) {
        newBalance -= amountInAccountCurrency;
      } else if (isExpense || isTransfer) {
        newBalance += amountInAccountCurrency;
      }
    }
    
    final updatedAccount = Account(
      id: account.id,
      name: account.name,
      type: account.type,
      currency: account.currency,
      balance: newBalance,
    );
    
    await _dbHelper.update('accounts', updatedAccount.toMap(), int.parse(account.id!));
    _accounts[accountIndex] = updatedAccount;

    // Handle transfer destination account
    if (transaction.type == TransactionType.transfer && transaction.destinationAccountId != null) {
      final destAccountIndex = _accounts.indexWhere((acc) => acc.id == transaction.destinationAccountId);
      if (destAccountIndex != -1) {
        final destAccount = _accounts[destAccountIndex];
        double amountInDestCurrency = transaction.amount;
        
        if (transaction.currency != destAccount.currency) {
          amountInDestCurrency = _currencyService.convert(
            transaction.amount, 
            transaction.currency, 
            destAccount.currency
          );
        }

        double newDestBalance = destAccount.balance;
        // If isAddition is true (adding a transfer), the destination account GETS the money
        // If isAddition is false (deleting/reversing a transfer), the destination account LOSES the money
        if (isAddition) {
          newDestBalance += amountInDestCurrency;
        } else {
          newDestBalance -= amountInDestCurrency;
        }

        final updatedDestAccount = Account(
          id: destAccount.id,
          name: destAccount.name,
          type: destAccount.type,
          currency: destAccount.currency,
          balance: newDestBalance,
        );

        await _dbHelper.update('accounts', updatedDestAccount.toMap(), int.parse(destAccount.id!));
        _accounts[destAccountIndex] = updatedDestAccount;
      }
    }
  }

  Future<void> addCategory(Category category) async {
    final id = await _dbHelper.insert('categories', category.toMap());
    final newCategory = Category(
      id: id.toString(),
      name: category.name,
      type: category.type,
      icon: category.icon,
    );
    _categories.add(newCategory);
    notifyListeners();
  }

  Future<void> addAccount(Account account) async {
    final id = await _dbHelper.insert('accounts', account.toMap());
    final newAccount = Account(
      id: id.toString(),
      name: account.name,
      type: account.type,
      currency: account.currency,
      balance: account.balance,
    );
    _accounts.add(newAccount);
    notifyListeners();
  }

  double getMonthlyIncome(int month, int year, String currency, {String? accountId}) {
    return _transactions
        .where((t) => t.type == TransactionType.income && 
                      t.date.month == month && 
                      t.date.year == year &&
                      (accountId == null || t.accountId == accountId))
        .fold(0.0, (sum, t) {
          double amount = t.amount;
          if (t.currency != currency) {
            amount = _currencyService.convert(t.amount, t.currency, currency);
          }
          return sum + amount;
        });
  }

  double getMonthlyExpense(int month, int year, String currency, {String? accountId}) {
    return _transactions
        .where((t) => t.type == TransactionType.expense && 
                      t.date.month == month && 
                      t.date.year == year &&
                      (accountId == null || t.accountId == accountId))
        .fold(0.0, (sum, t) {
          double amount = t.amount;
          if (t.currency != currency) {
            amount = _currencyService.convert(t.amount, t.currency, currency);
          }
          return sum + amount;
        });
  }

  double getMonthlyTransfers(int month, int year, String currency, {String? accountId}) {
    return _transactions
        .where((t) => t.type == TransactionType.transfer && 
                      t.date.month == month && 
                      t.date.year == year &&
                      (accountId == null || t.accountId == accountId))
        .fold(0.0, (sum, t) {
          double amount = t.amount;
          if (t.currency != currency) {
            amount = _currencyService.convert(t.amount, t.currency, currency);
          }
          return sum + amount;
        });
  }

  // Debt Management
  Future<void> addDebt(Debt debt) async {
    final id = await _dbHelper.insert('debts', debt.toMap());
    final newDebt = Debt(
      id: id.toString(),
      contactName: debt.contactName,
      amount: debt.amount,
      currency: debt.currency,
      type: debt.type,
      dueDate: debt.dueDate,
      isPaid: debt.isPaid,
      note: debt.note,
      createdAt: debt.createdAt,
    );
    _debts.insert(0, newDebt);
    notifyListeners();
  }

  Future<void> deleteDebt(String id) async {
    await _dbHelper.delete('debts', int.parse(id));
    _debts.removeWhere((d) => d.id == id);
    notifyListeners();
  }

  Future<void> payDebt(String debtId, String accountId) async {
    final debtIndex = _debts.indexWhere((d) => d.id == debtId);
    if (debtIndex != -1) {
      final debt = _debts[debtIndex];
      if (debt.isPaid) return;

      // Update debt status
      final updatedDebt = Debt(
        id: debt.id,
        contactName: debt.contactName,
        amount: debt.amount,
        currency: debt.currency,
        type: debt.type,
        dueDate: debt.dueDate,
        isPaid: true,
        note: debt.note,
        createdAt: debt.createdAt,
      );
      await _dbHelper.update('debts', updatedDebt.toMap(), int.parse(debtId));
      _debts[debtIndex] = updatedDebt;

      // Create a transaction
      final category = _categories.firstWhere(
        (c) => c.type == (debt.type == DebtType.receivable ? TransactionType.income : TransactionType.expense),
        orElse: () => _categories.first,
      );

      final transaction = Transaction(
        amount: debt.amount,
        currency: debt.currency,
        categoryId: category.id ?? '1',
        accountId: accountId,
        type: debt.type == DebtType.receivable ? TransactionType.income : TransactionType.expense,
        date: DateTime.now(),
        note: 'Pago de deuda: ${debt.contactName}',
      );
      await addTransaction(transaction);

      notifyListeners();
    }
  }
}
