import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:expense_split_app/main.dart';
import 'package:expense_split_app/models/expense.dart';
import 'package:expense_split_app/screens/split_screen.dart';
import 'package:expense_split_app/services/receipt_scanner_service.dart';
import 'package:expense_split_app/services/upi_capture_service.dart';
import 'package:expense_split_app/state/app_state.dart';

void main() {
  testWidgets('Onboarding -> Skip -> Dashboard -> All tabs & Split',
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

    // Back to Home tab -> Split Bills & Groups
    await tester.tap(find.byIcon(Icons.home_rounded));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -280));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Split Bill'));
    await tester.pumpAndSettle();
    expect(find.text('Shared Groups'), findsOneWidget);

    // Back to Home -> Profile & Settings
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, 300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('US'));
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
    expect(state.expenses, isEmpty);
    expect(state.friends, isEmpty);

    state.addFriend('Liam');
    final liamId = state.friends.first.id;

    state.addExpense(
      title: 'Team Lunch',
      amount: 60.0,
      category: ExpenseCategory.dining,
      splitFriendIds: [liamId],
    );

    final liamAfter =
        state.friends.firstWhere((f) => f.id == liamId).netBalance;
    expect(liamAfter, closeTo(30.0, 0.01));

    state.settleFriend(liamId);
    final liamSettled =
        state.friends.firstWhere((f) => f.id == liamId).netBalance;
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

  testWidgets('All 3 tabs clear the floating bottom nav bar when scrolled',
      (WidgetTester tester) async {
    final state = AppState();
    state.addExpense(
      title: 'Coffee',
      amount: 6.50,
      category: ExpenseCategory.food,
    );

    await tester.pumpWidget(
      ExpenseSplitApp(appState: state, startAuthenticated: true),
    );
    await tester.pumpAndSettle();

    final navTop = tester.getTopLeft(find.byTooltip('Add Expense')).dy;

    // 1. Home tab last element
    await tester.drag(find.byType(ListView).first, const Offset(0, -1000));
    await tester.pumpAndSettle();
    expect(
      tester.getBottomLeft(find.text('Coffee')).dy,
      lessThan(navTop),
    );

    // 2. Analytics tab last element
    await tester.tap(find.byIcon(Icons.bar_chart_rounded));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -1000));
    await tester.pumpAndSettle();
    expect(
      tester.getBottomLeft(find.text('100%')).dy,
      lessThan(navTop),
    );

    // 3. Goals tab last element
    await tester.tap(find.byIcon(Icons.savings_rounded));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -1000));
    await tester.pumpAndSettle();
    expect(
      tester.getBottomLeft(find.text('No savings goals yet')).dy,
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
    await tester.tap(find.text('US'));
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
    expect(find.textContaining('₹2400.00'), findsWidgets);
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
    await tester.tap(find.text('US'));
    await tester.pumpAndSettle();
    expect(find.text('Veloce Light'), findsOneWidget);

    await tester.tap(find.text('Dark Mode'));
    await tester.pumpAndSettle();
    expect(state.isDarkMode, isTrue);
    expect(find.text('Veloce Dark'), findsOneWidget);
  });

  testWidgets('Group creation requires >=1 friend and isolates group splits',
      (WidgetTester tester) async {
    final state = AppState();
    state.addFriend('Liam');
    state.addFriend('Zoe');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SplitScreen(appState: state)),
      ),
    );
    await tester.pumpAndSettle();

    // Open New Split Group modal
    await tester.tap(find.text('New Group'));
    await tester.pumpAndSettle();
    expect(find.text('Select at least 1 friend *'), findsOneWidget);

    // Enter group name without selecting friend -> Create Group remains disabled
    await tester.enterText(find.byType(TextField).first, 'Goa Trip');
    await tester.pumpAndSettle();
    final createBtnDisabled = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Create Group'),
    );
    expect(createBtnDisabled.onPressed, isNull);

    // Select Liam -> Create Group becomes enabled
    await tester.tap(find.widgetWithText(FilterChip, 'Liam'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Create Group'));
    await tester.pumpAndSettle();

    expect(state.groups.length, 1);
    expect(state.groups.first.name, 'Goa Trip');
    expect(state.groups.first.memberCount, 2);
    expect(state.groups.first.memberIds, [state.friends.first.id]);

    // Add one split inside group (Liam) and one outside (Zoe)
    state.addExpense(
      title: 'Hotel Stay',
      amount: 100,
      category: ExpenseCategory.travel,
      splitFriendIds: [state.friends.first.id],
    );
    state.addExpense(
      title: 'Zoe Coffee',
      amount: 10,
      category: ExpenseCategory.food,
      splitFriendIds: [state.friends.last.id],
    );

    // Open Goa Trip -> only Hotel Stay appears, not Zoe Coffee
    await tester.drag(find.byType(ListView).first, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Goa Trip'));
    await tester.pumpAndSettle();
    expect(find.text('Hotel Stay'), findsOneWidget);
    expect(find.text('Zoe Coffee'), findsNothing);
  });
}
