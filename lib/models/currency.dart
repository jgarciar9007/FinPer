class Currency {
  final String code;
  final String symbol;
  final String name;

  const Currency({
    required this.code,
    required this.symbol,
    required this.name,
  });

  static const List<Currency> common = [
    Currency(code: 'EUR', symbol: '€', name: 'Euro'),
    Currency(code: 'USD', symbol: '\$', name: 'US Dollar'),
    Currency(code: 'CUP', symbol: '\$', name: 'Cuban Peso'),
    Currency(code: 'FCFA', symbol: 'CFA', name: 'Central African CFA Franc'),
    Currency(code: 'GBP', symbol: '£', name: 'British Pound'),
    Currency(code: 'JPY', symbol: '¥', name: 'Japanese Yen'),
  ];
}
