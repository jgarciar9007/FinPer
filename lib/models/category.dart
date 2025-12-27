enum TransactionType { income, expense, transfer }

class Category {
  final String? id;
  final String name;
  final TransactionType type;
  final String icon;

  Category({
    this.id,
    required this.name,
    required this.type,
    required this.icon,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'type': type.index,
      'icon': icon,
    };
  }

  factory Category.fromMap(Map<String, dynamic> map) {
    return Category(
      id: map['id'].toString(),
      name: map['name'],
      type: TransactionType.values[map['type']],
      icon: map['icon'],
    );
  }
}
