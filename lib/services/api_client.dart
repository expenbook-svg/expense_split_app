import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/expense.dart';

/// HTTP client connecting the Flutter app to the Node.js / Render backend.
class ApiClient {
  static const String defaultBaseUrl =
      'https://expense-split-backend-3h5w.onrender.com';

  ApiClient({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        _baseUrl = _normalizeUrl(
          baseUrl ??
              const String.fromEnvironment(
                'API_BASE_URL',
                defaultValue: defaultBaseUrl,
              ),
        );

  final http.Client _client;
  String _baseUrl;

  String get baseUrl => _baseUrl;
  bool get isConfigured => _baseUrl.isNotEmpty;

  void setBaseUrl(String url) {
    _baseUrl = _normalizeUrl(url);
  }

  static String _normalizeUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    return trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }

  Future<bool> checkHealth() async {
    if (!isConfigured) return false;
    try {
      final res = await _client
          .get(Uri.parse('$_baseUrl/health'))
          .timeout(const Duration(seconds: 8));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>?> fetchState() async {
    if (!isConfigured) return null;
    try {
      final res = await _client
          .get(Uri.parse('$_baseUrl/api/state'))
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<void> syncProfile({
    double? monthlyCap,
    String? currencySymbol,
    String? name,
  }) async {
    await _postOrPatch(
      'PATCH',
      '/api/profile',
      {
        'monthlyCap': ?monthlyCap,
        'currencySymbol': ?currencySymbol,
        'name': ?name,
      },
    );
  }

  Future<void> signIn(String email) async {
    await _postOrPatch('POST', '/api/auth/login', {'email': email});
  }

  Future<void> signUp(String name, String email) async {
    await _postOrPatch(
      'POST',
      '/api/auth/signup',
      {'name': name, 'email': email},
    );
  }

  Future<bool> createExpense({
    required String title,
    required double amount,
    required ExpenseCategory category,
    required String note,
    required List<String> splitFriendIds,
    required bool paidByMe,
    String receiptUrl = '',
    String groupId = '',
    String groupName = '',
  }) {
    return _postOrPatch('POST', '/api/expenses', {
      'title': title,
      'amount': amount,
      'category': category.name,
      'note': note,
      'splitFriendIds': splitFriendIds,
      'paidByMe': paidByMe,
      'receiptUrl': receiptUrl,
      'groupId': groupId,
      'groupName': groupName,
    });
  }

  /// Uploads a receipt image to Supabase Storage `receipts` bucket via backend.
  Future<String> uploadReceipt(String localFilePath) =>
      _uploadToStorage('receipts', localFilePath);

  /// Uploads a profile avatar image to Supabase Storage `avatars` bucket via backend.
  Future<String> uploadAvatar(String localFilePath) =>
      _uploadToStorage('avatars', localFilePath);

  Future<String> _uploadToStorage(String bucket, String localFilePath) async {
    if (!isConfigured || kIsWeb || localFilePath.isEmpty) return '';
    try {
      final file = File(localFilePath);
      if (!await file.exists()) return '';
      final bytes = await file.readAsBytes();
      final res = await _client
          .post(
            Uri.parse('$_baseUrl/api/storage/upload'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'bucket': bucket,
              'fileName': localFilePath.split(Platform.pathSeparator).last,
              'mimeType': 'image/jpeg',
              'base64Data': base64Encode(bytes),
            }),
          )
          .timeout(const Duration(seconds: 15));
      if (res.statusCode == 201) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        return decoded['publicUrl']?.toString() ?? '';
      }
      return '';
    } catch (_) {
      return '';
    }
  }

  Future<void> deleteExpense(String id) async {
    if (!isConfigured) return;
    try {
      await _client
          .delete(Uri.parse('$_baseUrl/api/expenses/$id'))
          .timeout(const Duration(seconds: 5));
    } catch (_) {}
  }

  Future<bool> settleFriend(String id) =>
      _postOrPatch('POST', '/api/splits/friends/$id/settle', const {});

  Future<bool> addFriend(String name, {String? id}) => _postOrPatch(
        'POST',
        '/api/splits/friends',
        {
          if (id != null && id.isNotEmpty) 'id': id,
          'name': name,
        },
      );

  Future<bool> addGroup(
    String name,
    int memberCount, {
    String? id,
    List<String> memberIds = const [],
    String adminName = 'You',
    String avatarUrl = '',
  }) =>
      _postOrPatch(
        'POST',
        '/api/splits/groups',
        {
          if (id != null && id.isNotEmpty) 'id': id,
          'name': name,
          'memberCount': memberCount,
          'memberIds': memberIds,
          'adminName': adminName,
          if (avatarUrl.isNotEmpty) 'avatarUrl': avatarUrl,
        },
      );

  Future<bool> deleteGroup(String id) async {
    if (!isConfigured) return false;
    try {
      final res = await _client
          .delete(Uri.parse('$_baseUrl/api/splits/groups/$id'))
          .timeout(const Duration(seconds: 8));
      return res.statusCode >= 200 && res.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  Future<bool> sendGroupMessage(
    String groupId,
    String senderName,
    String text,
  ) =>
      _postOrPatch(
        'POST',
        '/api/groups/$groupId/messages',
        {'senderName': senderName, 'text': text},
      );

  Future<bool> addGoal(String title, double targetAmount) => _postOrPatch(
        'POST',
        '/api/goals',
        {'title': title, 'targetAmount': targetAmount},
      );

  Future<bool> topUpGoal(String id, double amount) => _postOrPatch(
        'POST',
        '/api/goals/$id/topup',
        {'amount': amount},
      );

  /// Registers or updates the user's unique `@username` on the backend.
  Future<({String username, bool conflict})> registerUser({
    required String name,
    required String email,
    String? username,
  }) async {
    if (!isConfigured || email.trim().isEmpty) {
      return (username: username ?? '', conflict: false);
    }
    try {
      final res = await _client
          .post(
            Uri.parse('$_baseUrl/api/users/register'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'name': name,
              'email': email,
              if (username != null && username.isNotEmpty) 'username': username,
            }),
          )
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 409) {
        return (username: '', conflict: true);
      }
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final user = decoded['user'] as Map<String, dynamic>?;
        return (
          username: user?['username']?.toString() ?? '',
          conflict: false,
        );
      }
    } catch (_) {}
    return (username: username ?? '', conflict: false);
  }

  /// Searches registered app users by `@username`, name, or email.
  Future<List<({String name, String username, String email, String avatarUrl})>>
      searchUsers(
    String query,
  ) async {
    if (!isConfigured || query.trim().length < 2) return const [];
    try {
      final uri = Uri.parse('$_baseUrl/api/users/search')
          .replace(queryParameters: {'q': query.trim()});
      final res = await _client.get(uri).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final list = decoded['users'] as List<dynamic>? ?? const [];
        return list.whereType<Map<String, dynamic>>().map((u) {
          return (
            name: u['name']?.toString() ?? 'User',
            username: u['username']?.toString() ?? '',
            email: u['email']?.toString() ?? '',
            avatarUrl: u['avatarUrl']?.toString() ?? '',
          );
        }).toList();
      }
    } catch (_) {}
    return const [];
  }

  /// Syncs the current user's uploaded profile photo URL to `app_users`.
  Future<void> syncUserAvatar(String email, String avatarUrl) async {
    if (!isConfigured || email.trim().isEmpty || avatarUrl.isEmpty) return;
    await _postOrPatch('POST', '/api/users/avatar', {
      'email': email.trim(),
      'avatarUrl': avatarUrl,
    });
  }

  /// Fetches latest profile photo URLs for a list of friend names.
  Future<Map<String, String>> fetchAvatarsByNames(List<String> names) async {
    if (!isConfigured || names.isEmpty) return const {};
    try {
      final uri = Uri.parse('$_baseUrl/api/users/avatars')
          .replace(queryParameters: {'names': names.join(',')});
      final res = await _client.get(uri).timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final raw = decoded['avatars'] as Map<String, dynamic>? ?? const {};
        return raw.map((k, v) => MapEntry(k.toLowerCase(), v.toString()));
      }
    } catch (_) {}
    return const {};
  }

  /// Checks whether [username] is available in real time.
  Future<bool?> checkUsernameAvailable(
    String username, {
    String email = '',
  }) async {
    if (!isConfigured || username.trim().length < 3) return null;
    try {
      final uri = Uri.parse('$_baseUrl/api/users/check').replace(
        queryParameters: {
          'username': username.trim(),
          if (email.trim().isNotEmpty) 'email': email.trim(),
        },
      );
      final res = await _client.get(uri).timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        return decoded['available'] as bool?;
      }
    } catch (_) {}
    return null;
  }

  Future<bool> _postOrPatch(
    String method,
    String path,
    Map<String, dynamic> body,
  ) async {
    if (!isConfigured) return false;
    final uri = Uri.parse('$_baseUrl$path');
    final encoded = jsonEncode(body);
    final headers = {'Content-Type': 'application/json'};
    try {
      final res = method == 'PATCH'
          ? await _client
              .patch(uri, headers: headers, body: encoded)
              .timeout(const Duration(seconds: 8))
          : await _client
              .post(uri, headers: headers, body: encoded)
              .timeout(const Duration(seconds: 8));
      return res.statusCode >= 200 && res.statusCode < 300;
    } catch (_) {
      return false;
    }
  }
}
