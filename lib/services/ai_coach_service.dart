import 'dart:convert';
import 'package:http/http.dart' as http;
import '../state/app_state.dart';
import '../widgets/glass_card.dart';

/// Service that powers Veloce AI Coach using Gemini API with a smart local fallback.
class AiCoachService {
  AiCoachService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const String _envApiKey = String.fromEnvironment('GEMINI_API_KEY');
  String _runtimeApiKey = '';

  String get activeApiKey =>
      _runtimeApiKey.isNotEmpty ? _runtimeApiKey : _envApiKey;

  bool get hasApiKey => activeApiKey.isNotEmpty;

  void setApiKey(String key) {
    _runtimeApiKey = key.trim();
  }

  Future<String> ask({
    required String prompt,
    required AppState appState,
  }) async {
    final key = activeApiKey;
    if (key.isEmpty) {
      return _localFallback(prompt, appState);
    }

    final contextSummary = _buildFinancialContext(appState);
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=$key',
    );

    try {
      final response = await _client
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'contents': [
                {
                  'role': 'user',
                  'parts': [
                    {
                      'text':
                          'You are Veloce AI Coach, a concise, practical personal finance & bill-splitting assistant. '
                          'Use the user\'s live data below to give a direct, helpful 2-4 sentence answer.\n\n'
                          '$contextSummary\n\nUser question: $prompt',
                    }
                  ],
                }
              ],
            }),
          )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final candidates = decoded['candidates'] as List<dynamic>?;
        if (candidates != null && candidates.isNotEmpty) {
          final content =
              (candidates.first as Map<String, dynamic>)['content']
                  as Map<String, dynamic>?;
          final parts = content?['parts'] as List<dynamic>?;
          if (parts != null && parts.isNotEmpty) {
            final text = (parts.first as Map<String, dynamic>)['text']
                ?.toString()
                .trim();
            if (text != null && text.isNotEmpty) {
              return text;
            }
          }
        }
      }
      return '${_localFallback(prompt, appState)}\n\n(Gemini API returned ${response.statusCode}; showing local analysis.)';
    } catch (_) {
      return '${_localFallback(prompt, appState)}\n\n(Offline or network error; showing local analysis.)';
    }
  }

  String _buildFinancialContext(AppState appState) {
    final recentTx = appState.expenses
        .take(5)
        .map(
          (e) =>
              '- ${e.title} (${e.category.label}): ${formatCurrency(e.myShare)}'
              '${e.isSplit ? ' [split ${e.totalParticipants}x]' : ''}',
        )
        .join('\n');

    return 'Monthly Cap: ${formatCurrency(appState.monthlyCap)}\n'
        'Total Spent: ${formatCurrency(appState.totalSpent)}\n'
        'Remaining Balance: ${formatCurrency(appState.remainingBalance)}\n'
        'Daily Safe-to-Spend: ${formatCurrency(appState.dailySafeToSpend)}/day (${appState.daysLeftInMonth} days left)\n'
        'Owed to you: ${formatCurrency(appState.totalOwedToYou)}\n'
        'You owe: ${formatCurrency(appState.totalYouOwe)}\n'
        'Recent Expenses:\n$recentTx';
  }

  String _localFallback(String prompt, AppState appState) {
    final lower = prompt.toLowerCase();
    if (lower.contains('trip') || lower.contains('afford')) {
      return 'You have ${formatCurrency(appState.remainingBalance)} left in your monthly cap '
          '(${formatCurrency(appState.dailySafeToSpend)}/day). '
          'Plus friends owe you ${formatCurrency(appState.totalOwedToYou)} — settling those splits would boost your trip buffer.';
    }
    if (lower.contains('leak') || lower.contains('recurring')) {
      return 'Your tracked recurring bills total \$148.90/mo (Netflix 4K, iCloud+ 2TB, Equinox Digital). '
          'Tap the key icon above to connect your Gemini API key for deeper AI coaching.';
    }
    return 'You have spent ${formatCurrency(appState.totalSpent)} of your ${formatCurrency(appState.monthlyCap)} monthly cap, '
        'leaving ${formatCurrency(appState.dailySafeToSpend)}/day Safe-to-Spend for the next ${appState.daysLeftInMonth} days. '
        '(Tap the key icon above to add a Gemini API key for live AI chat.)';
  }
}
