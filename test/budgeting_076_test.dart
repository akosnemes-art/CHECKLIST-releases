import 'package:checklist_app/app_version.dart';
import 'package:checklist_app/main.dart';
import 'package:checklist_app/models/finance.dart';
import 'package:checklist_app/services/local_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'helpers/test_preferences.dart';

FinanceTransaction entry(String id, DateTime date,
        {FinanceKind kind = FinanceKind.expense}) =>
    FinanceTransaction(
        id: id,
        kind: kind,
        date: date,
        amount: 150,
        account: 'bank',
        category: 'trains',
        note: '',
        description: 'Express');

void main() {
  test('payday boundaries, leap years, expense graphs and old backups', () {
    const old = FinanceLedger(currency: 'GBP');
    expect(FinanceLedger.fromJson(old.toJson()).payday, 1);
    final feb = DateTime(2028, 2);
    final ledger = old.copyWith(payday: 31, transactions: [
      entry('a', DateTime(2028, 2, 28)),
      entry('b', DateTime(2028, 2, 29)),
      entry('c', DateTime(2028, 2, 29)),
      entry('d', DateTime(2028, 3, 1), kind: FinanceKind.income),
      entry('e', DateTime(2028, 3, 31))
    ], categories: const [
      FinanceCategory(FinanceKind.expense, 'trains', colour: 0xffaaccdd)
    ]);
    final restored = FinanceLedger.fromJson(ledger.toJson());
    expect(restored.categories.single.colour, 0xffaaccdd);
    expect(restored.periodStart(feb), DateTime(2028, 2, 29));
    expect(restored.periodMonth(DateTime(2028, 1, 1)), DateTime(2027, 12));
    expect(FinanceMonthSummary(restored, feb).expenses, 300);
    final weeks = restored.expenseWeeks(feb, restored.transactions);
    expect(weeks.map((w) => w.length), [8, 8, 8, 7]);
    expect(weeks.first.first.amount, 300);
    expect(weeks.last.last.date, DateTime(2028, 3, 30));
    expect(weeks.expand((w) => w).skip(1).every((d) => d.amount == 0), isTrue);
    for (final days in [28, 29, 30, 31]) {
      final month = {
        28: DateTime(2027, 2),
        29: feb,
        30: DateTime(2028, 4),
        31: DateTime(2028, 1)
      }[days]!;
      final groups = old.expenseWeeks(month, []);
      expect(groups.length, 4);
      expect(groups.expand((g) => g).length, days);
      expect(groups.every((g) => g.length == 7 || g.length == 8), isTrue);
    }
    expect(() => FinanceLedger.fromJson({...old.toJson(), 'payday': 32}),
        throwsFormatException);
    expect(
        () => FinanceCategory.fromJson(
            {...ledger.categories.single.toJson(), 'colour': -1}),
        throwsFormatException);
  });

  testWidgets(
      'Budgeting reuses last entry, adds, colours and removes a category without losing history',
      (tester) async {
    TestPreferences.setMockInitialValues({
      'checklist.welcome.v1': true,
      'checklist.lastSeenVersion.v1': checklistRelease
    });
    final store = LocalStore();
    final now = DateTime.now();
    await store.saveFinance(FinanceLedger(currency: 'GBP', transactions: [
      entry('old', DateTime(now.year, now.month, 1)),
      entry('latest', DateTime(now.year, now.month, 2))
    ]));
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Finder key(String s) => find.byKey(ValueKey(s));
    Future<void> tap(Finder f) async {
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(const ChecklistApp());
    await tester.pumpAndSettle();
    tester.state<ScaffoldState>(find.byType(Scaffold)).openDrawer();
    await tester.pumpAndSettle();
    expect(key('workspace-checklist-vector'), findsOneWidget);
    await tap(find.byTooltip('budgeting'));
    expect(key('finance-day-divider-1'), findsOneWidget);
    expect(tester.widget<Text>(find.text('Express').first).style!.fontWeight,
        FontWeight.bold);
    final date =
        MaterialLocalizations.of(tester.element(key('finance-workspace')))
            .formatFullDate(DateTime(now.year, now.month, 2));
    expect(tester.widget<Text>(find.text(date)).style!.decoration,
        TextDecoration.underline);
    await tap(key('finance-add-transaction'));
    for (final kind in FinanceKind.values) {
      final chip = key('finance-kind-${kind.name}');
      expect(tester.widget<ChoiceChip>(chip).showCheckmark, false);
      expect(tester.getCenter(chip).dy,
          tester.getCenter(key('finance-kind-income')).dy);
    }
    final category = key('finance-category');
    expect(tester.widget<TextFormField>(category).controller!.text, 'trains');
    expect(
        find.descendant(
            of: key('finance-account-input'), matching: find.text('bank')),
        findsOneWidget);
    expect(
        tester
            .widget<EditableText>(find.descendant(
                of: category, matching: find.byType(EditableText)))
            .textCapitalization,
        TextCapitalization.none);
    await tester.enterText(category, 'coffee');
    await tester.pumpAndSettle();
    await tap(key('finance-category-plus'));
    expect((await store.loadFinance())!.categories.single.name, 'coffee');
    expect(key('finance-category-dropdown'), findsOneWidget);
    await tester.enterText(key('finance-amount'), '3');
    await tap(key('finance-save'));
    expect((await store.loadFinance())!.transactions.last.category, 'coffee');
    await tap(key('finance-tab-settings'));
    expect(find.text('housing'), findsNothing);
    await tap(find.text('coffee'));
    for (final field in ['hue', 'saturation', 'lightness']) {
      await tap(key('finance-category-$field'));
    }
    await tap(key('finance-category-save'));
    expect(
        (await store.loadFinance())!
            .categories
            .firstWhere((c) => c.name == 'coffee')
            .colour,
        isNotNull);
    await tap(find.byTooltip('category settings').first);
    await tap(find.text('remove'));
    expect(find.text('coffee'), findsNothing);
    expect((await store.loadFinance())!.transactions.last.category, 'coffee');
    await tap(find.text('trains'));
    await tester.enterText(key('finance-category-name'), 'Coffee');
    await tap(key('finance-category-save'));
    expect(find.text('This category already exists.'), findsOneWidget);
    await tap(find.text('cancel'));
    await tap(key('finance-payday'));
    await tap(find.text('payday · 3'));
    expect((await store.loadFinance())!.payday, 3);
    await tap(key('finance-tab-transactions'));
    await tap(key('finance-period-graphs'));
    expect(key('finance-graph-0'), findsOneWidget);
  });
}
