import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/app_strings.dart';
import '../models/expense.dart';
import '../models/split_models.dart';
import '../services/api_client.dart';
import '../services/firebase_auth_service.dart';
import '../services/push_notification_service.dart';

/// Central in-memory state for expenses, monthly budget cap, and split balances.
class AppState extends ChangeNotifier {
  AppState() {
    _expenses = [];
    _friends = [];
    _groups = [];
  }

  final ApiClient apiClient = ApiClient();
  final FirebaseAuthService firebaseAuth = FirebaseAuthService();
  final PushNotificationService pushNotifications = PushNotificationService();
  bool _backendConnected = false;

  double _monthlyCap = 2400.00;
  String _userName = 'User';
  String _userEmail = '';
  String _username = '';
  String _avatarUrl = '';
  String _currencySymbol = '\$';
  String _languageCode = 'en';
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
  List<SavingsGoal> _goals = [];
  List<GroupChatMessage> _groupMessages = [];
  List<AppNotificationItem> _notifications = [];
  List<Map<String, dynamic>> _pendingSync = [];
  Map<String, String> _localReceiptCache = {};
  Map<String, double> _categoryLimits = {
    'Dining': 500,
    'Food & Drink': 300,
    'Groceries': 600,
    'Travel': 300,
  };

  Map<String, double> get categoryLimits => Map.unmodifiable(_categoryLimits);

  double spentForCategoryName(String name) {
    final lower = name.trim().toLowerCase();
    return _expenses.where((e) {
      return e.category.label.toLowerCase() == lower ||
          e.category.name.toLowerCase() == lower;
    }).fold(0.0, (sum, e) => sum + e.myShare);
  }

  void setCategoryLimit(String name, double limit) {
    final trimmed = name.trim();
    if (trimmed.isEmpty || limit <= 0) return;
    _categoryLimits = {..._categoryLimits, trimmed: limit};
    notifyListeners();
    _saveLocalData();
  }

  double get monthlyCap => _monthlyCap;
  String get userName => _userName;
  String get userEmail => _userEmail;
  String get username => _username;
  String get avatarUrl => _avatarUrl;
  String get currencySymbol => _currencySymbol;
  String get languageCode => _languageCode;
  AppStrings get strings => AppStrings.of(_languageCode);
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
  List<SavingsGoal> get goals => List.unmodifiable(_goals);
  List<GroupChatMessage> messagesForGroup(String groupId) =>
      _groupMessages.where((m) => m.groupId == groupId).toList();
  List<AppNotificationItem> get notifications =>
      List.unmodifiable(_notifications);
  int get unreadNotificationsCount =>
      _notifications.where((n) => !n.read).length;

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

  /// Real financial health score breakdown (0-100) from setup & spending stats.
  List<({String label, int points, int maxPoints, bool done})>
      get healthScoreBreakdown {
    final signedIn = _userEmail.isNotEmpty;
    final hasAvatar = _avatarUrl.isNotEmpty;
    final hasCap = _monthlyCap > 0;

    final int trackingPts = _expenses.length >= 3
        ? 20
        : (_expenses.isNotEmpty ? 10 : 0);

    final double rawRatio = _monthlyCap <= 0 ? 0 : totalSpent / _monthlyCap;
    final int disciplinePts;
    if (_expenses.isEmpty) {
      disciplinePts = 0;
    } else if (rawRatio <= 0.70) {
      disciplinePts = 30;
    } else if (rawRatio <= 0.85) {
      disciplinePts = 24;
    } else if (rawRatio <= 1.00) {
      disciplinePts = 15;
    } else {
      disciplinePts = 5;
    }

    final int splitPts = _friends.isEmpty
        ? 5
        : (totalYouOwe == 0 ? 10 : 4);

    return [
      (
        label: 'Account Signed In',
        points: signedIn ? 15 : 0,
        maxPoints: 15,
        done: signedIn,
      ),
      (
        label: 'Profile Photo Uploaded',
        points: hasAvatar ? 10 : 0,
        maxPoints: 10,
        done: hasAvatar,
      ),
      (
        label: 'Monthly Budget Cap Set',
        points: hasCap ? 15 : 0,
        maxPoints: 15,
        done: hasCap,
      ),
      (
        label: 'Expense Tracking (3+ logged)',
        points: trackingPts,
        maxPoints: 20,
        done: _expenses.length >= 3,
      ),
      (
        label: 'Budget Discipline',
        points: disciplinePts,
        maxPoints: 30,
        done: _expenses.isNotEmpty && rawRatio <= 0.85,
      ),
      (
        label: 'Split Settlement Hygiene',
        points: splitPts,
        maxPoints: 10,
        done: _friends.isNotEmpty && totalYouOwe == 0,
      ),
    ];
  }

  int get healthScore =>
      healthScoreBreakdown.fold(0, (sum, item) => sum + item.points);

  double get totalYouOwe => _friends
      .where((f) => f.netBalance < 0)
      .fold(0.0, (sum, f) => sum + f.netBalance.abs());

  Future<bool> connectBackend(String url) async {
    apiClient.setBaseUrl(url);
    final ok = await apiClient.checkHealth();
    _backendConnected = ok;
    if (ok) {
      if (_avatarUrl.startsWith('http://') ||
          _avatarUrl.startsWith('https://')) {
        if (_userEmail.isNotEmpty) {
          await apiClient.syncUserAvatar(_userEmail, _avatarUrl);
        }
      }
      await _flushPendingSync();
      await syncFromBackend();
    }
    notifyListeners();
    return ok;
  }

