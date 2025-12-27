enum AccountType { cash, bank, savings }

class Account {
  final String? id;
  final String name;
  final AccountType type;
  final String currency; // Base currency for this account
  final double balance;

  Account({
    this.id,
    required this.name,
    required this.type,
    required this.currency,
    this.balance = 0.0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'type': type.index,
      'currency': currency,
      'balance': balance,
    };
  }

  factory Account.fromMap(Map<String, dynamic> map) {
    return Account(
      id: map['id'].toString(),
      name: map['name'],
      type: AccountType.values[map['type']],
      currency: map['currency'],
      balance: map['balance'],
    );
  }
}
