import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../models/expense.dart';
import 'receipt_scanner_service.dart';

/// Parsed payment or shortcut captured from Android native channels.
class CapturedPaymentEvent {
  const CapturedPaymentEvent({
    required this.sourceLabel,
    this.amount,
    this.merchant,
    this.category,
    this.receiptImagePath,
    this.shortcutAction,
  });

  final String sourceLabel;
  final double? amount;
  final String? merchant;
  final ExpenseCategory? category;
  final String? receiptImagePath;
  final String? shortcutAction;
}

/// Bridges Android NotificationListenerService and Share Target events to Flutter.
class UpiCaptureService {
  static const MethodChannel _methodChannel =
      MethodChannel('com.example.expense_split_app/native_bridge');
  static const EventChannel _eventChannel =
      EventChannel('com.example.expense_split_app/upi_events');

  final ReceiptScannerService _scanner = ReceiptScannerService();
  StreamSubscription<dynamic>? _subscription;

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Returns `true`/`false` on Android, or `null` if unavailable (e.g. non-Android/tests).
  Future<bool?> checkNotificationAccessStatus() async {
    if (!_isAndroid) return null;
    try {
      return await _methodChannel
          .invokeMethod<bool>('isNotificationAccessEnabled');
    } catch (_) {
      return null;
    }
  }

  Future<bool> isNotificationAccessEnabled() async {
    return (await checkNotificationAccessStatus()) ?? false;
  }

  Future<void> openNotificationAccessSettings() async {
    if (!_isAndroid) return;
    try {
      await _methodChannel.invokeMethod<void>('openNotificationAccessSettings');
    } catch (_) {}
  }

