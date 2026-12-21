import '../models/expense.dart';

/// Lightweight localized labels for the Veloce Finance UI across all screens.
class AppStrings {
  const AppStrings._(this.lang);

  final String lang;

  static AppStrings of(String code) => AppStrings._(code);

  static const List<({String code, String name, String shortLabel})> languages = [
    (code: 'en', name: 'English', shortLabel: 'EN'),
    (code: 'kn', name: 'ಕನ್ನಡ (Kannada)', shortLabel: 'KN'),
    (code: 'hi', name: 'हिन्दी (Hindi)', shortLabel: 'HI'),
    (code: 'ta', name: 'தமிழ் (Tamil)', shortLabel: 'TA'),
    (code: 'te', name: 'తెలుగు (Telugu)', shortLabel: 'TE'),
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

  String _pick(
    String en,
    String hi,
    String es,
    String fr, {
    String? kn,
    String? ta,
    String? te,
  }) =>
      switch (lang) {
        'kn' => kn ?? en,
        'hi' => hi,
        'ta' => ta ?? en,
        'te' => te ?? en,
        'es' => es,
        'fr' => fr,
        _ => en,
      };

  // Home & Nav
  String get navHome => _pick('Home', 'होम', 'Inicio', 'Accueil',
      kn: 'ಮುಖಪುಟ', ta: 'முகப்பு', te: 'హోమ్');
  String get navAnalytics => _pick('Analytics', 'विश्लेषण', 'Análisis', 'Analyses',
      kn: 'ವಿಶ್ಲೇಷಣೆ', ta: 'பகுப்பாய்வு', te: 'విశ్లేషణ');
  String get navGoals => _pick('Goals', 'लक्ष्य', 'Metas', 'Objectifs',
      kn: 'ಗುರಿಗಳು', ta: 'இலக்குகள்', te: 'లక్ష్యాలు');
  String get greeting => _pick('Good morning,', 'सुप्रभात,', 'Buenos días,', 'Bonjour,',
      kn: 'ಶುಭೋದಯ,', ta: 'காலை வணக்கம்,', te: 'శుభోదయం,');
  String get safeToSpend => _pick('Safe-to-Spend', 'खर्च करने के लिए सुरक्षित', 'Disponible hoy', 'Reste à dépenser',
      kn: 'ಖರ್ಚಿಗೆ ಸುರಕ್ಷಿತ', ta: 'செலவழிக்க பாதுகாப்பானது', te: 'ఖర్చుకు సురక్షితం');
  String get dailyBudget => _pick('Daily Budget', 'दैनिक बजट', 'Presupuesto diario', 'Budget quotidien',
      kn: 'ದೈನಂದಿನ ಬಜೆಟ್', ta: 'தினசரி பட்ஜெட்', te: 'రోజువారీ బడ్జెట్');
  String daysLeft(int count) => _pick(
        '$count days left',
        '$count दिन शेष',
        '$count días restantes',
        '$count jours restants',
        kn: '$count ದಿನಗಳು ಬಾಕಿ',
        ta: '$count நாட்கள் உள்ளன',
        te: '$count రోజులు మిగిలాయి',
      );
  String get onTrack => _pick('On Track', 'सही गति', 'En camino', 'Sur la bonne voie',
      kn: 'ಸರಿಯಾದ ಹಾದಿ', ta: 'சரியான பாதை', te: 'సరైన దారిలో');
  String get highPace => _pick('High Pace', 'तेज़ गति', 'Ritmo alto', 'Rythme élevé',
      kn: 'ಹೆಚ್ಚು ಖರ್ಚು', ta: 'அதிக வேகம்', te: 'అధిక వేగం');
  String ofWindowTarget(int days, int pct) => _pick(
        '$pct% of ${days}d target',
        '${days}d लक्ष्य का $pct%',
        '$pct% del objetivo ${days}d',
        '$pct% de l\'objectif ${days}j',
        kn: '$daysದ ಗುರಿಯ $pct%',
        ta: '$daysநா இலக்கில் $pct%',
        te: '$daysరో లక్ష్యంలో $pct%',
      );
  String get todayLabel => _pick('Today', 'आज', 'Hoy', 'Aujourd\'hui',
      kn: 'ಇಂದು', ta: 'இன்று', te: 'ఈరోజు');
  String get leftToday => _pick('left today', 'आज शेष', 'restante hoy', 'restant aujourd\'hui',
      kn: 'ಇಂದು ಬಾಕಿ', ta: 'இன்று மீதி', te: 'ఈరోజు మిగిలింది');
  String get remainingBalance => _pick('Remaining Balance', 'शेष राशि', 'Saldo restante', 'Solde restant',
      kn: 'ಉಳಿದ ಬ್ಯಾಲೆನ್ಸ್', ta: 'மீதி இருப்பு', te: 'మిగిలిన బ్యాలెన్స్');
  String get monthlyCap => _pick('Monthly Cap', 'मासिक सीमा', 'Límite mensual', 'Plafond mensuel',
      kn: 'ತಿಂಗಳ ಮಿತಿ', ta: 'மாதாந்திர வரம்பு', te: 'నెలవారీ పరిమితి');
  String get spendingPace => _pick('Spending Pace', 'खर्च की गति', 'Ritmo de gasto', 'Rythme des dépenses',
      kn: 'ಖರ್ಚಿನ ವೇಗ', ta: 'செலவு வேகம்', te: 'ఖర్చు వేగం');
  String get scanReceipt => _pick('Scan Receipt', 'रसीद स्कैन', 'Escanear', 'Scanner',
      kn: 'ರಸೀದಿ ಸ್ಕ್ಯಾನ್', ta: 'ரசீது ஸ்கேன்', te: 'రసీదు స్కాన్');
  String get splitBill => _pick('Split Bill', 'बिल बांटें', 'Dividir', 'Partager',
      kn: 'ಬಿಲ್ ಹಂಚಿ', ta: 'பில் பிரி', te: 'బిల్లు విభజించు');
  String get addExpense => _pick('Add Expense', 'खर्च जोड़ें', 'Añadir', 'Ajouter',
      kn: 'ಖರ್ಚು ಸೇರಿಸಿ', ta: 'செலவு சேர்', te: 'ఖర్చు జోడించు');
  String get aiInsights => _pick('AI Insights', 'AI सुझाव', 'IA Coach', 'Coach IA',
      kn: 'AI ಸಲಹೆ', ta: 'AI ஆலோசனை', te: 'AI సూచనలు');
  String get categoryBudgets => _pick('Category Budgets', 'श्रेणी बजट', 'Presupuestos', 'Budgets',
      kn: 'ವರ್ಗದ ಬಜೆಟ್', ta: 'வகை பட்ஜெட்', te: 'వర్గపు బడ్జెట్');
  String get viewLimits => _pick('View limits', 'सीमा देखें', 'Ver límites', 'Voir limites',
      kn: 'ಮಿತಿ ನೋಡಿ', ta: 'வரம்பு காண்க', te: 'పరిమితి చూడండి');
  String get recentActivity => _pick('Recent Activity', 'हाल के खर्च', 'Actividad reciente', 'Activité récente',
      kn: 'ಇತ್ತೀಚಿನ ಖರ್ಚು', ta: 'சமீபத்திய செலவு', te: 'ఇటీవలి ఖర్చులు');
  String get viewAll => _pick('View all', 'सभी देखें', 'Ver todo', 'Tout voir',
      kn: 'ಎಲ್ಲಾ ನೋಡಿ', ta: 'அனைத்தும் காண்க', te: 'అన్నీ చూడండి');
  String get allTransactions => _pick('All Transactions', 'सभी लेन-देन', 'Todas las transacciones', 'Toutes les transactions',
      kn: 'ಎಲ್ಲಾ ವಹಿವಾಟುಗಳು', ta: 'அனைத்து பரிவர்த்தனைகள்', te: 'అన్ని లావాదేవీలు');
  String get searchExpensesHint => _pick(
        'Search expenses or categories...',
        'खर्च या श्रेणी खोजें...',
        'Buscar gastos o categorías...',
        'Rechercher dépenses ou catégories...',
        kn: 'ಖರ್ಚು ಅಥವಾ ವರ್ಗ ಹುಡುಕಿ...',
        ta: 'செலவு அல்லது வகையைத் தேடு...',
        te: 'ఖర్చు లేదా వర్గాన్ని వెతకండి...',
      );
  String get filterAll => _pick('All', 'सभी', 'Todos', 'Tous',
      kn: 'ಎಲ್ಲಾ', ta: 'அனைத்தும்', te: 'అన్నీ');
  String get splitBillsFilter => _pick('Split Bills', 'बंटे बिल', 'Gastos compartidos', 'Frais partagés',
      kn: 'ಹಂಚಿದ ಬಿಲ್‌ಗಳು', ta: 'பிரித்த பில்கள்', te: 'పంచుకున్న బిల్లులు');
  String get noMatchingExpenses => _pick(
        'No matching expenses found',
        'कोई मिलता-जुलता खर्च नहीं मिला',
        'No se encontraron gastos',
        'Aucune dépense trouvée',
        kn: 'ಯಾವುದೇ ಖರ್ಚು ಕಂಡುಬಂದಿಲ್ಲ',
        ta: 'பொருந்தும் செலவுகள் இல்லை',
        te: 'సరిపోయే ఖర్చులు లేవు',
      );
  String get noExpensesYet => _pick(
        'No expenses yet. Tap + to get started.',
        'अभी कोई खर्च नहीं है। शुरू करने के लिए + दबाएं।',
        'Aún no hay gastos. Toca + para empezar.',
        'Aucune dépense. Appuyez sur + pour commencer.',
        kn: 'ಇನ್ನೂ ಯಾವುದೇ ಖರ್ಚು ಇಲ್ಲ. ಪ್ರಾರಂಭಿಸಲು + ಒತ್ತಿರಿ.',
        ta: 'இன்னும் செலவுகள் இல்லை. தொடங்க + ஐத் தட்டவும்.',
        te: 'ఇంకా ఖర్చులు లేవు. ప్రారంభించడానికి + నొక్కండి.',
      );

  // Analytics
  String get analyticsTitle => _pick('Analytics & Cash-Flow', 'विश्लेषण और कैश-फ़्लो', 'Análisis y flujo', 'Analyses et flux',
      kn: 'ವಿಶ್ಲೇಷಣೆ ಮತ್ತು ಹಣದ ಹರಿವು', ta: 'பகுப்பாய்வு & பணப்புழக்கம்', te: 'విశ్లేషణ & నగదు ప్రవాహం');
  String get totalSpentLabel => _pick('Total Spent', 'कुल खर्च', 'Total gastado', 'Total dépensé',
      kn: 'ಒಟ್ಟು ಖರ್ಚು', ta: 'மொத்த செலவு', te: 'మొత్తం ఖర్చు');
  String get categoryBreakdown => _pick('Category Breakdown', 'श्रेणी विभाजन', 'Desglose por categoría', 'Répartition par catégorie',
      kn: 'ವರ್ಗದ ವಿವರ', ta: 'வகை விவரம்', te: 'వర్గపు వివరాలు');
  String get dailySpending => _pick('Daily Spending', 'दैनिक खर्च', 'Gasto diario', 'Dépenses quotidiennes',
      kn: 'ದೈನಂದಿನ ಖರ್ಚು', ta: 'தினசரி செலவு', te: 'రోజువారీ ఖర్చు');
  List<String> get periods => [
        _pick('Week', 'सप्ताह', 'Semana', 'Semaine', kn: 'ವಾರ', ta: 'வாரம்', te: 'వారం'),
        _pick('Month', 'माह', 'Mes', 'Mois', kn: 'ತಿಂಗಳು', ta: 'மாதம்', te: 'నెల'),
        _pick('Quarter', 'तिमाही', 'Trimestre', 'Trimestre', kn: 'ತ್ರೈಮಾಸಿಕ', ta: 'காலாண்டு', te: 'త్రైమాసికం'),
        _pick('Year', 'वर्ष', 'Año', 'Année', kn: 'ವರ್ಷ', ta: 'ஆண்டு', te: 'సంవత్సరం'),
      ];
  String get budgetsShort => _pick('Budgets', 'बजट', 'Presupuestos', 'Budgets',
      kn: 'ಬಜೆಟ್', ta: 'பட்ஜெட்', te: 'బడ్జెట్');
  String get addExpensesBreakdown => _pick(
        'Add expenses to see your category breakdown.',
        'श्रेणी विभाजन देखने के लिए खर्च जोड़ें।',
        'Añade gastos para ver el desglose.',
        'Ajoutez des dépenses pour voir la répartition.',
        kn: 'ವರ್ಗದ ವಿವರ ನೋಡಲು ಖರ್ಚು ಸೇರಿಸಿ.',
        ta: 'வகை விவரத்தைப் பார்க்க செலவுகளைச் சேர்க்கவும்.',
        te: 'వర్గపు వివరాలు చూడటానికి ఖర్చులు జోడించండి.',
      );

  // Goals
  String get goalsTitle => _pick('Goals & Challenges', 'लक्ष्य और चुनौतियाँ', 'Metas y retos', 'Objectifs et défis',
      kn: 'ಗುರಿಗಳು ಮತ್ತು ಸವಾಲುಗಳು', ta: 'இலக்குகள் & சவால்கள்', te: 'లక్ష్యాలు & సవాళ్లు');
  String get totalSaved => _pick('Total Saved', 'कुल बचत', 'Total ahorrado', 'Total épargné',
      kn: 'ಒಟ್ಟು ಉಳಿತಾಯ', ta: 'மொத்த சேமிப்பு', te: 'మొత్తం పొదుపు');
  String get newGoal => _pick('New Goal', 'नया लक्ष्य', 'Nueva meta', 'Nouvel objectif',
      kn: 'ಹೊಸ ಗುರಿ', ta: 'புதிய இலக்கு', te: 'కొత్త లక్ష్యం');
  String get savingsBuckets => _pick('Savings Buckets', 'बचत बकेट', 'Botes de ahorro', 'Cagnottes',
      kn: 'ಉಳಿತಾಯ ಬಕೆಟ್‌ಗಳು', ta: 'சேமிப்புப் பெட்டிகள்', te: 'పొదుపు బకెట్లు');
  String activeBuckets(int count) => _pick(
        '$count active',
        '$count सक्रिय',
        '$count activas',
        '$count actifs',
        kn: '$count ಸಕ್ರಿಯ',
        ta: '$count செயலில்',
        te: '$count క్రియాశీలం',
      );
  String get noGoalsYet => _pick(
        'No savings goals yet',
        'अभी कोई बचत लक्ष्य नहीं है',
        'Aún no hay metas de ahorro',
        'Aucun objectif d\'épargne',
        kn: 'ಇನ್ನೂ ಯಾವುದೇ ಉಳಿತಾಯ ಗುರಿಗಳಿಲ್ಲ',
        ta: 'இன்னும் சேமிப்பு இலக்குகள் இல்லை',
        te: 'ఇంకా పొదుపు లక్ష్యాలు లేవు',
      );
  String get noGoalsSubtitle => _pick(
        'Tap New Goal to start tracking a savings target.',
        'बचत लक्ष्य ट्रैक करने के लिए नया लक्ष्य दबाएं।',
        'Toca Nueva meta para empezar.',
        'Appuyez sur Nouvel objectif pour commencer.',
        kn: 'ಉಳಿತಾಯ ಗುರಿಯನ್ನು ಪ್ರಾರಂಭಿಸಲು ಹೊಸ ಗುರಿ ಒತ್ತಿರಿ.',
        ta: 'சேமிப்பு இலக்கைத் தொடங்க புதிய இலக்கைத் தட்டவும்.',
        te: 'పొదుపు లక్ష్యాన్ని ప్రారంభించడానికి కొత్త లక్ష్యం నొక్కండి.',
      );

  // Profile & Settings
  String get profileSettings => _pick('Profile & Settings', 'प्रोफ़ाइल और सेटिंग्स', 'Perfil y ajustes', 'Profil et paramètres',
      kn: 'ಪ್ರೊಫೈಲ್ ಮತ್ತು ಸೆಟ್ಟಿಂಗ್‌ಗಳು', ta: 'சுயவிவரம் & அமைப்புகள்', te: 'ప్రొఫైల్ & సెట్టింగ్‌లు');
  String get preferences => _pick('Preferences', 'प्राथमिकताएं', 'Preferencias', 'Préférences',
      kn: 'ಆದ್ಯತೆಗಳು', ta: 'விருப்பங்கள்', te: 'ప్రాధాన్యతలు');
  String get darkMode => _pick('Dark Mode', 'डार्क मोड', 'Modo oscuro', 'Mode sombre',
      kn: 'ಡಾರ್ಕ್ ಮೋಡ್', ta: 'இருள் பயன்முறை', te: 'డార్క్ మోడ్');
  String get monthlyBudgetCap => _pick('Monthly Budget Cap', 'मासिक बजट सीमा', 'Límite mensual', 'Plafond mensuel',
      kn: 'ತಿಂಗಳ ಬಜೆಟ್ ಮಿತಿ', ta: 'மாதாந்திர பட்ஜெட் வரம்பு', te: 'నెలవారీ బడ్జెట్ పరిమితి');
  String get primaryCurrency => _pick('Primary Currency', 'मुख्य मुद्रा', 'Moneda principal', 'Devise principale',
      kn: 'ಪ್ರಮುಖ ಕರೆನ್ಸಿ', ta: 'முதன்மை நாணயம்', te: 'ప్రధాన కరెన్సీ');
  String get languageLabel => _pick('Language', 'भाषा', 'Idioma', 'Langue',
      kn: 'ಭಾಷೆ', ta: 'மொழி', te: 'భాష');
  String get smartBillAlerts => _pick('Smart Bill Alerts', 'स्मार्ट बिल अलर्ट', 'Alertas inteligentes', 'Alertes intelligentes',
      kn: 'ಸ್ಮಾರ್ಟ್ ಬಿಲ್ ಎಚ್ಚರಿಕೆ', ta: 'ஸ்மார்ட் பில் எச்சரிக்கை', te: 'స్మార్ట్ బిల్ అలర్ట్‌లు');
  String get biometricLock => _pick('Biometric Lock', 'बायोमेट्रिक लॉक', 'Bloqueo biométrico', 'Verrouillage biométrique',
      kn: 'ಬಯೋಮೆಟ್ರಿಕ್ ಲಾಕ್', ta: 'பயோமெட்ரிக் பூட்டு', te: 'బయోమెట్రిక్ లాక్');
  String get autoCaptureUpi => _pick('Auto-Capture UPI', 'ऑटो-कैप्चर UPI', 'Captura automática UPI', 'Capture auto UPI',
      kn: 'ಸ್ವಯಂ UPI ಸೆರೆಹಿಡಿಯುವಿಕೆ', ta: 'தானியங்கி UPI பதிவு', te: 'ఆటో UPI క్యాప్చర్');
  String get sideFloatingShortcut => _pick('Side Floating Shortcut', 'साइड फ्लोटिंग शॉर्टकट', 'Acceso flotante lateral', 'Raccourci flottant',
      kn: 'ಫ್ಲೋಟಿಂಗ್ ಶಾರ್ಟ್‌ಕಟ್', ta: 'மிதக்கும் குறுக்குவழி', te: 'ఫ్లోటింగ్ షార్ట్‌కట్');
  String get viewMonthlySummary => _pick('View Monthly Summary', 'मासिक सारांश देखें', 'Ver resumen mensual', 'Voir le résumé mensuel',
      kn: 'ತಿಂಗಳ ಸಾರಾಂಶ ನೋಡಿ', ta: 'மாதாந்திர சுருக்கம் காண்க', te: 'నెలవారీ సారాంశం చూడండి');
  String get signOut => _pick('Sign Out', 'साइन आउट', 'Cerrar sesión', 'Se déconnecter',
      kn: 'ಸೈನ್ ಔಟ್', ta: 'வெளியேறு', te: 'సైన్ అవుట్');

  // Split & Budgets & Coach & Add Expense
  String get splitBillsTitle => _pick('Split Bills & Groups', 'बिल विभाजन और समूह', 'Dividir gastos y grupos', 'Partage et groupes',
      kn: 'ಬಿಲ್ ಹಂಚಿಕೆ ಮತ್ತು ಗುಂಪುಗಳು', ta: 'பில் பிரிப்பு & குழுக்கள்', te: 'బిల్లు విభజన & గ్రూపులు');
  String get newSplit => _pick('New Split', 'नया विभाजन', 'Nuevo reparto', 'Nouveau partage',
      kn: 'ಹೊಸ ಹಂಚಿಕೆ', ta: 'புதிய பிரிப்பு', te: 'కొత్త విభజన');
  String get owedToYou => _pick('Owed to you', 'आपको मिलने वाला', 'Te deben', 'On vous doit',
      kn: 'ನಿಮಗೆ ಬರಬೇಕಾದದ್ದು', ta: 'உங்களுக்கு வர வேண்டியது', te: 'మీకు రావాల్సింది');
  String get youOwe => _pick('You owe', 'आप पर बकाया', 'Debes', 'Vous devez',
      kn: 'ನೀವು ಕೊಡಬೇಕಾದದ್ದು', ta: 'நீங்கள் தர வேண்டியது', te: 'మీరు ఇవ్వాల్సింది');
  String get friendsLabel => _pick('Friends', 'दोस्त', 'Amigos', 'Amis',
      kn: 'ಸ್ನೇಹಿತರು', ta: 'நண்பர்கள்', te: 'స్నేహితులు');
  String get addFriend => _pick('Add Friend', 'दोस्त जोड़ें', 'Añadir amigo', 'Ajouter un ami',
      kn: 'ಸ್ನೇಹಿತರನ್ನು ಸೇರಿಸಿ', ta: 'நண்பரைச் சேர்', te: 'స్నేహితుడిని చేర్చు');
  String get groupsLabel => _pick('Groups', 'समूह', 'Grupos', 'Groupes',
      kn: 'ಗುಂಪುಗಳು', ta: 'குழுக்கள்', te: 'గ్రూపులు');
  String get healthScoreLabel => _pick('Health Score', 'हेल्थ स्कोर', 'Salud financiera', 'Score santé',
      kn: 'ಆರೋಗ್ಯ ಅಂಕ', ta: 'ஆரோக்கிய மதிப்பெண்', te: 'ఆరోగ్య స్కోర్');
  String get veloceDark => _pick('Veloce Dark', 'वेलोस डार्क', 'Veloce Oscuro', 'Veloce Sombre',
      kn: 'ವೆಲೋಸ್ ಡಾರ್ಕ್', ta: 'வெலோஸ் இருள்', te: 'వెలోస్ డార్క్');
  String get veloceLight => _pick('Veloce Light', 'वेलोस लाइट', 'Veloce Claro', 'Veloce Clair',
      kn: 'ವೆಲೋಸ್ ಲೈಟ್', ta: 'வெலோஸ் ஒளி', te: 'వెలోస్ లైట్');
  String get enabledLabel => _pick('Enabled', 'सक्षम', 'Activado', 'Activé',
      kn: 'ಸಕ್ರಿಯ', ta: 'செயலில்', te: 'ఆన్');
  String get enableLabel => _pick('Enable', 'सक्षम करें', 'Activar', 'Activer',
      kn: 'ಸಕ್ರಿಯಗೊಳಿಸಿ', ta: 'இயக்கு', te: 'ఆన్ చేయండి');
  String get aiCoachTitle => _pick('AI Spending Coach', 'AI खर्च कोच', 'Coach financiero IA', 'Coach dépenses IA',
      kn: 'AI ಖರ್ಚು ಕೋಚ್', ta: 'AI செலவு வழிகாட்டி', te: 'AI ఖర్చు కోచ్');
  String get manualLabel => _pick('Manual', 'मैनुअल', 'Manual', 'Manuel',
      kn: 'ಮ್ಯಾನುಯಲ್', ta: 'கைமுறை', te: 'మాన్యువల్');
  String get scanLabel => _pick('Scan', 'स्कैन', 'Escanear', 'Scanner',
      kn: 'ಸ್ಕ್ಯಾನ್', ta: 'ஸ்கேன்', te: 'స్కాన్');
  String get voiceLabel => _pick('Voice', 'आवाज़', 'Voz', 'Voix',
      kn: 'ಧ್ವನಿ', ta: 'குரல்', te: 'వాయిస్');
  String get saveExpense => _pick('Save Expense', 'खर्च सहेजें', 'Guardar gasto', 'Enregistrer',
      kn: 'ಖರ್ಚು ಉಳಿಸಿ', ta: 'செலவைச் சேமி', te: 'ఖర్చు సేవ్ చేయండి');
  String get monthlySpendVsLimit => _pick('Monthly Spend vs Limit', 'मासिक खर्च बनाम सीमा', 'Gasto mensual vs límite', 'Dépenses vs plafond',
      kn: 'ತಿಂಗಳ ಖರ್ಚು ಮತ್ತು ಮಿತಿ', ta: 'மாதாந்திர செலவு & வரம்பு', te: 'నెలవారీ ఖర్చు vs పరిమితి');
  String get nearLimit => _pick('Near Limit', 'सीमा के पास', 'Cerca del límite', 'Proche du plafond',
      kn: 'ಮಿತಿಗೆ ಹತ್ತಿರ', ta: 'வரம்பிற்கு அருகில்', te: 'పరిమితికి దగ్గర');
  String get youAreOwed => _pick('You Are Owed', 'आपको मिलने वाला', 'Te deben', 'On vous doit',
      kn: 'ನಿಮಗೆ ಬರಬೇಕಾದದ್ದು', ta: 'உங்களுக்கு வர வேண்டியது', te: 'మీకు రావాల్సింది');
  String get sharedGroups => _pick('Shared Groups', 'साझा समूह', 'Grupos compartidos', 'Groupes partagés',
      kn: 'ಹಂಚಿದ ಗುಂಪುಗಳು', ta: 'பகிர்ந்த குழுக்கள்', te: 'షేర్డ్ గ్రూపులు');
  String get newGroup => _pick('New Group', 'नया समूह', 'Nuevo grupo', 'Nouveau groupe',
      kn: 'ಹೊಸ ಗುರಿ/ಗುಂಪು', ta: 'புதிய குழு', te: 'కొత్త గ్రూప్');
  String get aiAutoTagged => _pick('AI Auto-Tagged Expense', 'AI ऑटो-टैग खर्च', 'Gasto etiquetado por IA', 'Dépense taguée par IA',
      kn: 'AI ಸ್ವಯಂ ಟ್ಯಾಗ್ ಖರ್ಚು', ta: 'AI தானியங்கி செலவு', te: 'AI ఆటో ట్యాగ్ ఖర్చు');
  String get titleHint => _pick('Title (e.g. Brunch & coffee)', 'शीर्षक (जैसे कॉफ़ी)', 'Título (ej. Almuerzo)', 'Titre (ex. Café)',
      kn: 'ಶೀರ್ಷಿಕೆ (ಉದಾ. ಕಾಫಿ)', ta: 'தலைப்பு (எ.கா. காபி)', te: 'శీర్షిక (ఉదా. కాఫీ)');
  String get locationHint => _pick('Place / Shop (optional)', 'स्थान / दुकान (वैकल्पिक)', 'Lugar / Tienda (opcional)', 'Lieu / Boutique (optionnel)',
      kn: 'ಸ್ಥಳ / ಅಂಗಡಿ (ಐಚ್ಛಿಕ)', ta: 'இடம் / கடை (விருப்பம்)', te: 'స్థలం / షాపు (ఐచ్ఛికం)');

  String budgetCategoryName(String name) => switch (name) {
        'Dining' => categoryLabel(ExpenseCategory.dining),
        'Food & Drink' => categoryLabel(ExpenseCategory.food),
        'Groceries' => categoryLabel(ExpenseCategory.groceries),
        'Travel' => categoryLabel(ExpenseCategory.travel),
        _ => name,
      };

  String categoryLabel(ExpenseCategory category) => switch (category) {
        ExpenseCategory.food => _pick('Food & Drink', 'खाना और पेय', 'Comida y bebida', 'Repas et boissons',
            kn: 'ಆಹಾರ ಮತ್ತು ಪಾನೀಯ', ta: 'உணவு & பானம்', te: 'ఆహారం & పానీయాలు'),
        ExpenseCategory.groceries => _pick('Groceries', 'किराना', 'Supermercado', 'Courses',
            kn: 'ದಿನಸಿ', ta: 'மளிகை', te: 'కిరాణా'),
        ExpenseCategory.dining => _pick('Dining', 'डाइनिंग', 'Restaurantes', 'Restaurants',
            kn: 'ಊಟ', ta: 'உணவகம்', te: 'భోజనం'),
        ExpenseCategory.travel => _pick('Travel', 'यात्रा', 'Viajes', 'Transport',
            kn: 'ಪ್ರಯಾಣ', ta: 'பயணம்', te: 'ప్రయాణం'),
        ExpenseCategory.utilities => _pick('Utilities', 'उपयोगिताएँ', 'Servicios', 'Factures',
            kn: 'ಬಳಕೆ ಬಿಲ್‌ಗಳು', ta: 'பயன்பாடுகள்', te: 'బిల్లులు'),
        ExpenseCategory.other => _pick('Other', 'अन्य', 'Otros', 'Autres',
            kn: 'ಇತರೆ', ta: 'மற்றவை', te: 'ఇతర'),
      };
}
