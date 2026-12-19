import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:expense_split_app/main.dart';
import 'package:expense_split_app/models/expense.dart';
import 'package:expense_split_app/services/receipt_scanner_service.dart';
import 'package:expense_split_app/services/upi_capture_service.dart';
import 'package:expense_split_app/state/app_state.dart';

void main() {
  testWidgets('Onboarding -> Skip -> Dashboard -> All Stitch tabs & Split',
      (WidgetTester tester) async {
    await tester.pumpWidget(ExpenseSplitApp());

    // Onboarding screen
    expect(find.text('Know What You Can Safely Spend Every Day'), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    // Dashboard screen
    expect(find.text('Safe-to-Spend'), findsOneWidget);
    expect(find.text('Spending Pace'), findsOneWidget);

    // Analytics tab
    await tester.tap(find.byIcon(Icons.bar_chart_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Analytics & Cash-Flow'), findsOneWidget);

    // Goals tab
    await tester.tap(find.byIcon(Icons.savings_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Goals & Challenges'), findsOneWidget);

    // Cards tab
    await tester.tap(find.byIcon(Icons.credit_card_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Cards & Wallets'), findsOneWidget);

    // Back to Home tab -> Split Bills & Groups
    await tester.tap(find.byIcon(Icons.home_rounded));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -200));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Split Bill'));
    await tester.pumpAndSettle();
    expect(find.text('Shared Groups'), findsOneWidget);

    // Back to Home -> Profile & Settings
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, 200));
    await tester.pumpAndSettle();
    await tester.tap(find.text('MC'));
    await tester.pumpAndSettle();
    expect(find.text('Profile & Settings'), findsOneWidget);
  });

  testWidgets('Sign Up routes through Smart Setup to Dashboard',
      (WidgetTester tester) async {
    final state = AppState();
    await tester.pumpWidget(ExpenseSplitApp(appState: state));

    await tester.ensureVisible(find.text('Get Started'));
    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    expect(find.text('Start tracking smarter'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(0), 'Maya Chen');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'maya@veloce.app',
    );
    await tester.enterText(find.byType(TextFormField).at(2), 'secret123');

    await tester.tap(find.widgetWithText(FilledButton, 'Create Account'));
    await tester.pumpAndSettle();

    // Smart Setup screen
    expect(find.text('Tailor Your Budget'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue to Dashboard'));
    await tester.pumpAndSettle();

    expect(find.text('Safe-to-Spend'), findsOneWidget);
    expect(find.text('Maya Chen'), findsOneWidget);
  });

  test('AppState calculates split share and updates friend balance', () {
    final state = AppState();
    final liamBefore =
        state.friends.firstWhere((f) => f.id == 'f-liam').netBalance;

    state.addExpense(
      title: 'Team Lunch',
      amount: 60.0,
      category: ExpenseCategory.dining,
      splitFriendIds: const ['f-liam'],
    );

    final liamAfter =
        state.friends.firstWhere((f) => f.id == 'f-liam').netBalance;
    expect(liamAfter - liamBefore, closeTo(30.0, 0.01));

    state.settleFriend('f-liam');
    final liamSettled =
        state.friends.firstWhere((f) => f.id == 'f-liam').netBalance;
    expect(liamSettled, 0.0);
  });

  test('ReceiptScannerService.parseReceiptText extracts merchant, total, category',
      () {
    const sampleReceipt = '''
BLUE BOTTLE COFFEE
123 Mercer St, NY
Oat Latte         6.50
Croissant         5.25
TOTAL            \$11.75
''';

    final parsed = ReceiptScannerService.parseReceiptText(sampleReceipt);
    expect(parsed.merchantTitle, 'BLUE BOTTLE COFFEE');
    expect(parsed.amount, closeTo(11.75, 0.01));
    expect(parsed.suggestedCategory, ExpenseCategory.food);
  });

  testWidgets('All 4 tabs clear the floating bottom nav bar when scrolled',
      (WidgetTester tester) async {
    await tester.pumpWidget(ExpenseSplitApp(startAuthenticated: true));
    await tester.pumpAndSettle();

    final navTop = tester.getTopLeft(find.byTooltip('Add Expense')).dy;

    // 1. Home tab last element
    await tester.drag(find.byType(ListView).first, const Offset(0, -1000));
    await tester.pumpAndSettle();
    expect(
      tester.getBottomLeft(find.text('SoHo Bistro Dinner')).dy,
      lessThan(navTop),
    );

    // 2. Analytics tab last element
    await tester.tap(find.byIcon(Icons.bar_chart_rounded));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -1000));
    await tester.pumpAndSettle();
    expect(
      tester.getBottomLeft(find.text('Equinox Digital')).dy,
      lessThan(navTop),
    );

    // 3. Goals tab last element
    await tester.tap(find.byIcon(Icons.savings_rounded));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -1000));
    await tester.pumpAndSettle();
    expect(
      tester.getBottomLeft(find.text('Coffee Budget Cap')).dy,
      lessThan(navTop),
    );

    // 4. Cards tab last element
    await tester.tap(find.byIcon(Icons.credit_card_rounded));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -1000));
    await tester.pumpAndSettle();
    expect(
      tester.getBottomLeft(find.text('Auto-Lock at Monthly Cap')).dy,
      lessThan(navTop),
    );
  });

  testWidgets('Changing currency in Settings updates app currency symbols',
      (WidgetTester tester) async {
    final state = AppState();
    await tester.pumpWidget(
      ExpenseSplitApp(appState: state, startAuthenticated: true),
    );
    await tester.pumpAndSettle();

    // Open Profile & Settings
    await tester.tap(find.text('MC'));
    await tester.pumpAndSettle();

    // Change currency to INR (₹)
    await tester.tap(find.text('Primary Currency'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('INR (₹)'));
    await tester.pumpAndSettle();

    expect(state.currencySymbol, '₹');
    expect(find.textContaining('₹2400.00'), findsOneWidget);

    // Go back to Dashboard and verify ₹ symbol is displayed
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.textContaining('₹2400.00'), findsOneWidget);
  });

  test('UpiCaptureService.parsePaymentText extracts PhonePe and UPI payments',
      () {
    final phonePe = UpiCaptureService.parsePaymentText(
      'PhonePe',
      'Paid ₹250.00 to Blue Bottle Coffee via UPI',
      packageName: 'com.phonepe.app',
    );
    expect(phonePe, isNotNull);
    expect(phonePe!.sourceLabel, 'PhonePe');
    expect(phonePe.amount, closeTo(250.00, 0.01));
    expect(phonePe.merchant, 'Blue Bottle Coffee');
    expect(phonePe.category, ExpenseCategory.food);

    final bankAlert = UpiCaptureService.parsePaymentText(
      'Bank Alert',
      'Rs. 1,250.50 debited via UPI to Uber',
    );
    expect(bankAlert, isNotNull);
    expect(bankAlert!.amount, closeTo(1250.50, 0.01));
    expect(bankAlert.merchant, 'Uber');
    expect(bankAlert.category, ExpenseCategory.travel);
  });

  testWidgets('Theme switcher toggles between Dark and Light themes',
      (WidgetTester tester) async {
    final state = AppState();
    await tester.pumpWidget(
      ExpenseSplitApp(appState: state, startAuthenticated: true),
    );
    await tester.pumpAndSettle();

    expect(state.isDarkMode, isTrue);

    // Toggle to Light theme from Dashboard header button
    await tester.tap(find.byTooltip('Switch to Light Theme'));
    await tester.pumpAndSettle();
    expect(state.isDarkMode, isFalse);

    // Open Profile & Settings and toggle Dark Mode switch back on
    await tester.tap(find.text('MC'));
    await tester.pumpAndSettle();
    expect(find.text('Veloce Light'), findsOneWidget);

    await tester.tap(find.text('Dark Mode'));
    await tester.pumpAndSettle();
    expect(state.isDarkMode, isTrue);
    expect(find.text('Veloce Dark'), findsOneWidget);
  });
}