  Future<bool> canDrawOverlays() async {
    if (!_isAndroid) return false;
    try {
      return (await _methodChannel.invokeMethod<bool>('canDrawOverlays')) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> openOverlaySettings() async {
    if (!_isAndroid) return;
    try {
      await _methodChannel.invokeMethod<void>('openOverlaySettings');
    } catch (_) {}
  }

  Future<bool> isFloatingBubbleRunning() async {
    if (!_isAndroid) return false;
    try {
      return (await _methodChannel.invokeMethod<bool>('isFloatingBubbleRunning')) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> setFloatingBubbleEnabled(bool enabled) async {
    if (!_isAndroid) return false;
    try {
      if (enabled) {
        final ok =
            await _methodChannel.invokeMethod<bool>('startFloatingBubble');
        if (ok != true) {
          await openOverlaySettings();
          return false;
        }
        return true;
      } else {
        await _methodChannel.invokeMethod<void>('stopFloatingBubble');
        return false;
      }
    } catch (_) {
      return false;
    }
  }

  /// Starts listening for live UPI notifications and shared PhonePe receipts.
  Future<void> startListening(
    void Function(CapturedPaymentEvent event) onCaptured,
  ) async {
    if (!_isAndroid) return;

    await _subscription?.cancel();
    _subscription = _eventChannel.receiveBroadcastStream().listen(
      (raw) async {
        final event = await _handleNativePayload(raw);
        if (event != null) onCaptured(event);
      },
    );

    // Drain any initial share intent or background notifications captured while closed.
    try {
      final initialShare = await _methodChannel
          .invokeMethod<Map<dynamic, dynamic>>('consumeInitialShare');
      if (initialShare != null) {
        final event = await _handleNativePayload(initialShare);
        if (event != null) onCaptured(event);
      }

      final pending = await _methodChannel
          .invokeMethod<List<dynamic>>('consumePendingPayments');
      if (pending != null) {
        for (final item in pending) {
          final event = await _handleNativePayload(item);
          if (event != null) onCaptured(event);
        }
      }
    } catch (_) {}
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
    _subscription = null;
  }

  Future<CapturedPaymentEvent?> _handleNativePayload(dynamic raw) async {
    if (raw is! Map) return null;
    final type = raw['type']?.toString() ?? '';

    if (type == 'shortcut') {
      final action = raw['action']?.toString() ?? '';
      if (action.isEmpty) return null;
      return CapturedPaymentEvent(
        sourceLabel: 'Shortcut',
        shortcutAction: action,
      );
    }

    if (type == 'share_image') {
      final path = raw['path']?.toString() ?? '';
      if (path.isEmpty) return null;
      final scanned = await _scanner.scanImagePath(path);
      return CapturedPaymentEvent(
        sourceLabel: 'Shared Receipt',
        amount: scanned.amount,
        merchant: scanned.merchantTitle,
        category: scanned.suggestedCategory,
        receiptImagePath: path,
      );
    }

    if (type == 'share_text') {
      final text = raw['text']?.toString() ?? '';
      return parsePaymentText('', text, packageName: 'shared');
    }

    if (type == 'notification') {
      final title = raw['title']?.toString() ?? '';
      final text = raw['text']?.toString() ?? '';
      final pkg = raw['package']?.toString() ?? '';
      return parsePaymentText(title, text, packageName: pkg);
    }

    return null;
  }

  /// Extracts amount, merchant, and source app from UPI notification or shared text.
  static CapturedPaymentEvent? parsePaymentText(
    String title,
    String body, {
    String packageName = '',
  }) {
    final combined = '$title $body'.trim();
    if (combined.isEmpty) return null;

    // Match ₹250, ₹1,250.50, Rs. 450, INR 120.00, $18.50
    final amountMatch = RegExp(
      r'(?:₹|rs\.?|inr|\$)\s*([\d,]+(?:\.\d{1,2})?)',
      caseSensitive: false,
    ).firstMatch(combined);

    double? amount;
    if (amountMatch != null) {
      amount = double.tryParse(amountMatch.group(1)!.replaceAll(',', ''));
    }

    if (amount == null || amount <= 0) {
      // Fallback: look for "paid 250" or "debited 250.00"
      final fallback = RegExp(
        r'(?:paid|sent|debited)\s+([\d,]+(?:\.\d{1,2})?)',
        caseSensitive: false,
      ).firstMatch(combined);
      if (fallback != null) {
        amount = double.tryParse(fallback.group(1)!.replaceAll(',', ''));
      }
    }

    if (amount == null || amount <= 0) return null;

    // Extract payee/merchant after "to <Name>" or "at <Name>"
    String? merchant;
    final toMatch = RegExp(
      r'\b(?:to|at)\s+([A-Za-z0-9 &._-]{2,32}?)(?:\s+(?:via|on|from|using|ref|upi)|[.\n]|$)',
      caseSensitive: false,
    ).firstMatch(combined);
    if (toMatch != null) {
      merchant = toMatch.group(1)?.trim();
    }

    final sourceLabel = switch (packageName) {
      'com.phonepe.app' => 'PhonePe',
      'com.google.android.apps.nbu.paisa.user' => 'Google Pay',
      'net.one97.paytm' => 'Paytm',
      'in.org.npci.upiapp' => 'BHIM UPI',
      'shared' => 'Shared Payment',
      _ => 'UPI Payment',
    };

    final lower = combined.toLowerCase();
    ExpenseCategory? category;
    if (lower.contains('coffee') || lower.contains('tea') || lower.contains('cafe')) {
      category = ExpenseCategory.food;
    } else if (lower.contains('mart') || lower.contains('grocery')) {
      category = ExpenseCategory.groceries;
    } else if (lower.contains('uber') || lower.contains('ola') || lower.contains('rapido')) {
      category = ExpenseCategory.travel;
    } else if (lower.contains('swiggy') || lower.contains('zomato') || lower.contains('restaurant')) {
      category = ExpenseCategory.dining;
    }

    return CapturedPaymentEvent(
      sourceLabel: sourceLabel,
      amount: amount,
      merchant: merchant ?? sourceLabel,
      category: category,
    );
  }
}
