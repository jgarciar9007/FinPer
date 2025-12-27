import 'category.dart';

enum RecurrenceInterval { none, daily, weekly, biweekly, monthly, yearly }

class Transaction {
  final String? id;
  final double amount;
  final String currency;
  final String categoryId;
  final String accountId;
  final String? destinationAccountId; // For transfers
  final TransactionType type;
  final DateTime date;
  final String note;
  final bool isRecurring;
  final RecurrenceInterval recurrenceInterval;

  Transaction({
    this.id,
    required this.amount,
    required this.currency,
    required this.categoryId,
    required this.accountId,
    this.destinationAccountId,
    required this.type,
    required this.date,
    this.note = '',
    this.isRecurring = false,
    this.recurrenceInterval = RecurrenceInterval.none,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'amount': amount,
      'currency': currency,
      'categoryId': categoryId,
      'accountId': accountId,
      'destinationAccountId': destinationAccountId,
      'type': type.index,
      'date': date.toIso8601String(),
      'note': note,
      'isRecurring': isRecurring ? 1 : 0,
      'recurrenceInterval': recurrenceInterval.index,
    };
  }

  factory Transaction.fromMap(Map<String, dynamic> map) {
    return Transaction(
      id: map['id'].toString(),
      amount: map['amount'],
      currency: map['currency'],
      categoryId: map['categoryId'],
      accountId: map['accountId'],
      destinationAccountId: map['destinationAccountId']?.toString(),
      type: TransactionType.values[map['type']],
      date: DateTime.parse(map['date']),
      note: map['note'] ?? '',
      isRecurring: map['isRecurring'] == 1,
      recurrenceInterval: RecurrenceInterval.values[map['recurrenceInterval']],
    );
  }
}
