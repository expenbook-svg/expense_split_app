/// Lightweight localized labels for the Veloce Finance UI.
class AppStrings {
  const AppStrings._(this.lang);

  final String lang;

  static AppStrings of(String code) => AppStrings._(code);

  static const List<({String code, String name, String shortLabel})> languages = [
    (code: 'en', name: 'English', shortLabel: 'EN'),
    (code: 'hi', name: 'हिन्दी (Hindi)', shortLabel: 'HI'),
    (code: 'es', name: 'Español', shortLabel: 'ES'),
    (code: 'fr', name: 'Français', shortLabel: 'FR'),
  ];

  static const List<({String code, String label, String symbol})> currencies = [
    (code: 'USD', label: 'US Dollar', symbol: '\$'),
    (code: 'INR', label: 'Indian Rupee', symbol: '₹'),
    (code: 'EUR', label: 'Euro', symbol: '€'),
    (code: 'GBP', label: 'British Pound', symbol: '£'),
  ];

  static String currencyCodeFor(String symbol) {
    for (final c in currencies) {
      if (c.symbol == symbol) return c.code;
    }
    return 'USD';
  }

  static String languageShortFor(String code) {
    for (final l in languages) {
      if (l.code == code) return l.shortLabel;
    }
    return 'EN';
  }

  String get greeting => switch (lang) {
        'hi' => 'सुप्रभात,',
        'es' => 'Buenos días,',
        'fr' => 'Bonjour,',
        _ => 'Good morning,',
      };

  String get safeToSpend => switch (lang) {
        'hi' => 'खर्च करने के लिए सुरक्षित',
        'es' => 'Disponible hoy',
        'fr' => 'Reste à dépenser',
        _ => 'Safe-to-Spend',
      };

  String get leftToday => switch (lang) {
        'hi' => 'आज शेष',
        'es' => 'restante hoy',
        'fr' => 'restant aujourd\'hui',
        _ => 'left today',
      };

  String get remainingBalance => switch (lang) {
        'hi' => 'शेष राशि',
        'es' => 'Saldo restante',
        'fr' => 'Solde restant',
        _ => 'Remaining Balance',
      };

  String get monthlyCap => switch (lang) {
        'hi' => 'मासिक सीमा',
        'es' => 'Límite mensual',
        'fr' => 'Plafond mensuel',
        _ => 'Monthly Cap',
      };

  String get scanReceipt => switch (lang) {
        'hi' => 'रसीद स्कैन',
        'es' => 'Escanear',
        'fr' => 'Scanner',
        _ => 'Scan Receipt',
      };

  String get splitBill => switch (lang) {
        'hi' => 'बिल बांटें',
        'es' => 'Dividir',
        'fr' => 'Partager',
        _ => 'Split Bill',
      };

  String get addExpense => switch (lang) {
        'hi' => 'खर्च जोड़ें',
        'es' => 'Añadir',
        'fr' => 'Ajouter',
        _ => 'Add Expense',
      };

  String get aiInsights => switch (lang) {
        'hi' => 'AI सुझाव',
        'es' => 'IA Coach',
        'fr' => 'Coach IA',
        _ => 'AI Insights',
      };

  String get categoryBudgets => switch (lang) {
        'hi' => 'श्रेणी बजट',
        'es' => 'Presupuestos',
        'fr' => 'Budgets',
        _ => 'Category Budgets',
      };

  String get viewLimits => switch (lang) {
        'hi' => 'सीमा देखें',
        'es' => 'Ver límites',
        'fr' => 'Voir limites',
        _ => 'View limits',
      };

  String get recentActivity => switch (lang) {
        'hi' => 'हाल के खर्च',
        'es' => 'Actividad reciente',
        'fr' => 'Activité récente',
        _ => 'Recent Activity',
      };

  String get viewAll => switch (lang) {
        'hi' => 'सभी देखें',
        'es' => 'Ver todo',
        'fr' => 'Tout voir',
        _ => 'View all',
      };
}
