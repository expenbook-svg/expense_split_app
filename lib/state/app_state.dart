import 'package:material_ui/material_ui.dart';
import '../models/expense.dart';
import '../models/split_models.dart';
import '../services/api_client.dart';
import '../services/firebase_auth_service.dart';
import '../services/push_notification_service.dart';

/// Central in-memory state for expenses, monthly budget cap, and split balances.
class AppState extends ChangeNotifier {
  AppState() {
    final now = DateTime.now();
    _expenses = [
      Expense(
        id: 'exp-1',
        title: 'Blue Bottle Coffee',
        amount: 7.45,
        category: ExpenseCategory.food,
        date: now.subtract(const Duration(hours: 2)),
        note: 'Morning oat latte',
      ),
      Expense(
        id: 'exp-2',
        title: "Trader Joe's Market",
        amount: 64.20,
        category: ExpenseCategory.groceries,
        date: now.subtract(const Duration(days: 1)),
        note: 'Weekly groceries',
      ),
      Expense(
        id: 'exp-3',
        title: 'SoHo Bistro Dinner',
        amount: 128.40,
        category: ExpenseCategory.dining,
        date: now.subtract(const Duration(days: 1, hours: 5)),
        note: 'Split 3 ways with Liam & Noah',
        splitFriendIds: const ['f-liam', 'f-noah'],
      ),
      Expense(
        id: 'exp-4',
        title: 'Uber City Ride',
        amount: 22.80,
        category: ExpenseCategory.travel,
        date: now.subtract(const Duration(days: 2)),
      ),
    ];

    _friends = [
      const FriendBalance(
        id: 'f-liam',
        name: 'Liam',
        initials: 'LM',
        netBalance: 142.00,
      ),
      const FriendBalance(
        id: 'f-zoe',
        name: 'Zoe',
        initials: 'ZK',
        netBalance: -64.00,
      ),
      const FriendBalance(
        id: 'f-noah',
        name: 'Noah',
        initials: 'NK',
        netBalance: 106.50,
      ),
    ];

    _groups = [
      const SplitGroup(
        id: 'g-trip',
        name: 'Weekend Trip',
        icon: Icons.cabin_rounded,
        memberCount: 4,
        settledCount: 3,
        netBalance: 142.00,
      ),
      const SplitGroup(
        id: 'g-flat',
        name: 'Shared Flat',
        icon: Icons.apartment_rounded,
        memberCount: 3,
        settledCount: 1,
        netBalance: -64.00,
      ),
    ];
  }

  final ApiClient apiClient = ApiClient();
  final FirebaseAuthService firebaseAuth = FirebaseAuthService();
  final PushNotificationService pushNotifications = PushNotificationService();
  bool _backendConnected = false;

  double _monthlyCap = 2400.00;
  String _userName = 'Maya Chen';
  String _userEmail = 'maya.chen@veloce.app';
  String _currencySymbol = '\$';
  bool _alertsEnabled = true;
  bool _biometricLock = false;
  bool _isAuthenticated = false;
  bool _needsSmartSetup = false;
  bool _promptedUpiAccess = false;
  ThemeMode _themeMode = ThemeMode.dark;
  Set<ExpenseCategory> _focusCategories = {
    ExpenseCategory.food,
    ExpenseCategory.groceries,
    ExpenseCategory.dining,
  };
  late List<Expense> _expenses;
  late List<FriendBalance> _friends;
  late List<SplitGroup> _groups;

  double get monthlyCap => _monthlyCap;
  String get userName => _userName;
  String get userEmail => _userEmail;
  String get currencySymbol => _currencySymbol;
  bool get alertsEnabled => _alertsEnabled;
  bool get biometricLock => _biometricLock;
  bool get isAuthenticated => _isAuthenticated;
  bool get needsSmartSetup => _needsSmartSetup;
  bool get promptedUpiAccess => _promptedUpiAccess;
  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  bool get backendConnected => _backendConnected;
  String get backendUrl => apiClient.baseUrl;
  Set<ExpenseCategory> get focusCategories =>
      Set.unmodifiable(_focusCategories);

