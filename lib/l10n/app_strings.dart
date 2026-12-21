import '../models/expense.dart';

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
  String daysLeft(int count) => _pick(
        '$count days left',
        '$count दिन शेष',
        '$count días restantes',
        '$count jours restants',
      );
  String get onTrack => _pick('On Track', 'सही गति', 'En camino', 'Sur la bonne voie');
  String get highPace => _pick('High Pace', 'तेज़ गति', 'Ritmo alto', 'Rythme élevé');
  String ofWindowTarget(int days, int pct) => _pick(
        '$pct% of ${days}d target',
        '${days}d लक्ष्य का $pct%',
        '$pct% del objetivo ${days}d',
        '$pct% de l\'objectif ${days}j',
      );
  String get todayLabel => _pick('Today', 'आज', 'Hoy', 'Aujourd\'hui');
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
  String get allTransactions => _pick('All Transactions', 'सभी लेन-देन', 'Todas las transacciones', 'Toutes les transactions');
  String get searchExpensesHint => _pick(
        'Search expenses or categories...',
        'खर्च या श्रेणी खोजें...',
        'Buscar gastos o categorías...',
        'Rechercher dépenses ou catégories...',
      );
  String get filterAll => _pick('All', 'सभी', 'Todos', 'Tous');
  String get splitBillsFilter => _pick('Split Bills', 'बंटे बिल', 'Gastos compartidos', 'Frais partagés');
  String get noMatchingExpenses => _pick(
        'No matching expenses found',
        'कोई मिलता-जुलता खर्च नहीं मिला',
        'No se encontraron gastos',
        'Aucune dépense trouvée',
      );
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
  List<String> get periods => [
        _pick('Week', 'सप्ताह', 'Semana', 'Semaine'),
        _pick('Month', 'माह', 'Mes', 'Mois'),
        _pick('Quarter', 'तिमाही', 'Trimestre', 'Trimestre'),
        _pick('Year', 'वर्ष', 'Año', 'Année'),
      ];
  String get budgetsShort => _pick('Budgets', 'बजट', 'Presupuestos', 'Budgets');
  String get addExpensesBreakdown => _pick(
        'Add expenses to see your category breakdown.',
        'श्रेणी विभाजन देखने के लिए खर्च जोड़ें।',
        'Añade gastos para ver el desglose.',
        'Ajoutez des dépenses pour voir la répartition.',
      );

  // Goals
  String get goalsTitle => _pick('Goals & Challenges', 'लक्ष्य और चुनौतियाँ', 'Metas y retos', 'Objectifs et défis');
  String get totalSaved => _pick('Total Saved', 'कुल बचत', 'Total ahorrado', 'Total épargné');
  String get newGoal => _pick('New Goal', 'नया लक्ष्य', 'Nueva meta', 'Nouvel objectif');
  String get savingsBuckets => _pick('Savings Buckets', 'बचत बकेट', 'Botes de ahorro', 'Cagnottes');
  String activeBuckets(int count) => _pick(
        '$count active',
        '$count सक्रिय',
        '$count activas',
        '$count actifs',
      );
  String get noGoalsYet => _pick(
        'No savings goals yet',
        'अभी कोई बचत लक्ष्य नहीं है',
        'Aún no hay metas de ahorro',
        'Aucun objectif d\'épargne',
      );
  String get noGoalsSubtitle => _pick(
        'Tap New Goal to start tracking a savings target.',
        'बचत लक्ष्य ट्रैक करने के लिए नया लक्ष्य दबाएं।',
        'Toca Nueva meta para empezar.',
        'Appuyez sur Nouvel objectif pour commencer.',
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
  String get splitBillsTitle => _pick('Split Bills & Groups', 'बिल विभाजन और समूह', 'Dividir gastos y grupos', 'Partage et groupes');
  String get newSplit => _pick('New Split', 'नया विभाजन', 'Nuevo reparto', 'Nouveau partage');
  String get owedToYou => _pick('Owed to you', 'आपको मिलने वाला', 'Te deben', 'On vous doit');
  String get youOwe => _pick('You owe', 'आप पर बकाया', 'Debes', 'Vous devez');
  String get friendsLabel => _pick('Friends', 'दोस्त', 'Amigos', 'Amis');
  String get addFriend => _pick('Add Friend', 'दोस्त जोड़ें', 'Añadir amigo', 'Ajouter un ami');
  String get groupsLabel => _pick('Groups', 'समूह', 'Grupos', 'Groupes');
  String get healthScoreLabel => _pick('Health Score', 'हेल्थ स्कोर', 'Salud financiera', 'Score santé');
  String get veloceDark => _pick('Veloce Dark', 'वेलोस डार्क', 'Veloce Oscuro', 'Veloce Sombre');
  String get veloceLight => _pick('Veloce Light', 'वेलोस लाइट', 'Veloce Claro', 'Veloce Clair');
  String get enabledLabel => _pick('Enabled', 'सक्षम', 'Activado', 'Activé');
  String get enableLabel => _pick('Enable', 'सक्षम करें', 'Activar', 'Activer');
  String get aiCoachTitle => _pick('AI Spending Coach', 'AI खर्च कोच', 'Coach financiero IA', 'Coach dépenses IA');
  String get manualLabel => _pick('Manual', 'मैनुअल', 'Manual', 'Manuel');
  String get scanLabel => _pick('Scan', 'स्कैन', 'Escanear', 'Scanner');
  String get voiceLabel => _pick('Voice', 'आवाज़', 'Voz', 'Voix');
  String get saveExpense => _pick('Save Expense', 'खर्च सहेजें', 'Guardar gasto', 'Enregistrer');
  String get monthlySpendVsLimit => _pick('Monthly Spend vs Limit', 'मासिक खर्च बनाम सीमा', 'Gasto mensual vs límite', 'Dépenses vs plafond');
  String get nearLimit => _pick('Near Limit', 'सीमा के पास', 'Cerca del límite', 'Proche du plafond');
  String get youAreOwed => _pick('You Are Owed', 'आपको मिलने वाला', 'Te deben', 'On vous doit');
  String get sharedGroups => _pick('Shared Groups', 'साझा समूह', 'Grupos compartidos', 'Groupes partagés');
  String get newGroup => _pick('New Group', 'नया समूह', 'Nuevo grupo', 'Nouveau groupe');
  String get aiAutoTagged => _pick('AI Auto-Tagged Expense', 'AI ऑटो-टैग खर्च', 'Gasto etiquetado por IA', 'Dépense taguée par IA');
  String get titleHint => _pick('Title (e.g. Brunch & coffee)', 'शीर्षक (जैसे कॉफ़ी)', 'Título (ej. Almuerzo)', 'Titre (ex. Café)');
  String get locationHint => _pick('Place / Shop (optional)', 'स्थान / दुकान (वैकल्पिक)', 'Lugar / Tienda (opcional)', 'Lieu / Boutique (optionnel)');

  String budgetCategoryName(String name) => switch (name) {
        'Dining' => categoryLabel(ExpenseCategory.dining),
        'Food & Drink' => categoryLabel(ExpenseCategory.food),
        'Groceries' => categoryLabel(ExpenseCategory.groceries),
        'Travel' => categoryLabel(ExpenseCategory.travel),
        _ => name,
      };

  String categoryLabel(ExpenseCategory category) => switch (category) {
        ExpenseCategory.food => _pick('Food & Drink', 'खाना और पेय', 'Comida y bebida', 'Repas et boissons'),
        ExpenseCategory.groceries => _pick('Groceries', 'किराना', 'Supermercado', 'Courses'),
        ExpenseCategory.dining => _pick('Dining', 'डाइनिंग', 'Restaurantes', 'Restaurants'),
        ExpenseCategory.travel => _pick('Travel', 'यात्रा', 'Viajes', 'Transport'),
        ExpenseCategory.utilities => _pick('Utilities', 'उपयोगिताएँ', 'Servicios', 'Factures'),
        ExpenseCategory.other => _pick('Other', 'अन्य', 'Otros', 'Autres'),
      };
}
