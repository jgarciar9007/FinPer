class CurrencyService {
  static final CurrencyService _instance = CurrencyService._internal();
  factory CurrencyService() => _instance;
  CurrencyService._internal();

  // Manual exchange rates relative to a base currency (e.g., USD)
  // In a real app, these could be fetched from an API
  final Map<String, double> _rates = {
    'USD': 1.0,
    'EUR': 0.92,
    'CUP': 320.0,
    'FCFA': 603.5,
    'GBP': 0.79,
    'JPY': 142.0,
  };

  double convert(double amount, String fromCurrency, String toCurrency) {
    if (fromCurrency == toCurrency) return amount;
    
    final fromRate = _rates[fromCurrency];
    final toRate = _rates[toCurrency];

    if (fromRate == null || toRate == null) {
      throw Exception('Currency rate not found for $fromCurrency or $toCurrency');
    }

    // Convert from source to base (USD), then from base to target
    final amountInBase = amount / fromRate;
    return amountInBase * toRate;
  }

  void updateRate(String currency, double rateToBase) {
    _rates[currency] = rateToBase;
  }

  Map<String, double> get rates => Map.unmodifiable(_rates);
}