  Future<void> _enqueueSync(Map<String, dynamic> op) async {
    _pendingSync = [..._pendingSync, op];
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_pendingSyncPrefKey, jsonEncode(_pendingSync));
    } catch (_) {}
  }

  Future<void> _flushPendingSync() async {
    if (_pendingSync.isEmpty) return;
    final remaining = <Map<String, dynamic>>[];
    for (final op in _pendingSync) {
      bool ok = false;
      switch (op['type']) {
        case 'expense':
          final cat = ExpenseCategory.values.firstWhere(
            (c) => c.name == op['category'],
            orElse: () => ExpenseCategory.other,
          );
          String url = op['receiptUrl']?.toString() ?? '';
          final localPath = op['localReceiptPath']?.toString() ?? '';
          if (url.isEmpty && localPath.isNotEmpty) {
            url = await apiClient.uploadReceipt(localPath);
          }
          ok = await apiClient.createExpense(
            title: op['title']?.toString() ?? 'Expense',
            amount: (op['amount'] as num?)?.toDouble() ?? 0.0,
            category: cat,
            note: op['note']?.toString() ?? '',
            splitFriendIds: (op['splitFriendIds'] as List<dynamic>?)
                    ?.map((e) => e.toString())
                    .toList() ??
                const [],
            paidByMe: op['paidByMe'] as bool? ?? true,
            receiptUrl: url,
          );
        case 'friend':
          ok = await apiClient.addFriend(op['name']?.toString() ?? '');
        case 'group':
          ok = await apiClient.addGroup(
            op['name']?.toString() ?? '',
            (op['memberCount'] as num?)?.toInt() ?? 2,
          );
        case 'delete_group':
          ok = await apiClient.deleteGroup(op['id']?.toString() ?? '');
        case 'group_message':
          ok = await apiClient.sendGroupMessage(
            op['groupId']?.toString() ?? '',
            op['senderName']?.toString() ?? _userName,
            op['text']?.toString() ?? '',
          );
        case 'goal':
          ok = await apiClient.addGoal(
            op['title']?.toString() ?? '',
            (op['targetAmount'] as num?)?.toDouble() ?? 1000.0,
          );
      }
      if (!ok) remaining.add(op);
    }
    _pendingSync = remaining;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_pendingSyncPrefKey, jsonEncode(_pendingSync));
    } catch (_) {}
  }

  Future<void> syncFromBackend() async {
    final data = await apiClient.fetchState();
    if (data == null) return;

    final profile = data['profile'] as Map<String, dynamic>?;
    if (profile != null) {
      if (_userEmail.isEmpty) {
        final remoteName = profile['name']?.toString() ?? '';
        final remoteEmail = profile['email']?.toString() ?? '';
        if (remoteName.isNotEmpty && remoteName != 'Maya Chen') {
          _userName = remoteName;
        }
        if (remoteEmail.isNotEmpty && remoteEmail != 'maya.chen@veloce.app') {
          _userEmail = remoteEmail;
        }
      }
      final cap = (profile['monthlyCap'] as num?)?.toDouble();
      if (cap != null && cap > 0) _monthlyCap = cap;
      final sym = profile['currencySymbol']?.toString();
      if (sym != null && sym.isNotEmpty) _currencySymbol = sym;
    }

    final rawExpenses = data['expenses'] as List<dynamic>?;
    if (rawExpenses != null && rawExpenses.isNotEmpty) {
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
          groupId: e['groupId']?.toString() ?? '',
          groupName: e['groupName']?.toString() ?? '',
        );
      }).toList();
    }

    final rawFriends = data['friends'] as List<dynamic>?;
    if (rawFriends != null && rawFriends.isNotEmpty) {
      _friends = rawFriends.whereType<Map<String, dynamic>>().map((f) {
        return FriendBalance(
          id: f['id']?.toString() ?? '',
          name: f['name']?.toString() ?? 'Friend',
          initials: f['initials']?.toString() ?? 'FR',
          netBalance: (f['netBalance'] as num?)?.toDouble() ?? 0.0,
          avatarUrl: f['avatarUrl']?.toString() ?? '',
        );
      }).toList();
    }

    final pendingDeletedGroupIds = _pendingSync
        .where((op) => op['type'] == 'delete_group')
        .map((op) => op['id']?.toString() ?? '')
        .toSet();
    final rawGroups = data['groups'] as List<dynamic>?;
    if (rawGroups != null) {
      final prevGroups = {for (final g in _groups) g.id: g};
      _groups = rawGroups
          .whereType<Map<String, dynamic>>()
          .where((g) => !pendingDeletedGroupIds.contains(g['id']?.toString()))
          .map((g) {
        final id = g['id']?.toString() ?? '';
        final remoteMembers = (g['memberIds'] as List<dynamic>?)
                ?.map((x) => x.toString())
                .toList() ??
            const <String>[];
        final local = prevGroups[id];
        final mergedMembers = remoteMembers.isNotEmpty
            ? remoteMembers
            : (local?.memberIds ?? const <String>[]);
        return SplitGroup(
          id: id,
          name: g['name']?.toString() ?? 'Group',
          icon: Icons.groups_rounded,
          memberCount: mergedMembers.isNotEmpty
              ? mergedMembers.length + 1
              : ((g['memberCount'] as num?)?.toInt() ?? 2),
          settledCount: (g['settledCount'] as num?)?.toInt() ?? 0,
          netBalance: (g['netBalance'] as num?)?.toDouble() ?? 0.0,
          memberIds: mergedMembers,
          adminName: (g['adminName']?.toString().isNotEmpty ?? false)
              ? g['adminName'].toString()
              : (local?.adminName ?? _userName),
          avatarUrl: (g['avatarUrl']?.toString().isNotEmpty ?? false)
              ? g['avatarUrl'].toString()
              : (local?.avatarUrl ?? ''),
        );
      }).toList();
    }

    final rawGoals = data['goals'] as List<dynamic>?;
    if (rawGoals != null && rawGoals.isNotEmpty) {
      _goals = rawGoals.whereType<Map<String, dynamic>>().map((g) {
        return SavingsGoal(
          id: g['id']?.toString() ?? '',
          title: g['title']?.toString() ?? 'Goal',
          savedAmount: (g['savedAmount'] as num?)?.toDouble() ?? 0.0,
          targetAmount: (g['targetAmount'] as num?)?.toDouble() ?? 1000.0,
        );
      }).toList();
    }

    notifyListeners();
    _saveLocalData();
    await refreshFriendAvatars();
  }

  Future<void> refreshFriendAvatars() async {
    if (_friends.isEmpty) return;
    final avatars = await apiClient
        .fetchAvatarsByNames(_friends.map((f) => f.name).toList());
    if (avatars.isEmpty) return;
    bool changed = false;
    _friends = _friends.map((f) {
      final remote = avatars[f.name.toLowerCase()] ?? '';
      if (remote.isNotEmpty && remote != f.avatarUrl) {
        changed = true;
        return f.copyWith(avatarUrl: remote);
      }
      return f;
    }).toList();
    if (changed) {
      notifyListeners();
      _saveLocalData();
    }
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
    _saveStringPref(_currencyPrefKey, symbol);
  }

  void updateLanguageCode(String code) {
    _languageCode = code;
    notifyListeners();
    _saveStringPref(_langPrefKey, code);
  }

  Future<void> _saveStringPref(String key, String value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, value);
    } catch (_) {}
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
    if (_userName.isEmpty || _userName == 'User') {
      _userName = email.split('@').first;
    }
    _isAuthenticated = true;
    _needsSmartSetup = false;
    notifyListeners();
    _saveAuthSession();
    _ensureUsernameRegistered();
  }

  void signUp({required String name, required String email}) {
    _userName = name.trim().isEmpty ? 'User' : name.trim();
    _userEmail = email.trim();
    _isAuthenticated = true;
    _needsSmartSetup = true;
    notifyListeners();
    _saveAuthSession();
    apiClient.signUp(_userName, _userEmail);
    _ensureUsernameRegistered();
  }

  void restoreAuthSession() {
    final user = firebaseAuth.currentUser;
    if (user == null) return;
    _userName = user.name;
    _userEmail = user.email;
    _isAuthenticated = true;
    _needsSmartSetup = false;
    notifyListeners();
    _saveAuthSession();
    _ensureUsernameRegistered();
  }

  static const _nativeChannel =
      MethodChannel('com.example.expense_split_app/native_bridge');

  Future<void> _ensureUsernameRegistered() async {
    if (_userEmail.isEmpty) return;
    if (_username.isEmpty) {
      final base = _userEmail
          .split('@')
          .first
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9_]'), '');
      _username = base.isEmpty ? 'user' : base;
      notifyListeners();
    }
    final res = await apiClient.registerUser(
      name: _userName,
      email: _userEmail,
    );
    if (res.username.isNotEmpty) {
      _username = res.username;
      notifyListeners();
      _saveStringPref(_usernamePrefKey, _username);
    }
  }

  Future<bool> updateUsername(String desired) async {
    final clean = desired
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'^@+'), '')
        .replaceAll(RegExp(r'[^a-z0-9_]'), '');
    if (clean.length < 3) return false;
    final res = await apiClient.registerUser(
      name: _userName,
      email: _userEmail,
      username: clean,
    );
    if (res.conflict) return false;
    _username = res.username.isNotEmpty ? res.username : clean;
    notifyListeners();
    _saveStringPref(_usernamePrefKey, _username);
    return true;
  }

  Future<void> shareInvite(String friendName) async {
    final handle = _username.isNotEmpty
        ? _username
        : _userEmail.split('@').first;
    final inviteUrl = Uri.parse('https://expense-split-backend-3h5w.onrender.com/invite')
        .replace(queryParameters: {
      if (handle.isNotEmpty) 'by': handle,
      if (friendName.trim().isNotEmpty) 'friend': friendName.trim(),
    }).toString();
    final message =
        'Hey ${friendName.trim().isNotEmpty ? friendName.trim() : 'there'}! '
        'I added you on Expense & Split to share our bills. '
        'Join & search my handle @${handle.isNotEmpty ? handle : 'friend'}: $inviteUrl';
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        await _nativeChannel.invokeMethod<void>('shareText', {'text': message});
      } catch (_) {}
    }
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
    _avatarUrl = '';
    firebaseAuth.signOut();
    notifyListeners();
    _clearAuthSession();
  }

  Future<bool> uploadProfileAvatar(String localFilePath) async {
    final url = await apiClient.uploadAvatar(localFilePath);
    if (url.isEmpty) return false;
    _avatarUrl = url;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_avatarPrefKey, url);
    } catch (_) {}
    apiClient.syncUserAvatar(_userEmail, url);
    return true;
  }

  void markUpiAccessPrompted() {
    _promptedUpiAccess = true;
  }

  static const _themePrefKey = 'veloce_theme_mode';
  static const _authPrefKey = 'veloce_is_authenticated';
  static const _namePrefKey = 'veloce_user_name';
  static const _emailPrefKey = 'veloce_user_email';
  static const _usernamePrefKey = 'veloce_username';
  static const _avatarPrefKey = 'veloce_avatar_url';
  static const _currencyPrefKey = 'veloce_currency_symbol';
  static const _langPrefKey = 'veloce_language_code';
  static const _expensesPrefKey = 'veloce_expenses_json';
  static const _friendsPrefKey = 'veloce_friends_json';
  static const _groupsPrefKey = 'veloce_groups_json';
  static const _goalsPrefKey = 'veloce_goals_json';
  static const _categoryLimitsPrefKey = 'veloce_category_limits_json';
  static const _pendingSyncPrefKey = 'veloce_pending_sync_json';
  static const _receiptCachePrefKey = 'veloce_receipt_cache_json';
  static const _groupMessagesPrefKey = 'veloce_group_messages_json';

  String localPathForReceipt(String receiptUrl) {
    final cached = _localReceiptCache[receiptUrl];
    if (cached != null && cached.isNotEmpty) return cached;
    return receiptUrl;
  }

  Future<void> loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedTheme = prefs.getString(_themePrefKey);
      if (savedTheme == 'light') {
        _themeMode = ThemeMode.light;
      } else if (savedTheme == 'dark') {
        _themeMode = ThemeMode.dark;
      }
      final savedCurrency = prefs.getString(_currencyPrefKey);
      if (savedCurrency != null && savedCurrency.isNotEmpty) {
        _currencySymbol = savedCurrency;
      }
      final savedLang = prefs.getString(_langPrefKey);
      if (savedLang != null && savedLang.isNotEmpty) {
        _languageCode = savedLang;
      }
      final savedAuth = prefs.getBool(_authPrefKey) ?? false;
      if (savedAuth) {
        _isAuthenticated = true;
        _needsSmartSetup = false;
        final savedName = prefs.getString(_namePrefKey);
        final savedEmail = prefs.getString(_emailPrefKey);
        final savedUsername = prefs.getString(_usernamePrefKey);
        final savedAvatar = prefs.getString(_avatarPrefKey);
        if (savedName != null && savedName.isNotEmpty) _userName = savedName;
        if (savedEmail != null && savedEmail.isNotEmpty) _userEmail = savedEmail;
        if (savedUsername != null && savedUsername.isNotEmpty) {
          _username = savedUsername;
        }
        if (savedAvatar != null && savedAvatar.isNotEmpty) _avatarUrl = savedAvatar;
      }

      final rawExp = prefs.getString(_expensesPrefKey);
      if (rawExp != null && rawExp.isNotEmpty) {
        final list = jsonDecode(rawExp) as List<dynamic>;
        _expenses = list.whereType<Map<String, dynamic>>().map((e) {
          final catName = e['category']?.toString() ?? 'other';
          final cat = ExpenseCategory.values.firstWhere(
            (c) => c.name == catName,
            orElse: () => ExpenseCategory.other,
          );
          return Expense(
            id: e['id']?.toString() ?? '',
            title: e['title']?.toString() ?? 'Expense',
            amount: (e['amount'] as num?)?.toDouble() ?? 0.0,
            category: cat,
            date: DateTime.tryParse(e['date']?.toString() ?? '') ??
                DateTime.now(),
            note: e['note']?.toString() ?? '',
            splitFriendIds: (e['splitFriendIds'] as List<dynamic>?)
                    ?.map((id) => id.toString())
                    .toList() ??
                const [],
            paidByMe: e['paidByMe'] as bool? ?? true,
            receiptUrl: e['receiptUrl']?.toString() ?? '',
            groupId: e['groupId']?.toString() ?? '',
            groupName: e['groupName']?.toString() ?? '',
          );
        }).toList();
      }

      final rawFriends = prefs.getString(_friendsPrefKey);
      if (rawFriends != null && rawFriends.isNotEmpty) {
        final list = jsonDecode(rawFriends) as List<dynamic>;
        _friends = list.whereType<Map<String, dynamic>>().map((f) {
          return FriendBalance(
            id: f['id']?.toString() ?? '',
            name: f['name']?.toString() ?? 'Friend',
            initials: f['initials']?.toString() ?? 'FR',
            netBalance: (f['netBalance'] as num?)?.toDouble() ?? 0.0,
            avatarUrl: f['avatarUrl']?.toString() ?? '',
          );
        }).toList();
      }

      final rawGroups = prefs.getString(_groupsPrefKey);
      if (rawGroups != null && rawGroups.isNotEmpty) {
        final list = jsonDecode(rawGroups) as List<dynamic>;
        _groups = list.whereType<Map<String, dynamic>>().map((g) {
          return SplitGroup(
            id: g['id']?.toString() ?? '',
            name: g['name']?.toString() ?? 'Group',
            icon: Icons.groups_rounded,
            memberCount: (g['memberCount'] as num?)?.toInt() ?? 2,
            settledCount: (g['settledCount'] as num?)?.toInt() ?? 0,
            netBalance: (g['netBalance'] as num?)?.toDouble() ?? 0.0,
            memberIds: (g['memberIds'] as List<dynamic>?)
                    ?.map((e) => e.toString())
                    .toList() ??
                const [],
            adminName: g['adminName']?.toString() ?? _userName,
            avatarUrl: g['avatarUrl']?.toString() ?? '',
          );
        }).toList();
      }

      final rawLimits = prefs.getString(_categoryLimitsPrefKey);
      if (rawLimits != null && rawLimits.isNotEmpty) {
        final decoded = jsonDecode(rawLimits) as Map<String, dynamic>;
        _categoryLimits = decoded.map(
          (k, v) => MapEntry(k, (v as num?)?.toDouble() ?? 300),
        );
      }

      final rawGoals = prefs.getString(_goalsPrefKey);
      if (rawGoals != null && rawGoals.isNotEmpty) {
        final list = jsonDecode(rawGoals) as List<dynamic>;
        _goals = list.whereType<Map<String, dynamic>>().map((g) {
          return SavingsGoal(
            id: g['id']?.toString() ?? '',
            title: g['title']?.toString() ?? 'Goal',
            savedAmount: (g['savedAmount'] as num?)?.toDouble() ?? 0.0,
            targetAmount: (g['targetAmount'] as num?)?.toDouble() ?? 1000.0,
          );
        }).toList();
      }

      final rawPending = prefs.getString(_pendingSyncPrefKey);
      if (rawPending != null && rawPending.isNotEmpty) {
        final list = jsonDecode(rawPending) as List<dynamic>;
        _pendingSync = list.whereType<Map<String, dynamic>>().toList();
      }

      final rawCache = prefs.getString(_receiptCachePrefKey);
      if (rawCache != null && rawCache.isNotEmpty) {
        final map = jsonDecode(rawCache) as Map<String, dynamic>;
        _localReceiptCache = map.map((k, v) => MapEntry(k, v.toString()));
      }

      final rawMsgs = prefs.getString(_groupMessagesPrefKey);
      if (rawMsgs != null && rawMsgs.isNotEmpty) {
        final list = jsonDecode(rawMsgs) as List<dynamic>;
        _groupMessages = list.whereType<Map<String, dynamic>>().map((m) {
          return GroupChatMessage(
            id: m['id']?.toString() ?? '',
            groupId: m['groupId']?.toString() ?? '',
            senderName: m['senderName']?.toString() ?? 'You',
            text: m['text']?.toString() ?? '',
            createdAt: DateTime.tryParse(m['createdAt']?.toString() ?? '') ??
                DateTime.now(),
          );
        }).toList();
      }
      notifyListeners();
    } catch (_) {
      // Ignore storage errors in tests or unsupported environments.
    }
  }

  Future<void> _saveAuthSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_authPrefKey, true);
      await prefs.setString(_namePrefKey, _userName);
      await prefs.setString(_emailPrefKey, _userEmail);
    } catch (_) {
      // Ignore storage errors in tests or unsupported environments.
    }
  }

  Future<void> _clearAuthSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_authPrefKey, false);
      await prefs.remove(_namePrefKey);
      await prefs.remove(_emailPrefKey);
      await prefs.remove(_avatarPrefKey);
    } catch (_) {
      // Ignore storage errors in tests or unsupported environments.
    }
  }

  Future<void> _saveLocalData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _expensesPrefKey,
        jsonEncode(_expenses
            .map((e) => {
                  'id': e.id,
                  'title': e.title,
                  'amount': e.amount,
                  'category': e.category.name,
                  'date': e.date.toIso8601String(),
                  'note': e.note,
                  'splitFriendIds': e.splitFriendIds,
                  'paidByMe': e.paidByMe,
                  'receiptUrl': e.receiptUrl,
                  'groupId': e.groupId,
                  'groupName': e.groupName,
                })
            .toList()),
      );
      await prefs.setString(
        _friendsPrefKey,
        jsonEncode(_friends
            .map((f) => {
                  'id': f.id,
                  'name': f.name,
                  'initials': f.initials,
                  'netBalance': f.netBalance,
                  'avatarUrl': f.avatarUrl,
                })
            .toList()),
      );
      await prefs.setString(
        _groupsPrefKey,
        jsonEncode(_groups
            .map((g) => {
                  'id': g.id,
                  'name': g.name,
                  'memberCount': g.memberCount,
                  'settledCount': g.settledCount,
                  'netBalance': g.netBalance,
                  'memberIds': g.memberIds,
                  'adminName': g.adminName,
                  'avatarUrl': g.avatarUrl,
                })
            .toList()),
      );
      await prefs.setString(
        _categoryLimitsPrefKey,
        jsonEncode(_categoryLimits),
      );
      await prefs.setString(
        _goalsPrefKey,
        jsonEncode(_goals
            .map((g) => {
                  'id': g.id,
                  'title': g.title,
                  'savedAmount': g.savedAmount,
                  'targetAmount': g.targetAmount,
                })
            .toList()),
      );
      await prefs.setString(
        _groupMessagesPrefKey,
        jsonEncode(_groupMessages
            .map((m) => {
                  'id': m.id,
                  'groupId': m.groupId,
                  'senderName': m.senderName,
                  'text': m.text,
                  'createdAt': m.createdAt.toIso8601String(),
                })
            .toList()),
      );
    } catch (_) {}
  }

  Future<void> _saveThemeMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _themePrefKey,
        _themeMode == ThemeMode.dark ? 'dark' : 'light',
      );
    } catch (_) {
      // Ignore storage errors in tests or unsupported environments.
    }
  }

  void setDarkMode(bool isDark) {
    _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
    _saveThemeMode();
  }

  void toggleThemeMode() {
    _themeMode =
        _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
    _saveThemeMode();
  }

  void addExpense({
    required String title,
    required double amount,
    required ExpenseCategory category,
    String note = '',
    List<String> splitFriendIds = const [],
    bool paidByMe = true,
    String localReceiptPath = '',
    String groupId = '',
    String groupName = '',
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
      receiptUrl: localReceiptPath,
      groupId: groupId,
      groupName: groupName,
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
    _saveLocalData();

    // Real notification scenarios (Budget threshold & Split created)
    if (_alertsEnabled) {
      if (spentRatio >= 0.80) {
        final pct = (spentRatio * 100).round();
        final title = spentRatio >= 1.0 ? 'Monthly Cap Exceeded' : 'Budget Alert ($pct%)';
        final body = 'You have spent $currencySymbol${totalSpent.toStringAsFixed(0)} of your $currencySymbol${_monthlyCap.toStringAsFixed(0)} cap.';
        addNotification(category: 'Alerts', title: title, body: body);
        PushNotificationService.showSystemNotification(title: title, body: body);
      } else if (splitFriendIds.isNotEmpty) {
        final title = 'Split Added';
        final body = '${expense.title} split ${expense.totalParticipants} ways ($currencySymbol${expense.perPersonShare.toStringAsFixed(2)} each).';
        addNotification(category: 'Bills', title: title, body: body);
        PushNotificationService.showSystemNotification(title: title, body: body);
      }
    }
  }

  Future<void> _persistExpenseWithOptionalReceipt(
    Expense expense,
    String localReceiptPath,
  ) async {
    String receiptUrl = '';
    if (localReceiptPath.isNotEmpty) {
      receiptUrl = await apiClient.uploadReceipt(localReceiptPath);
      if (receiptUrl.isNotEmpty) {
        _localReceiptCache = {
          ..._localReceiptCache,
          receiptUrl: localReceiptPath,
        };
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(
            _receiptCachePrefKey,
            jsonEncode(_localReceiptCache),
          );
        } catch (_) {}
        _expenses = _expenses.map((e) {
          if (e.id != expense.id) return e;
          return Expense(
            id: e.id,
            title: e.title,
            amount: e.amount,
            category: e.category,
            date: e.date,
            note: e.note,
            splitFriendIds: e.splitFriendIds,
            paidByMe: e.paidByMe,
            receiptUrl: receiptUrl,
            groupId: e.groupId,
            groupName: e.groupName,
          );
        }).toList();
        notifyListeners();
        _saveLocalData();
      }
    }
    final ok = await apiClient.createExpense(
      title: expense.title,
      amount: expense.amount,
      category: expense.category,
      note: expense.note,
      splitFriendIds: expense.splitFriendIds,
      paidByMe: expense.paidByMe,
      receiptUrl: receiptUrl,
      groupId: expense.groupId,
      groupName: expense.groupName,
    );
    if (!ok) {
      await _enqueueSync({
        'type': 'expense',
        'title': expense.title,
        'amount': expense.amount,
        'category': expense.category.name,
        'note': expense.note,
        'splitFriendIds': expense.splitFriendIds,
        'paidByMe': expense.paidByMe,
        'receiptUrl': receiptUrl,
        'localReceiptPath': localReceiptPath,
      });
    }
  }

  void deleteExpense(String id) {
    _expenses = _expenses.where((e) => e.id != id).toList();
    notifyListeners();
    _saveLocalData();
    apiClient.deleteExpense(id);
  }

  void restoreExpense(Expense expense) {
    if (_expenses.any((e) => e.id == expense.id)) return;
    _expenses = [expense, ..._expenses]
      ..sort((a, b) => b.date.compareTo(a.date));
    notifyListeners();
    _saveLocalData();
    apiClient.createExpense(
      title: expense.title,
      amount: expense.amount,
      category: expense.category,
      note: expense.note,
      splitFriendIds: expense.splitFriendIds,
      paidByMe: expense.paidByMe,
      receiptUrl: expense.receiptUrl,
    );
  }

  void settleFriend(String friendId) {
    _friends = _friends
        .map((f) => f.id == friendId ? f.copyWith(netBalance: 0) : f)
        .toList();
    notifyListeners();
    _saveLocalData();
    apiClient.settleFriend(friendId);
  }

  void addFriend(String name, {String avatarUrl = ''}) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;

    final parts = trimmed.split(RegExp(r'\s+'));
    final initials = parts.length >= 2
        ? '${parts.first[0]}${parts.last[0]}'.toUpperCase()
        : trimmed.substring(0, trimmed.length >= 2 ? 2 : 1).toUpperCase();

    final id = 'f-${DateTime.now().microsecondsSinceEpoch}';
    _friends = [
      ..._friends,
      FriendBalance(
        id: id,
        name: trimmed,
        initials: initials,
        netBalance: 0,
        avatarUrl: avatarUrl,
      ),
    ];
    notifyListeners();
    _saveLocalData();
    apiClient.addFriend(trimmed, id: id).then((ok) {
      if (!ok) _enqueueSync({'type': 'friend', 'id': id, 'name': trimmed});
    });
    if (avatarUrl.isEmpty) {
      refreshFriendAvatars();
    }
  }

  Future<void> setFriendAvatar(String friendId, String localFilePath) async {
    if (localFilePath.isEmpty) return;
    _friends = _friends
        .map((f) => f.id == friendId ? f.copyWith(avatarUrl: localFilePath) : f)
        .toList();
    notifyListeners();
    _saveLocalData();
    final remoteUrl = await apiClient.uploadAvatar(localFilePath);
    if (remoteUrl.isNotEmpty) {
      _localReceiptCache = {
        ..._localReceiptCache,
        remoteUrl: localFilePath,
      };
      _friends = _friends
          .map((f) => f.id == friendId ? f.copyWith(avatarUrl: remoteUrl) : f)
          .toList();
      notifyListeners();
      _saveLocalData();
    }
  }

  void addGroup(
    String name,
    int memberCount, {
    List<String> memberIds = const [],
    String? adminName,
  }) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final count = memberIds.isNotEmpty
        ? memberIds.length + 1
        : memberCount.clamp(2, 20);
    final admin = (adminName != null && adminName.trim().isNotEmpty)
        ? adminName.trim()
        : _userName;

    final id = 'g-${DateTime.now().microsecondsSinceEpoch}';
    _groups = [
      ..._groups,
      SplitGroup(
        id: id,
        name: trimmed,
        icon: Icons.groups_rounded,
        memberCount: count,
        settledCount: 0,
        netBalance: 0,
        memberIds: List.unmodifiable(memberIds),
        adminName: admin,
      ),
    ];
    notifyListeners();
    _saveLocalData();
    apiClient
        .addGroup(
      trimmed,
      count,
      id: id,
      memberIds: memberIds,
      adminName: admin,
    )
        .then((ok) {
      if (!ok) _enqueueSync({'type': 'group', 'name': trimmed, 'memberCount': count});
    });
  }

  void addMemberToGroup(String groupId, String friendId) {
    _groups = _groups.map((g) {
      if (g.id != groupId || g.memberIds.contains(friendId)) return g;
      final updatedIds = [...g.memberIds, friendId];
      final updated = g.copyWith(
        memberIds: List.unmodifiable(updatedIds),
        memberCount: updatedIds.length + 1,
      );
      apiClient.addGroup(
        updated.name,
        updated.memberCount,
        id: updated.id,
        memberIds: updated.memberIds,
        adminName: updated.adminName,
        avatarUrl: updated.avatarUrl,
      );
      return updated;
    }).toList();
    notifyListeners();
    _saveLocalData();
  }

  void removeMemberFromGroup(String groupId, String friendId) {
    _groups = _groups.map((g) {
      if (g.id != groupId) return g;
      final updatedIds = g.memberIds.where((id) => id != friendId).toList();
      return g.copyWith(
        memberIds: List.unmodifiable(updatedIds),
        memberCount: updatedIds.length + 1,
      );
    }).toList();
    notifyListeners();
    _saveLocalData();
  }

  Future<void> setGroupAvatar(String groupId, String localFilePath) async {
    if (localFilePath.isEmpty) return;
    _groups = _groups
        .map((g) => g.id == groupId ? g.copyWith(avatarUrl: localFilePath) : g)
        .toList();
    notifyListeners();
    _saveLocalData();
    final remoteUrl = await apiClient.uploadAvatar(localFilePath);
    if (remoteUrl.isNotEmpty) {
      _localReceiptCache = {
        ..._localReceiptCache,
        remoteUrl: localFilePath,
      };
      SplitGroup? updatedGroup;
      _groups = _groups.map((g) {
        if (g.id != groupId) return g;
        updatedGroup = g.copyWith(avatarUrl: remoteUrl);
        return updatedGroup!;
      }).toList();
      notifyListeners();
      _saveLocalData();
      if (updatedGroup != null) {
        await apiClient.addGroup(
          updatedGroup!.name,
          updatedGroup!.memberCount,
          id: updatedGroup!.id,
          memberIds: updatedGroup!.memberIds,
          adminName: updatedGroup!.adminName,
          avatarUrl: updatedGroup!.avatarUrl,
        );
      }
    }
  }

  List<Expense> expensesForGroup(SplitGroup group) {
    return _expenses.where((e) {
      if (e.groupId == group.id) return true;
      if (e.groupId.isEmpty &&
          e.isSplit &&
          group.memberIds.isNotEmpty &&
          e.splitFriendIds.every(group.memberIds.contains)) {
        return true;
      }
      return false;
    }).toList();
  }

  double groupNetBalance(SplitGroup group) {
    final groupExpenses = expensesForGroup(group);
    if (groupExpenses.isEmpty) return group.netBalance;
    final hasAnyUnsettledMember = group.memberIds.isEmpty ||
        group.memberIds.any((id) {
          final f = _friends.where((x) => x.id == id);
          return f.isEmpty || f.first.netBalance.abs() >= 0.01;
        });
    if (!hasAnyUnsettledMember) return 0.0;
    double total = 0.0;
    for (final e in groupExpenses) {
      total += e.paidByMe ? (e.amount - e.myShare) : -e.myShare;
    }
    return total;
  }

  int groupSettledCount(SplitGroup group) {
    if (group.memberIds.isEmpty) return group.settledCount;
    final groupExpenses = expensesForGroup(group);
    if (groupExpenses.isEmpty) return group.settledCount;
    int settled = 1;
    for (final id in group.memberIds) {
      final matches = _friends.where((f) => f.id == id);
      if (matches.isNotEmpty && matches.first.netBalance.abs() < 0.01) {
        settled++;
      }
    }
    return settled.clamp(0, group.memberCount);
  }

  void deleteGroup(String groupId) {
    _groups = _groups.where((g) => g.id != groupId).toList();
    _groupMessages = _groupMessages.where((m) => m.groupId != groupId).toList();
    notifyListeners();
    _saveLocalData();
    apiClient.deleteGroup(groupId).then((ok) {
      if (!ok) _enqueueSync({'type': 'delete_group', 'id': groupId});
    });
  }

  void sendGroupMessage(String groupId, String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    _groupMessages = [
      ..._groupMessages,
      GroupChatMessage(
        id: 'msg-${DateTime.now().microsecondsSinceEpoch}',
        groupId: groupId,
        senderName: _userName,
        text: trimmed,
        createdAt: DateTime.now(),
      ),
    ];
    notifyListeners();
    _saveLocalData();
    apiClient.sendGroupMessage(groupId, _userName, trimmed).then((ok) {
      if (!ok) {
        _enqueueSync({
          'type': 'group_message',
          'groupId': groupId,
          'senderName': _userName,
          'text': trimmed,
        });
      }
    });
  }

  void addGoal(String title, double targetAmount) {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return;
    final target = targetAmount > 0 ? targetAmount : 1000.0;
    _goals = [
      SavingsGoal(
        id: 'goal-${DateTime.now().microsecondsSinceEpoch}',
        title: trimmed,
        savedAmount: 0,
        targetAmount: target,
      ),
      ..._goals,
    ];
    notifyListeners();
    _saveLocalData();
    apiClient.addGoal(trimmed, target).then((ok) {
      if (!ok) _enqueueSync({'type': 'goal', 'title': trimmed, 'targetAmount': target});
    });
  }

  void topUpGoal(String goalId, double amount) {
    _goals = _goals.map((g) {
      if (g.id != goalId) return g;
      final nextSaved = (g.savedAmount + amount).clamp(0.0, g.targetAmount);
      if (_alertsEnabled && g.savedAmount < g.targetAmount && nextSaved >= g.targetAmount) {
        final title = 'Goal Reached!';
        final body = 'You hit your ${g.title} target of $currencySymbol${g.targetAmount.toStringAsFixed(0)}.';
        addNotification(category: 'Streaks', title: title, body: body);
        PushNotificationService.showSystemNotification(title: title, body: body);
      }
      return SavingsGoal(
        id: g.id,
        title: g.title,
        savedAmount: nextSaved,
        targetAmount: g.targetAmount,
      );
    }).toList();
    notifyListeners();
    _saveLocalData();
    apiClient.topUpGoal(goalId, amount);
  }

  void addNotification({
    required String category,
    required String title,
    required String body,
  }) {
    _notifications = [
      AppNotificationItem(
        id: 'notif-${DateTime.now().microsecondsSinceEpoch}',
        category: category,
        title: title,
        body: body,
        createdAt: DateTime.now(),
      ),
      ..._notifications,
    ].take(30).toList();
    notifyListeners();
  }

  void markAllNotificationsRead() {
    _notifications = _notifications
        .map((n) => AppNotificationItem(
              id: n.id,
              category: n.category,
              title: n.title,
              body: n.body,
              createdAt: n.createdAt,
              read: true,
            ))
        .toList();
    notifyListeners();
  }
}

class GroupChatMessage {
  const GroupChatMessage({
    required this.id,
    required this.groupId,
    required this.senderName,
    required this.text,
    required this.createdAt,
  });

  final String id;
  final String groupId;
  final String senderName;
  final String text;
  final DateTime createdAt;
}

class AppNotificationItem {
  const AppNotificationItem({
    required this.id,
    required this.category,
    required this.title,
    required this.body,
    required this.createdAt,
    this.read = false,
  });

  final String id;
  final String category;
  final String title;
  final String body;
  final DateTime createdAt;
  final bool read;
}

class SavingsGoal {
  const SavingsGoal({
    required this.id,
    required this.title,
    required this.savedAmount,
    required this.targetAmount,
  });

  final String id;
  final String title;
  final double savedAmount;
  final double targetAmount;
}
