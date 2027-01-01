import 'package:checklist_app/app_version.dart';
import 'package:checklist_app/main.dart';
import 'package:checklist_app/models/finance.dart';
import 'package:checklist_app/services/local_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'helpers/test_preferences.dart';

Finder keyed(String name) => find.byKey(ValueKey(name));

void main() {
  testWidgets('Scribble Valley pans cropped Finance artwork with the swipe',
      (tester) async {
    TestPreferences.setMockInitialValues({
      'checklist.welcome.v1': true,
      'checklist.lastSeenVersion.v1': checklistRelease,
      'checklist.theme.v1': 'sv',
    });
    await LocalStore().saveFinance(FinanceLedger(currency: 'GBP'));
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(const ChecklistApp());
    await tester.pumpAndSettle();
    tester.state<ScaffoldState>(find.byType(Scaffold)).openDrawer();
    await tester.pumpAndSettle();
    await tester.tap(keyed('workspace-finance-button'));
    await tester.pumpAndSettle();
    final swipe = keyed('finance-period-swipe');
    double x() =>
        (tester.widget<Image>(keyed('sv-landscape')).alignment as Alignment).x;
    expect(x(), -1);
    final gesture = await tester.startGesture(tester.getCenter(swipe));
    await gesture.moveBy(const Offset(-24, 0));
    await gesture.moveBy(const Offset(-90, 0));
    await tester.pump();
    expect(x(), inExclusiveRange(-1, -.5));
    await gesture.moveBy(const Offset(-140, 0));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(x(), -.5);
    for (final expected in [0.0, .5, 1.0, .5]) {
      await tester.drag(swipe, Offset(expected > x() ? -236 : 236, 0));
      await tester.pumpAndSettle();
      expect(x(), closeTo(expected, .001));
    }
    tester.view.physicalSize = const Size(800, 800);
    await tester.pumpAndSettle();
    expect(x(), 0);
    tester.view.physicalSize = const Size(360, 800);
    await tester.pumpAndSettle();
    expect(x(), .5);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    await tester.pumpAndSettle();
    await tester.drag(swipe, const Offset(-236, 0));
    await tester.pumpAndSettle();
    expect(x(), 0);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('finance amounts use exact minor units and categories ignore case', () {
    expect(parseFinanceAmount('10,05'), 1005);
    expect(parseFinanceAmount('10.5'), 1050);
    expect(parseFinanceAmount('0.009'), isNull);
    expect(parseFinanceAmount('-10'), isNull);
    expect(parseFinanceAmount('0'), isNull);
    final dec = DateTime(2026, 12, 3);
    final ledger = FinanceLedger(currency: 'GBP', transactions: [
      FinanceTransaction(
          id: '1',
          kind: FinanceKind.expense,
          date: dec,
          amount: 1005,
          category: 'Food',
          note: ''),
      FinanceTransaction(
          id: '2',
          kind: FinanceKind.expense,
          date: dec,
          amount: 100,
          category: 'food',
          note: ''),
      FinanceTransaction(
          id: '3',
          kind: FinanceKind.income,
          date: dec,
          amount: 5000,
          category: 'Salary',
          note: ''),
      FinanceTransaction(
          id: '4',
          kind: FinanceKind.expense,
          date: DateTime(2026, 11),
          amount: 999,
          category: 'Food',
          note: ''),
    ]);
    final roundTrip = FinanceLedger.fromJson(ledger.toJson());
    final summary = FinanceMonthSummary(roundTrip, dec);
    expect(summary.spentOn('FOOD'), 1105);
    expect(summary.balance, 3895);
    expect(summary.transactions.length, 3);
    expect(FinanceMonthSummary(roundTrip, DateTime(2026, 11)).balance, -999);
  });

  test(
      'legacy records migrate to cash and transfers only move account balances',
      () {
    final day = DateTime(2026, 12, 3);
    final legacy = FinanceLedger.fromJson({
      'currency': 'GBP',
      'budgets': [],
      'transactions': [
        {
          'id': 'before',
          'date': '2026-12-03',
          'kind': 'income',
          'amount': 100000,
          'category': 'Salary',
          'note': ''
        },
      ],
    });
    final updated = legacy.copyWith(transactions: [
      ...legacy.transactions,
      FinanceTransaction(
          id: 'transfer',
          kind: FinanceKind.transfer,
          date: day,
          amount: 12505,
          category: '',
          note: 'Deposit',
          account: 'cash',
          destination: 'bank',
          minute: 480,
          tags: ['savings'],
          favourite: true),
      FinanceTransaction(
          id: 'card',
          kind: FinanceKind.expense,
          date: day,
          amount: 1500,
          category: 'Food',
          note: '',
          account: 'card'),
    ]);
    final roundTrip = FinanceLedger.fromJson(updated.toJson());
    expect(roundTrip.transactions.first.account, 'cash');
    final summary = FinanceMonthSummary(roundTrip, day);
    expect((summary.income, summary.expenses, summary.balance),
        (100000, 1500, 98500));
    expect(roundTrip.accounts.map(roundTrip.accountBalance),
        [87495, 12505, -1500]);
    expect(roundTrip.transactions[1].tags, ['savings']);
    expect(roundTrip.netBefore(day.add(const Duration(days: 1))), 98500);
  });

  test('installments retain cents and month-end repeat anchors', () {
    final original = FinanceTransaction(
        id: 'rent',
        kind: FinanceKind.expense,
        date: DateTime(2027, 1, 31),
        amount: 1001,
        category: 'Rent',
        note: '');
    final entries = financeSchedule(original, FinanceSchedule.instalments, 3);
    expect(entries.map((item) => item.date.day), [31, 28, 31]);
    expect(entries.map((item) => item.amount), [334, 334, 333]);
    expect(entries.map((item) => item.id).toSet().length, 3);
    expect(
        financeSchedule(original, FinanceSchedule.monthly, 3)
            .map((item) => item.amount),
        [1001, 1001, 1001]);
  });

  testWidgets(
      'finance shortcut tracks transactions, budgets and charts offline',
      (tester) async {
    TestPreferences.setMockInitialValues({
      'checklist.welcome.v1': true,
      'checklist.lastSeenVersion.v1': checklistRelease,
    });
    final store = LocalStore();
    await store.saveFinance(const FinanceLedger(currency: 'GBP'));
    tester.view.physicalSize = const Size(360, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Future<void> openFinance() async {
      tester.state<ScaffoldState>(find.byType(Scaffold)).openDrawer();
      await tester.pumpAndSettle();
      final finance = keyed('workspace-finance-button');
      expect(tester.getCenter(finance).dx,
          lessThan(tester.getCenter(keyed('workspace-calendar-button')).dx));
      await tap(finance);
      expect(keyed('finance-workspace'), findsOneWidget);
    }

    Future<void> add(String amount, String category,
        {bool income = false}) async {
      await tap(keyed('finance-add-transaction'));
      if (income) await tap(keyed('finance-kind-income'));
      await tester.enterText(keyed('finance-amount'), amount);
      await tester.enterText(keyed('finance-category'), category);
      await tap(keyed('finance-save'));
    }

    await tester.pumpWidget(const ChecklistApp());
    await tester.pumpAndSettle();
    await openFinance();
    expect(keyed('finance-tab-transactions'), findsOneWidget);
    expect(keyed('finance-tab-settings'), findsOneWidget);
    expect(
        tester
            .widget<FloatingActionButton>(keyed('finance-add-transaction'))
            .child,
        isNotNull);
    expect(find.text('finance'), findsNothing);
    final back = keyed('finance-back');
    final transactions = keyed('finance-tab-transactions');
    expect(tester.getSize(back).width, 44);
    expect(tester.getSize(back).height, tester.getSize(transactions).height);
    expect(tester.getRect(back).right, tester.getRect(transactions).left);
    expect(tester.getSize(transactions).width, greaterThan(44));
    await add('12.75', 'Food');
    await add('100.25', 'Salary', income: true);
    expect(tester.widget<Text>(keyed('finance-total-balance')).data, '£87.50');

    await tap(keyed('finance-period-total'));
    await tap(keyed('finance-set-budget'));
    await tap(keyed('finance-budget-overall'));
    await tester.enterText(keyed('finance-category'), 'food');
    await tester.enterText(keyed('finance-amount'), '10.00');
    await tap(keyed('finance-save'));
    expect(find.text('£2.75 over budget'), findsOneWidget);

    await tap(keyed('finance-tab-stats'));
    final selector = keyed('finance-pie-selector');
    final panel = tester.getRect(keyed('finance-pie-panel'));
    final income = keyed('finance-pie-income');
    final expenses = keyed('finance-pie-expenses');
    expect(tester.getTopLeft(selector), panel.topLeft);
    expect(tester.getSize(selector).width, panel.width);
    expect(tester.getRect(selector),
        tester.getRect(income).expandToInclude(tester.getRect(expenses)));
    expect(tester.getSize(income).width, tester.getSize(expenses).width);
    await tap(income);
    expect(find.text('income by category'), findsOneWidget);
    expect(find.text('Salary'), findsOneWidget);
    await tap(expenses);
    expect(find.text('spending by category'), findsOneWidget);
    expect(find.text('Food'), findsOneWidget);
    expect(keyed('finance-pie-chart'), findsOneWidget);
    await tap(keyed('finance-previous-month'));
    expect(find.text('No expenses this month.'), findsOneWidget);
    await tap(keyed('finance-next-month'));
    expect(keyed('finance-pie-chart'), findsOneWidget);
    await tap(keyed('finance-stats-period'));
    await tap(find.text('yearly').last);
    final peak = keyed('finance-peak-${DateTime.now().month}');
    expect(peak, findsOneWidget);
    expect(find.text('balance trend'), findsOneWidget);
    expect((await store.loadFinance())!.transactions.length, 2);

    final backup = store.decodeBackup(await store.createBackupBytes());
    expect(backup.finance!.budgets.single.limit, 1000);
    await store.saveFinance(const FinanceLedger(currency: 'GBP'));
    await store.restoreBackup(backup);
    expect((await store.loadFinance())!.transactions.length, 2);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
      'Finance settings manage an account and subcategory and the plus records a transfer',
      (tester) async {
    TestPreferences.setMockInitialValues({
      'checklist.welcome.v1': true,
      'checklist.lastSeenVersion.v1': checklistRelease,
    });
    final store = LocalStore();
    await store.saveFinance(const FinanceLedger(currency: 'GBP'));
    tester.view.physicalSize = const Size(360, 750);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(const ChecklistApp());
    await tester.pumpAndSettle();
    tester.state<ScaffoldState>(find.byType(Scaffold)).openDrawer();
    await tester.pumpAndSettle();
    await tap(keyed('workspace-finance-button'));
    await tap(keyed('finance-tab-settings'));
    expect(keyed('finance-add-transaction'), findsNothing);
    await tap(keyed('finance-add-account'));
    await tester.enterText(keyed('finance-account-name'), 'Holiday cash');
    await tester.enterText(keyed('finance-account-opening'), '30');
    await tap(keyed('finance-account-save'));
    expect((await store.loadFinance())!.accounts.last.opening, 3000);
    final subcategories = keyed('finance-subcategories');
    expect(find.descendant(of: subcategories, matching: find.byType(Switch)),
        findsNothing);
    final thumb = find.descendant(
        of: subcategories, matching: find.byType(AnimatedAlign));
    expect(tester.widget<AnimatedAlign>(thumb).alignment,
        AlignmentDirectional.centerStart);
    await tap(subcategories);
    expect(tester.widget<AnimatedAlign>(thumb).alignment,
        AlignmentDirectional.centerEnd);
    expect(find.text('close finance'), findsNothing);
    await tap(keyed('finance-add-category'));
    await tester.enterText(keyed('finance-category-name'), 'Groceries');
    await tap(find.text('none'));
    await tap(find.text('food').last);
    await tap(keyed('finance-category-save'));
    expect(
        (await store.loadFinance())!.categories.last.name, 'food / Groceries');

    await tap(keyed('finance-tab-transactions'));
    await tap(keyed('finance-add-transaction'));
    await tap(keyed('finance-kind-transfer'));
    await tester.enterText(keyed('finance-amount'), '10.05');
    await tap(keyed('finance-save'));
    final ledger = (await store.loadFinance())!;
    expect(ledger.transactions.single.kind, FinanceKind.transfer);
    expect(ledger.transactions.single.destination, 'bank');
    expect(tester.widget<Text>(keyed('finance-total-balance')).data, '£0.00');
    await tap(keyed('finance-period-calendar'));
    expect(keyed('finance-calendar-day-${DateTime.now().day}'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
      'Finance swipes periods, opens new entries today and returns to Notes',
      (tester) async {
    TestPreferences.setMockInitialValues({
      'checklist.welcome.v1': true,
      'checklist.lastSeenVersion.v1': checklistRelease,
    });
    final now = DateUtils.dateOnly(DateTime.now());
    final oldDay = DateUtils.addMonthsToMonthDate(now, -1);
    final store = LocalStore();
    await store.saveFinance(FinanceLedger(currency: 'GBP', transactions: [
      FinanceTransaction(
          id: 'old',
          kind: FinanceKind.expense,
          date: oldDay,
          amount: 1400,
          category: 'Housing',
          note: ''),
    ]));
    tester.view.physicalSize = const Size(360, 750);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(const ChecklistApp());
    await tester.pumpAndSettle();
    tester.state<ScaffoldState>(find.byType(Scaffold)).openDrawer();
    await tester.pumpAndSettle();
    await tap(find.bySemanticsLabel('NOTES'));
    await tap(keyed('workspace-finance-button'));

    final swipe = keyed('finance-period-swipe');
    Future<void> selectBySwipe(double direction, String label) async {
      await tester.drag(swipe, Offset(direction * 236, 0));
      await tester.pumpAndSettle();
      expect(
          tester
              .widget<Semantics>(keyed('finance-period-selection-$label'))
              .properties
              .selected,
          isTrue);
    }

    final daily = find.byKey(const PageStorageKey('finance-scroll-daily'));
    final calendar =
        find.byKey(const PageStorageKey('finance-scroll-calendar'));
    final settledLeft = tester.getTopLeft(daily).dx;
    final gesture = await tester.startGesture(tester.getCenter(swipe));
    await gesture.moveBy(const Offset(-24, 0));
    await gesture.moveBy(const Offset(-100, 0));
    await tester.pump();
    expect(tester.getTopLeft(daily).dx, lessThan(settledLeft));
    expect(calendar, findsOneWidget);
    await gesture.moveBy(const Offset(-140, 0));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(calendar, findsOneWidget);

    for (final period in ['monthly', 'total', 'graphs']) {
      await selectBySwipe(-1, period);
    }
    await selectBySwipe(-1, 'graphs');
    for (final period in ['total', 'monthly', 'calendar', 'daily']) {
      await selectBySwipe(1, period);
    }

    final dateField = keyed('finance-date');
    final labels = MaterialLocalizations.of(tester.element(swipe));
    await tap(keyed('finance-previous-month'));
    await tap(keyed('finance-transaction-old'));
    expect(
        find.descendant(
            of: dateField,
            matching: find.text(labels.formatMediumDate(oldDay))),
        findsOneWidget);
    await tap(find.text('cancel'));
    await tap(keyed('finance-add-transaction'));
    expect(
        find.descendant(
            of: dateField, matching: find.text(labels.formatMediumDate(now))),
        findsOneWidget);

    final account = keyed('finance-account-input');
    final calculator = keyed('finance-calculator-button');
    final category = keyed('finance-category-dropdown');
    final controlHeight = tester.getSize(account).height;
    expect(controlHeight, closeTo(40, 0.1));
    expect(tester.getSize(calculator).height, closeTo(controlHeight, 0.1));
    expect(tester.getSize(category).height, closeTo(controlHeight, 0.1));
    PopupMenuButton<String> menu(Finder control) =>
        tester.widget<PopupMenuButton<String>>(find.descendant(
          of: control,
          matching: find.byType(PopupMenuButton<String>),
        ));

    final accountMenu = menu(account);
    final categoryMenu = menu(category);
    expect(accountMenu.constraints, categoryMenu.constraints);
    expect(accountMenu.constraints!.maxHeight, 216);
    expect(accountMenu.menuPadding, categoryMenu.menuPadding);
    expect(accountMenu.position, categoryMenu.position);
    final accountRows = accountMenu.itemBuilder(tester.element(account));
    final categoryRows = categoryMenu.itemBuilder(tester.element(category));
    expect(accountRows.first.height, 40);
    expect(categoryRows.first.height, 40);
    await tap(keyed('finance-kind-income'));
    await tester.enterText(keyed('finance-amount'), '10.05');
    await tester.enterText(keyed('finance-category'), 'Salary');
    await tap(keyed('finance-save'));
    final saved = (await store.loadFinance())!.transactions.last;
    expect(saved.date, now);
    expect(saved.kind, FinanceKind.income);
    await tap(keyed('finance-back'));
    expect(keyed('finance-workspace'), findsNothing);
    expect(keyed('notes'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('calculator moves a long expression under the finger',
      (tester) async {
    TestPreferences.setMockInitialValues({
      'checklist.welcome.v1': true,
      'checklist.lastSeenVersion.v1': checklistRelease,
    });
    tester.view.physicalSize = const Size(350, 690);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    Future<void> tap(String key) async {
      await tester.tap(keyed(key));
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(const ChecklistApp());
    await tester.pumpAndSettle();
    tester.state<ScaffoldState>(find.byType(Scaffold)).openDrawer();
    await tester.pumpAndSettle();
    await tap('workspace-finance-button');
    await tap('finance-add-transaction');
    await tap('finance-calculator-button');

    final expression = keyed('finance-calculator-expression');
    final field = tester.widget<TextField>(expression);
    expect(
        find.descendant(
            of: keyed('finance-calculator-display'),
            matching: find.byType(TextField)),
        findsOneWidget);
    await tester.enterText(expression, '10/3*3${'+0,25' * 20}');
    await tester.pumpAndSettle();
    await tap('finance-calculator-key-+');
    await tap('finance-calculator-key-2');
    final expected = '10÷3×3${'+0,25' * 20}+2';
    expect(field.controller!.text, expected);
    final position = field.scrollController!.position;
    expect(position.pixels, closeTo(position.maxScrollExtent, 1));
    expect(position.maxScrollExtent, greaterThan(100));

    final start = position.pixels;
    final gesture = await tester.startGesture(tester.getCenter(expression));
    await gesture.moveBy(const Offset(60, 0));
    await tester.pump();
    expect(position.pixels, lessThan(start - 20));
    final afterRightDrag = position.pixels;
    await gesture.moveBy(const Offset(-35, 0));
    await tester.pump();
    expect(position.pixels, greaterThan(afterRightDrag + 20));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(field.controller!.text, expected);
    expect(tester.widget<Text>(keyed('finance-calculator-result')).data,
        '= 17.00');
    await tap('finance-calculator-done');
    expect(
        tester.widget<TextFormField>(keyed('finance-amount')).controller!.text,
        '17.00');
  });

  for (final (theme, name) in [
    ('boi', 'Boi'),
    ('pencil', 'Pencil'),
    ('pastel', 'Blue milk'),
    ('goth', 'Copper'),
    ('blackMetal', 'Black Metal'),
    ('pixel', 'Pixel'),
    ('cyberpunk', 'Cyberpunk'),
    ('sv', 'Scribble Valley'),
  ]) {
    testWidgets(
        '$name renders themed Finance stats and coloured calendar entries',
        (tester) async {
      TestPreferences.setMockInitialValues({
        'checklist.welcome.v1': true,
        'checklist.lastSeenVersion.v1': checklistRelease,
        'checklist.theme.v1': theme,
      });
      tester.view.physicalSize = const Size(350, 690);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final today = DateUtils.dateOnly(DateTime.now());
      final otherDay =
          DateTime(today.year, today.month, today.day == 1 ? 2 : 1);
      await LocalStore()
          .saveFinance(FinanceLedger(currency: 'GBP', transactions: [
        FinanceTransaction(
          id: 'pay',
          kind: FinanceKind.income,
          date: today,
          amount: 230,
          category: 'Salary',
          note: 'Regular payday',
          favourite: true,
        ),
        for (var index = 0; index < 19; index++)
          FinanceTransaction(
            id: 'expense-$index',
            kind: FinanceKind.expense,
            date: index == 0 ? today : otherDay,
            amount: 100 + 100 * index,
            category: 'Category ${index.toString().padLeft(2, '0')}',
            note: '',
          ),
      ]));

      Future<void> tap(Finder finder) async {
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      await tester.pumpWidget(const ChecklistApp());
      await tester.pumpAndSettle();
      tester.state<ScaffoldState>(find.byType(Scaffold)).openDrawer();
      await tester.pumpAndSettle();
      final shortcut = keyed('workspace-finance-button');
      if (theme == 'sv' || theme == 'pixel') {
        for (final name in ['checklist', 'finance']) {
          final glyph = keyed('workspace-$name-art');
          final dynamic painter = tester.widget<CustomPaint>(glyph).painter!;
          expect(
              painter.rows,
              name == 'checklist'
                  ? '1fd10310600c1990f10611011ff'
                  : '03805409211111f111092054038');
          expect(painter.colour, isA<Color>());
          final calendar = find.descendant(
              of: keyed('workspace-calendar-button'),
              matching: find.byType(CustomPaint));
          expect(
              tester.widgetList<CustomPaint>(calendar).any(
                  (paint) => paint.painter.runtimeType == painter.runtimeType),
              isTrue);
          expect(tester.getSize(glyph), const Size.square(28.5));
        }
      } else {
        expect(keyed('workspace-checklist-vector'), findsWidgets);
      }
      Size shortcutIconSize(Finder button) => tester.getSize(
            find.descendant(of: button, matching: find.bySubtype<Icon>()),
          );
      expect(shortcutIconSize(shortcut),
          shortcutIconSize(keyed('workspace-calendar-button')));
      expect(
          find.descendant(
              of: shortcut,
              matching: find.byIcon(theme == 'sv'
                  ? Icons.pie_chart_rounded
                  : Icons.pie_chart_outline)),
          findsOneWidget);
      await tap(shortcut);
      void verifyFrame(String period) {
        final frame = keyed('sv-finance-entries-$period');
        if (theme == 'sv') {
          final decoration = tester.widget<DecoratedSliver>(frame).decoration
              as ShapeDecoration;
          expect(decoration.color!.a, .75);
          expect((decoration.shape as OutlinedBorder).side.color,
              const Color(0xFF764330));
        } else {
          expect(frame, findsNothing);
        }
      }

      verifyFrame('daily');
      if (theme == 'sv') {
        await tap(keyed('finance-period-monthly'));
        verifyFrame('monthly');
        await tap(keyed('finance-period-daily'));
      }
      final fab =
          tester.widget<FloatingActionButton>(keyed('finance-add-transaction'));
      await tap(keyed('finance-add-transaction'));
      final amountField = keyed('finance-amount');
      await tester.enterText(amountField, '10.05');
      await tap(keyed('finance-calculator-button'));
      expect(keyed('finance-calculator-display'), findsOneWidget);
      final digit = keyed('finance-calculator-key-5');
      final keyShape =
          tester.widget<FilledButton>(digit).style!.shape!.resolve({})!;
      final digitColour = tester
          .widget<FilledButton>(digit)
          .style!
          .backgroundColor!
          .resolve({});
      final expectedShape = switch (theme) {
        'pencil' => '_PencilFrame',
        'goth' => '_CopperFrame',
        'cyberpunk' => 'BeveledRectangleBorder',
        'sv' => '_SvFrame',
        _ => 'RoundedRectangleBorder',
      };
      expect(keyShape.runtimeType.toString(), expectedShape);
      if (theme == 'pastel') {
        expect((keyShape as RoundedRectangleBorder).borderRadius,
            isNot(BorderRadius.zero));
      }
      await tap(keyed('finance-calculator-key-×'));
      await tap(digit);
      expect(
          tester
              .widget<FilledButton>(digit)
              .style!
              .backgroundColor!
              .resolve({}),
          digitColour);
      final calculatorResult = keyed('finance-calculator-result');
      expect(tester.widget<Text>(calculatorResult).data, '= 50.25');
      await tap(keyed('finance-calculator-key-⌫'));
      expect(tester.widget<Text>(calculatorResult).data, '—');
      await tap(keyed('finance-calculator-key-÷'));
      await tap(keyed('finance-calculator-key-0'));
      expect(
          tester
              .widget<FilledButton>(keyed('finance-calculator-done'))
              .onPressed,
          isNull);
      await tap(keyed('finance-calculator-key-⌫'));
      await tap(keyed('finance-calculator-key-+'));
      await tap(digit);
      await tap(keyed('finance-calculator-key-×'));
      await tap(keyed('finance-calculator-key-2'));
      expect(tester.widget<Text>(calculatorResult).data, '= 20.05');
      await tap(keyed('finance-calculator-done'));
      expect(
          tester.widget<TextFormField>(amountField).controller!.text, '20.05');
      await tap(find.text('cancel'));
      expect(
          (fab.shape! as OutlinedBorder).side.width, greaterThanOrEqualTo(2));
      expect(find.byIcon(Icons.star_border), findsNothing);
      expect(find.byIcon(Icons.bookmark_border_rounded), findsOneWidget);
      await tap(keyed('finance-bookmarks'));
      await tap(find.text('Salary').last);
      expect(keyed('finance-transaction-editor'), findsOneWidget);
      expect(find.byIcon(Icons.star_rounded), findsNothing);
      await tap(find.text('cancel'));
      await tap(keyed('finance-period-calendar'));
      final day = keyed('finance-calendar-day-${today.day}');
      final isLight =
          Theme.of(tester.element(day)).brightness == Brightness.light;
      Text amount(String label) => tester.widget<Text>(
            find.descendant(of: day, matching: find.text(label)),
          );
      expect(amount('£2.30').style!.color,
          isLight ? const Color(0xFF17613A) : const Color(0xFF77E69B));
      expect(amount('-£1.00').style!.color,
          isLight ? const Color(0xFFA41C32) : const Color(0xFFFF8890));

      await tap(keyed('finance-period-graphs'));
      verifyFrame('graphs');
      for (var index = 0; index < 4; index++) {
        expect(keyed('finance-graph-$index'), findsOneWidget);
      }
      expect(keyed('finance-note-menu-pay'), findsNothing);

      await tap(keyed('finance-tab-stats'));
      final panel = keyed('finance-pie-panel');
      final pie = keyed('finance-pie-chart');
      final legend = keyed('finance-pie-legend');
      final tab = keyed('finance-tab-transactions');
      expect(
          tester.getRect(tab).top - tester.getRect(panel).bottom, lessThan(18));
      final spendingPieSize = tester.getSize(pie);
      expect(spendingPieSize, const Size.square(180));
      final beforeScroll = tester.getRect(panel);
      await tester.drag(legend, const Offset(0, -350));
      await tester.pumpAndSettle();
      expect(tester.getRect(panel), beforeScroll);
      final scroll =
          find.descendant(of: legend, matching: find.byType(Scrollable));
      expect(tester.state<ScrollableState>(scroll).position.pixels,
          greaterThan(0));
      final dynamic painter = tester.widget<CustomPaint>(pie).painter;
      expect((painter.appearance as Enum).name,
          theme == 'goth' ? 'copper' : theme);
      if (theme == 'sv') {
        expect(
            tester.renderObject(pie),
            paints
              ..path(color: const Color(0xFF764330))
              ..clipPath());
      }
      final laser = keyed('finance-holographic-frame');
      expect(laser, theme == 'cyberpunk' ? findsOneWidget : findsNothing);
      expect(keyed('pencil-paper-finish'),
          theme == 'pencil' ? findsOneWidget : findsNothing);
      await tap(keyed('finance-pie-income'));
      expect(pie, findsOneWidget);
      expect(tester.getSize(pie), spendingPieSize);
      expect(laser, theme == 'cyberpunk' ? findsOneWidget : findsNothing);
      expect(find.text('Salary'), findsOneWidget);
      tester.view.physicalSize = const Size(300, 455);
      await tester.pumpAndSettle();
      final compactPieSize = tester.getSize(pie);
      expect(compactPieSize.width, inExclusiveRange(0, spendingPieSize.width));
      await tap(keyed('finance-pie-expenses'));
      expect(tester.getSize(pie), compactPieSize);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Scribble Valley Finance budgets animate a shared water bar',
      (tester) async {
    TestPreferences.setMockInitialValues({
      'checklist.welcome.v1': true,
      'checklist.lastSeenVersion.v1': checklistRelease,
      'checklist.theme.v1': 'sv',
    });
    final now = DateUtils.dateOnly(DateTime.now());
    final budget = FinanceBudget(month: financeMonth(now), limit: 2000);
    await LocalStore().saveFinance(FinanceLedger(
      currency: 'GBP',
      budgets: [budget],
      transactions: [
        FinanceTransaction(
            id: 'expense',
            kind: FinanceKind.expense,
            date: now,
            amount: 1200,
            category: 'Food',
            note: ''),
      ],
    ));
    tester.view.physicalSize = const Size(360, 750);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(const ChecklistApp());
    await tester.pumpAndSettle();
    tester.state<ScaffoldState>(find.byType(Scaffold)).openDrawer();
    await tester.pumpAndSettle();
    await tester.tap(keyed('workspace-finance-button'));
    await tester.pumpAndSettle();
    await tester.tap(keyed('finance-period-total'));
    await tester.pumpAndSettle();

    final water = keyed('finance-budget-water-${budget.key}');
    dynamic painter() => tester.widget<CustomPaint>(water).painter;
    expect(painter().value, closeTo(.6, .001));
    final phase = painter().flow as ValueNotifier<int>;
    final before = phase.value;
    await tester.pump(const Duration(milliseconds: 150));
    expect(phase.value, isNot(before));
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    await tester.pumpAndSettle();
    expect(painter().value, closeTo(.6, .001));
    expect(painter().flow, isNull);
  });

  testWidgets(
      'Finance calendar fills the viewport and fits income in day tiles',
      (tester) async {
    TestPreferences.setMockInitialValues({
      'checklist.welcome.v1': true,
      'checklist.lastSeenVersion.v1': checklistRelease,
      'checklist.theme.v1': 'sv',
    });
    final now = DateTime.now();
    final start = DateTime(now.year, now.month);
    final store = LocalStore();
    await store.saveFinance(FinanceLedger(currency: 'GBP', transactions: [
      for (var index = 0; index < 12; index++)
        FinanceTransaction(
            id: 'income-$index',
            kind: FinanceKind.income,
            date: start,
            amount: 125 + index,
            category: 'Salary',
            note: ''),
      FinanceTransaction(
          id: 'single-income',
          kind: FinanceKind.income,
          date: start.add(const Duration(days: 1)),
          amount: 875,
          category: 'Salary',
          note: ''),
    ]));
    tester.view.physicalSize = const Size(360, 750);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const ChecklistApp());
    await tester.pumpAndSettle();
    tester.state<ScaffoldState>(find.byType(Scaffold)).openDrawer();
    await tester.pumpAndSettle();
    await tester.tap(keyed('workspace-finance-button'));
    await tester.pumpAndSettle();

    final bar = tester.getRect(keyed('finance-period-bar'));
    final segments = [
      for (final period in ['daily', 'calendar', 'monthly', 'total', 'graphs'])
        tester.getRect(keyed('finance-period-$period')),
    ];
    expect(segments.first.left, bar.left);
    expect(segments.last.right, bar.right);
    for (var index = 1; index < segments.length; index++) {
      expect(segments[index].left, closeTo(segments[index - 1].right, .01));
      expect(segments[index].width, closeTo(segments.first.width, .01));
    }
    await tester.tap(keyed('finance-period-calendar'));
    await tester.pumpAndSettle();
    final grid = tester.getRect(keyed('finance-calendar-grid'));
    final add = keyed('finance-add-transaction');
    expect(grid.height, greaterThan(390));
    expect(tester.getTopLeft(add).dy - grid.bottom, inInclusiveRange(0, 15));
    final frame = tester.widget<FloatingActionButton>(add).shape;
    expect(frame, isA<RoundedRectangleBorder>());
    expect((frame as RoundedRectangleBorder).side.width, 2);
    expect(
        find.descendant(
            of: keyed('finance-calendar-day-1'), matching: find.text('...')),
        findsOneWidget);
    expect(
        find.descendant(
            of: keyed('finance-calendar-day-2'), matching: find.text('£8.75')),
        findsOneWidget);

    tester.view.physicalSize = const Size(320, 750);
    await tester.pumpAndSettle();
    final stacked = keyed('finance-month-stacked');
    final month = find.descendant(of: stacked, matching: find.byType(Text));
    expect(month, findsNWidgets(2));
    expect(tester.widget<Text>(month.last).data, '${now.year}');
    expect(tester.getBottomLeft(month.first).dy,
        lessThanOrEqualTo(tester.getTopLeft(month.last).dy));
    expect(tester.takeException(), isNull);
  });
}
