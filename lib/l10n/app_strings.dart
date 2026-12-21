/// Lightweight localized labels for the Veloce Finance UI across all screens.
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

  String _pick(String en, String hi, String es, String fr) => switch (lang) {
        'hi' => hi,
        'es' => es,
        'fr' => fr,
        _ => en,
      };

  // Home & Nav
  String get navHome => _pick('Home', 'होम', 'Inicio', 'Accueil');
  String get navAnalytics => _pick('Analytics', 'विश्लेषण', 'Análisis', 'Analyses');
  String get navGoals => _pick('Goals', 'लक्ष्य', 'Metas', 'Objectifs');
  String get greeting => _pick('Good morning,', 'सुप्रभात,', 'Buenos días,', 'Bonjour,');
  String get safeToSpend => _pick('Safe-to-Spend', 'खर्च करने के लिए सुरक्षित', 'Disponible hoy', 'Reste à dépenser');
  String get dailyBudget => _pick('Daily Budget', 'दैनिक बजट', 'Presupuesto diario', 'Budget quotidien');
  String get leftToday => _pick('left today', 'आज शेष', 'restante hoy', 'restant aujourd\'hui');
  String get remainingBalance => _pick('Remaining Balance', 'शेष राशि', 'Saldo restante', 'Solde restant');
  String get monthlyCap => _pick('Monthly Cap', 'मासिक सीमा', 'Límite mensual', 'Plafond mensuel');
  String get spendingPace => _pick('Spending Pace', 'खर्च की गति', 'Ritmo de gasto', 'Rythme des dépenses');
  String get scanReceipt => _pick('Scan Receipt', 'रसीद स्कैन', 'Escanear', 'Scanner');
  String get splitBill => _pick('Split Bill', 'बिल बांटें', 'Dividir', 'Partager');
  String get addExpense => _pick('Add Expense', 'खर्च जोड़ें', 'Añadir', 'Ajouter');
  String get aiInsights => _pick('AI Insights', 'AI सुझाव', 'IA Coach', 'Coach IA');
  String get categoryBudgets => _pick('Category Budgets', 'श्रेणी बजट', 'Presupuestos', 'Budgets');
  String get viewLimits => _pick('View limits', 'सीमा देखें', 'Ver límites', 'Voir limites');
  String get recentActivity => _pick('Recent Activity', 'हाल के खर्च', 'Actividad reciente', 'Activité récente');
  String get viewAll => _pick('View all', 'सभी देखें', 'Ver todo', 'Tout voir');
  String get noExpensesYet => _pick(
        'No expenses yet. Tap + to get started.',
        'अभी कोई खर्च नहीं है। शुरू करने के लिए + दबाएं।',
        'Aún no hay gastos. Toca + para empezar.',
        'Aucune dépense. Appuyez sur + pour commencer.',
      );

  // Analytics
  String get analyticsTitle => _pick('Analytics & Cash-Flow', 'विश्लेषण और कैश-फ़्लो', 'Análisis y flujo', 'Analyses et flux');
  String get totalSpentLabel => _pick('Total Spent', 'कुल खर्च', 'Total gastado', 'Total dépensé');
  String get categoryBreakdown => _pick('Category Breakdown', 'श्रेणी विभाजन', 'Desglose por categoría', 'Répartition par catégorie');
  String get dailySpending => _pick('Daily Spending', 'दैनिक खर्च', 'Gasto diario', 'Dépenses quotidiennes');

  // Goals
  String get goalsTitle => _pick('Goals & Challenges', 'लक्ष्य और चुनौतियाँ', 'Metas y retos', 'Objectifs et défis');
  String get totalSaved => _pick('Total Saved', 'कुल बचत', 'Total ahorrado', 'Total épargné');
  String get newGoal => _pick('New Goal', 'नया लक्ष्य', 'Nueva meta', 'Nouvel objectif');
  String get noGoalsYet => _pick(
        'No savings goals yet. Create one to start tracking.',
        'अभी कोई बचत लक्ष्य नहीं है। ट्रैक करने के लिए एक बनाएं।',
        'Aún no hay metas. Crea una para empezar.',
        'Aucun objectif. Créez-en un pour commencer.',
      );

  // Profile & Settings
  String get profileSettings => _pick('Profile & Settings', 'प्रोफ़ाइल और सेटिंग्स', 'Perfil y ajustes', 'Profil et paramètres');
  String get preferences => _pick('Preferences', 'प्राथमिकताएं', 'Preferencias', 'Préférences');
  String get darkMode => _pick('Dark Mode', 'डार्क मोड', 'Modo oscuro', 'Mode sombre');
  String get monthlyBudgetCap => _pick('Monthly Budget Cap', 'मासिक बजट सीमा', 'Límite mensual', 'Plafond mensuel');
  String get primaryCurrency => _pick('Primary Currency', 'मुख्य मुद्रा', 'Moneda principal', 'Devise principale');
  String get languageLabel => _pick('Language', 'भाषा', 'Idioma', 'Langue');
  String get smartBillAlerts => _pick('Smart Bill Alerts', 'स्मार्ट बिल अलर्ट', 'Alertas inteligentes', 'Alertes intelligentes');
  String get biometricLock => _pick('Biometric Lock', 'बायोमेट्रिक लॉक', 'Bloqueo biométrico', 'Verrouillage biométrique');
  String get autoCaptureUpi => _pick('Auto-Capture UPI', 'ऑटो-कैप्चर UPI', 'Captura automática UPI', 'Capture auto UPI');
  String get sideFloatingShortcut => _pick('Side Floating Shortcut', 'साइड फ्लोटिंग शॉर्टकट', 'Acceso flotante lateral', 'Raccourci flottant');
  String get viewMonthlySummary => _pick('View Monthly Summary', 'मासिक सारांश देखें', 'Ver resumen mensual', 'Voir le résumé mensuel');
  String get signOut => _pick('Sign Out', 'साइन आउट', 'Cerrar sesión', 'Se déconnecter');

  // Split & Budgets & Coach & Add Expense
  String get splitBillsTitle => _pick('Split Bills', 'बिल विभाजन', 'Dividir gastos', 'Partage des frais');
  String get owedToYou => _pick('Owed to you', 'आपको मिलने वाला', 'Te deben', 'On vous doit');
  String get youOwe => _pick('You owe', 'आप पर बकाया', 'Debes', 'Vous devez');
  String get friendsLabel => _pick('Friends', 'दोस्त', 'Amigos', 'Amis');
  String get groupsLabel => _pick('Groups', 'समूह', 'Grupos', 'Groupes');
  String get aiCoachTitle => _pick('AI Spending Coach', 'AI खर्च कोच', 'Coach financiero IA', 'Coach dépenses IA');
  String get manualLabel => _pick('Manual', 'मैनुअल', 'Manual', 'Manuel');
  String get scanLabel => _pick('Scan', 'स्कैन', 'Escanear', 'Scanner');
  String get voiceLabel => _pick('Voice', 'आवाज़', 'Voz', 'Voix');
  String get saveExpense => _pick('Save Expense', 'खर्च सहेजें', 'Guardar gasto', 'Enregistrer');
}
