import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/expense.dart';

/// Thrown when camera permission is denied or permanently denied.
class CameraPermissionException implements Exception {
  const CameraPermissionException(this.message, {this.isPermanentlyDenied = false});

  final String message;
  final bool isPermanentlyDenied;

  @override
  String toString() => message;
}

/// Result of capturing and parsing a receipt image.
class ScannedReceiptResult {
  const ScannedReceiptResult({
    required this.imagePath,
    required this.rawText,
    this.amount,
    this.merchantTitle,
    this.suggestedCategory,
  });

  final String imagePath;
  final String rawText;
  final double? amount;
  final String? merchantTitle;
  final ExpenseCategory? suggestedCategory;
}

/// Captures a receipt photo via camera or gallery and extracts expense details.
class ReceiptScannerService {
  ReceiptScannerService({ImagePicker? picker})
      : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  Future<ScannedReceiptResult?> captureAndScan({
    ImageSource source = ImageSource.camera,
  }) async {
    if (source == ImageSource.camera &&
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)) {
      final status = await Permission.camera.request();
      if (status.isPermanentlyDenied || status.isRestricted) {
        throw const CameraPermissionException(
          'Camera permission is permanently denied. Enable it in App Settings.',
          isPermanentlyDenied: true,
        );
      }
      if (!status.isGranted) {
        throw const CameraPermissionException(
          'Camera permission is required to scan receipts.',
        );
      }
    }

    final XFile? file = await _picker.pickImage(
      source: source,
      imageQuality: 85,
      preferredCameraDevice: CameraDevice.rear,
    );
    if (file == null) return null;

    return scanImagePath(file.path);
  }

  /// Runs on-device OCR on an existing image path (camera photo or shared screenshot).
  Future<ScannedReceiptResult> scanImagePath(String imagePath) async {
    String rawText = '';
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)) {
      final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
      try {
        final inputImage = InputImage.fromFilePath(imagePath);
        final recognized = await recognizer.processImage(inputImage);
        rawText = recognized.text;
      } finally {
        await recognizer.close();
      }
    }

    final parsed = parseReceiptText(rawText);
    return ScannedReceiptResult(
      imagePath: imagePath,
      rawText: rawText,
      amount: parsed.amount,
      merchantTitle: parsed.merchantTitle,
      suggestedCategory: parsed.suggestedCategory,
    );
  }

  /// Extracts total amount, merchant name, and category from OCR receipt text.
  static ({
    double? amount,
    String? merchantTitle,
    ExpenseCategory? suggestedCategory,
  }) parseReceiptText(String rawText) {
    if (rawText.trim().isEmpty) {
      return (amount: null, merchantTitle: null, suggestedCategory: null);
    }

    final lines = rawText
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    // 1. Merchant title: first readable line with letters (skip pure numbers/dates).
    String? merchantTitle;
    for (final line in lines.take(5)) {
      if (RegExp(r'[A-Za-z]{3,}').hasMatch(line)) {
        merchantTitle = line;
        break;
      }
    }

    // 2. Total amount: prioritize lines mentioning TOTAL / AMOUNT / DUE, else max decimal.
    final moneyPattern = RegExp(r'(?:\$|₹|€)?\s*(\d{1,6}(?:[.,]\d{2}))');
    double? totalAmount;

    for (final line in lines.reversed) {
      final lower = line.toLowerCase();
      if (lower.contains('total') ||
          lower.contains('amount due') ||
          lower.contains('balance due')) {
        final match = moneyPattern.firstMatch(line);
        if (match != null) {
          final parsed = double.tryParse(match.group(1)!.replaceAll(',', '.'));
          if (parsed != null && parsed > 0) {
            totalAmount = parsed;
            break;
          }
        }
      }
    }

    if (totalAmount == null) {
      double maxVal = 0;
      for (final match in moneyPattern.allMatches(rawText)) {
        final parsed = double.tryParse(match.group(1)!.replaceAll(',', '.'));
        if (parsed != null && parsed > maxVal) {
          maxVal = parsed;
        }
      }
      if (maxVal > 0) totalAmount = maxVal;
    }

    // 3. Category inference from receipt keywords.
    final lowerAll = rawText.toLowerCase();
    ExpenseCategory? category;
    if (_containsAny(lowerAll, ['coffee', 'latte', 'espresso', 'cafe', 'tea'])) {
      category = ExpenseCategory.food;
    } else if (_containsAny(
      lowerAll,
      ['grocery', 'market', 'supermarket', 'mart', 'organic'],
    )) {
      category = ExpenseCategory.groceries;
    } else if (_containsAny(
      lowerAll,
      ['restaurant', 'bistro', 'grill', 'dinner', 'lunch', 'pizza', 'burger'],
    )) {
      category = ExpenseCategory.dining;
    } else if (_containsAny(
      lowerAll,
      ['uber', 'lyft', 'taxi', 'fuel', 'gas', 'parking', 'flight', 'rail'],
    )) {
      category = ExpenseCategory.travel;
    } else if (_containsAny(
      lowerAll,
      ['electric', 'water', 'utility', 'internet', 'bill'],
    )) {
      category = ExpenseCategory.utilities;
    }

    return (
      amount: totalAmount,
      merchantTitle: merchantTitle,
      suggestedCategory: category,
    );
  }

  static bool _containsAny(String text, List<String> keywords) {
    return keywords.any(text.contains);
  }
}