  String get userInitials {
    final parts = _userName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'VF';
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
  List<Expense> get expenses => List.unmodifiable(_expenses);
  List<FriendBalance> get friends => List.unmodifiable(_friends);
  List<SplitGroup> get groups => List.unmodifiable(_groups);

  /// Total personal spending (using your share for split expenses).
  double get totalSpent =>
      _expenses.fold(0.0, (sum, item) => sum + item.myShare);

  double get remainingBalance => (_monthlyCap - totalSpent).clamp(0.0, _monthlyCap);

  double get spentRatio =>
      _monthlyCap <= 0 ? 0 : (totalSpent / _monthlyCap).clamp(0.0, 1.0);

  int get daysLeftInMonth {
    final now = DateTime.now();
    final nextMonth = DateTime(now.year, now.month + 1, 1);
    final lastDay = nextMonth.subtract(const Duration(days: 1)).day;
    return (lastDay - now.day + 1).clamp(1, 31);
  }

  double get dailySafeToSpend => remainingBalance / daysLeftInMonth;

  double get totalOwedToYou => _friends
      .where((f) => f.netBalance > 0)
      .fold(0.0, (sum, f) => sum + f.netBalance);

  double get totalYouOwe => _friends
      .where((f) => f.netBalance < 0)
      .fold(0.0, (sum, f) => sum + f.netBalance.abs());

  Future<bool> connectBackend(String url) async {
    apiClient.setBaseUrl(url);
    final ok = await apiClient.checkHealth();
    _backendConnected = ok;
    if (ok) {
      await syncFromBackend();
    }
    notifyListeners();
    return ok;
  }

  Future<void> syncFromBackend() async {
    final data = await apiClient.fetchState();
    if (data == null) return;

    final profile = data['profile'] as Map<String, dynamic>?;
    if (profile != null) {
      _userName = (profile['name']?.toString() ?? _userName);
      _userEmail = (profile['email']?.toString() ?? _userEmail);
      final cap = (profile['monthlyCap'] as num?)?.toDouble();
      if (cap != null && cap > 0) _monthlyCap = cap;
      final sym = profile['currencySymbol']?.toString();
      if (sym != null && sym.isNotEmpty) _currencySymbol = sym;
    }

    final rawExpenses = data['expenses'] as List<dynamic>?;
    if (rawExpenses != null) {
      _expenses = rawExpenses.whereType<Map<String, dynamic>>().map((e) {
        final catName = e['category']?.toString() ?? 'other';
        final cat = ExpenseCategory.values.firstWhere(
          (c) => c.name == catName,
          orElse: () => ExpenseCategory.other,
        );
        return Expense(
          id: e['id']?.toString() ?? '',
          title: e['title']?.toString() ?? cat.label,
          amount: (e['amount'] as num?)?.toDouble() ?? 0.0,
          category: cat,
          date: DateTime.tryParse(e['date']?.toString() ?? '') ?? DateTime.now(),
          note: e['note']?.toString() ?? '',
          splitFriendIds: (e['splitFriendIds'] as List<dynamic>?)
                  ?.map((x) => x.toString())
                  .toList() ??
              const [],
          paidByMe: e['paidByMe'] as bool? ?? true,
          receiptUrl: e['receiptUrl']?.toString() ?? '',
        );
      }).toList();
    }

    final rawFriends = data['friends'] as List<dynamic>?;
    if (rawFriends != null) {
      _friends = rawFriends.whereType<Map<String, dynamic>>().map((f) {
        return FriendBalance(
          id: f['id']?.toString() ?? '',
          name: f['name']?.toString() ?? 'Friend',
          initials: f['initials']?.toString() ?? 'FR',
          netBalance: (f['netBalance'] as num?)?.toDouble() ?? 0.0,
        );
      }).toList();
    }

    notifyListeners();
  }

  void updateMonthlyCap(double newCap) {
    if (newCap <= 0) return;
    _monthlyCap = newCap;
    notifyListeners();
    apiClient.syncProfile(monthlyCap: newCap);
  }

  void updateCurrencySymbol(String symbol) {
    _currencySymbol = symbol;
    notifyListeners();
    apiClient.syncProfile(currencySymbol: symbol);
  }

  void setAlertsEnabled(bool value) {
    _alertsEnabled = value;
    notifyListeners();
  }

  void setBiometricLock(bool value) {
    _biometricLock = value;
    notifyListeners();
  }

  void signIn({required String email}) {
    _userEmail = email.trim();
    if (_userName.isEmpty) {
      _userName = email.split('@').first;
    }
    _isAuthenticated = true;
    _needsSmartSetup = false;
    notifyListeners();
  }

  void signUp({required String name, required String email}) {
    _userName = name.trim().isEmpty ? 'Alex Rivera' : name.trim();
    _userEmail = email.trim();
    _isAuthenticated = true;
    _needsSmartSetup = true;
    notifyListeners();
  }

  void skipOnboarding() {
    _isAuthenticated = true;
    _needsSmartSetup = false;
    notifyListeners();
  }

  void completeSmartSetup({
    required double monthlyCap,
    required String currencySymbol,
    required Set<ExpenseCategory> focusCategories,
  }) {
    if (monthlyCap > 0) _monthlyCap = monthlyCap;
    _currencySymbol = currencySymbol;
    if (focusCategories.isNotEmpty) {
      _focusCategories = Set.of(focusCategories);
    }
    _needsSmartSetup = false;
    notifyListeners();
  }

  void signOut() {
    _isAuthenticated = false;
    _needsSmartSetup = false;
    firebaseAuth.signOut();
    notifyListeners();
  }

  void markUpiAccessPrompted() {
    _promptedUpiAccess = true;
  }

  void setDarkMode(bool isDark) {
    _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }

  void toggleThemeMode() {
    _themeMode =
        _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
  }

  void addExpense({
    required String title,
    required double amount,
    required ExpenseCategory category,
    String note = '',
    List<String> splitFriendIds = const [],
    bool paidByMe = true,
    String localReceiptPath = '',
  }) {
    if (amount <= 0) return;

    final expense = Expense(
      id: 'exp-${DateTime.now().microsecondsSinceEpoch}',
      title: title.trim().isEmpty ? category.label : title.trim(),
      amount: amount,
      category: category,
      date: DateTime.now(),
      note: note.trim(),
      splitFriendIds: List.unmodifiable(splitFriendIds),
      paidByMe: paidByMe,
    );

    _expenses = [expense, ..._expenses];
    _persistExpenseWithOptionalReceipt(expense, localReceiptPath);

    // Update friend balances when the expense is split.
    if (splitFriendIds.isNotEmpty) {
      final share = expense.perPersonShare;
      _friends = _friends.map((friend) {
        if (!splitFriendIds.contains(friend.id)) return friend;
        final delta = paidByMe ? share : -share;
        return friend.copyWith(netBalance: friend.netBalance + delta);
      }).toList();
    }

    notifyListeners();
  }

  Future<void> _persistExpenseWithOptionalReceipt(
    Expense expense,
    String localReceiptPath,
  ) async {
    String receiptUrl = '';
    if (localReceiptPath.isNotEmpty) {
      receiptUrl = await apiClient.uploadReceipt(localReceiptPath);
    }
    await apiClient.createExpense(
      title: expense.title,
      amount: expense.amount,
      category: expense.category,
      note: expense.note,
      splitFriendIds: expense.splitFriendIds,
      paidByMe: expense.paidByMe,
      receiptUrl: receiptUrl,
    );
  }

  void deleteExpense(String id) {
    _expenses = _expenses.where((e) => e.id != id).toList();
    notifyListeners();
    apiClient.deleteExpense(id);
  }

  void settleFriend(String friendId) {
    _friends = _friends
        .map((f) => f.id == friendId ? f.copyWith(netBalance: 0) : f)
        .toList();
    notifyListeners();
    apiClient.settleFriend(friendId);
  }

  void addFriend(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;

    final parts = trimmed.split(RegExp(r'\s+'));
    final initials = parts.length >= 2
        ? '${parts.first[0]}${parts.last[0]}'.toUpperCase()
        : trimmed.substring(0, trimmed.length >= 2 ? 2 : 1).toUpperCase();

    _friends = [
      ..._friends,
      FriendBalance(
        id: 'f-${DateTime.now().microsecondsSinceEpoch}',
        name: trimmed,
        initials: initials,
        netBalance: 0,
      ),
    ];
    notifyListeners();
  }

  void addGroup(String name, int memberCount) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;

    _groups = [
      ..._groups,
      SplitGroup(
        id: 'g-${DateTime.now().microsecondsSinceEpoch}',
        name: trimmed,
        icon: Icons.groups_rounded,
        memberCount: memberCount.clamp(2, 20),
        settledCount: 0,
        netBalance: 0,
      ),
    ];
    notifyListeners();
  }
}
