enum DebtType { receivable, payable }

class Debt {
  final String? id;
  final String contactName;
  final double amount;
  final String currency;
  final DebtType type;
  final DateTime dueDate;
  final bool isPaid;
  final String note;
  final DateTime createdAt;

  Debt({
    this.id,
    required this.contactName,
    required this.amount,
    required this.currency,
    required this.type,
    required this.dueDate,
    this.isPaid = false,
    this.note = '',
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'contactName': contactName,
      'amount': amount,
      'currency': currency,
      'type': type.index,
      'dueDate': dueDate.toIso8601String(),
      'isPaid': isPaid ? 1 : 0,
      'note': note,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory Debt.fromMap(Map<String, dynamic> map) {
    return Debt(
      id: map['id'].toString(),
      contactName: map['contactName'],
      amount: map['amount'],
      currency: map['currency'],
      type: DebtType.values[map['type']],
      dueDate: DateTime.parse(map['dueDate']),
      isPaid: map['isPaid'] == 1,
      note: map['note'] ?? '',
      createdAt: DateTime.parse(map['createdAt']),
    );
  }
}
