part of 'main.dart';

enum _FinanceView { transactions, stats, settings }

enum _FinancePeriod {
  daily('daily'),
  calendar('calendar'),
  monthly('monthly'),
  total('total'),
  graphs('graphs');

  const _FinancePeriod(this.label);
  final String label;
}

class _FinanceWorkspace extends StatefulWidget {
  const _FinanceWorkspace(this.store);

  final LocalStore store;

  @override
  State<_FinanceWorkspace> createState() => _FinanceWorkspaceState();
}

class _FinanceWorkspaceState extends State<_FinanceWorkspace> {
  late Future<FinanceLedger?> _load = widget.store.loadFinance();
  FinanceLedger? _edited;
  DateTime _date = DateUtils.dateOnly(DateTime.now());
  late FinanceLedger _ledger;
  DateTime get _month => _ledger.periodMonth(_date);
  DateTime get _start => _ledger.periodStart(_month);
  _FinanceView _view = _FinanceView.transactions;
  _FinancePeriod _period = _FinancePeriod.daily;
  final _landscapeX = ValueNotifier<double>(-1);

  @override
  void dispose() {
    _landscapeX.dispose();
    super.dispose();
  }

  void _panLandscape(double page) {
    _landscapeX.value =
        (2 * page / (_FinancePeriod.values.length - 1) - 1).clamp(-1.0, 1.0);
  }

  FinanceKind? _filter;
  String? _accountFilter;
  String _query = '';
  int? _expandedMonth;
  bool _searching = false;
  bool _yearly = false;
  bool _showIncome = false;
  bool _saving = false;

  Future<bool> _save(FinanceLedger updated) async {
    if (_saving) return false;
    setState(() => _saving = true);
    try {
      await widget.store.saveFinance(updated);
      if (mounted) setState(() => _edited = updated);
      return true;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: AppText('Could not save budgeting data.')),
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _transaction(FinanceLedger ledger,
      {FinanceTransaction? entry, FinanceTransaction? template}) async {
    var current = ledger;
    final result = await showDialog<List<FinanceTransaction>>(
      context: context,
      builder: (context) => _FinanceTransactionDialog(
        entry: entry,
        template: template,
        onAdd: (category) async {
          final next = current.copyWith(categories: [
            ...current.categories.where((item) => item.key != category.key),
            category
          ]);
          if (!await _save(next)) return false;
          current = next;
          return true;
        },
        ledger: ledger,
      ),
    );
    if (!mounted || result == null) return;
    final saved = await _save(current.copyWith(transactions: [
      ...ledger.transactions.where((item) => item.id != result.first.id),
      ...result,
    ]));
    if (mounted && saved) {
      setState(() {
        _date = result.first.date;
        _filter = null;
        _accountFilter = null;
        _query = '';
        _searching = false;
      });
    }
  }

  Future<void> _delete(FinanceLedger ledger, FinanceTransaction entry) async {
    if (!await _confirmFinance(context, 'Delete transaction?') || !mounted) {
      return;
    }
    await _save(ledger.copyWith(transactions: [
      ...ledger.transactions.where((item) => item.id != entry.id),
    ]));
  }

  Future<void> _bookmarks(FinanceLedger ledger) async {
    final bookmarked =
        ledger.transactions.where((entry) => entry.favourite).toList();
    final selected = await showDialog<FinanceTransaction>(
      context: context,
      builder: (context) => _popupAlert(
        context,
        title: const AppText('saved transactions'),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (bookmarked.isEmpty) const AppText('No saved transactions.'),
            for (final entry in bookmarked)
              ListTile(
                title: entry.kind == FinanceKind.transfer
                    ? const AppText('transfer')
                    : Text(entry.category),
                subtitle:
                    Text(_financeMoney(context, ledger.currency)(entry.amount)),
                onTap: () => Navigator.pop(context, entry),
              ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const AppText('close')),
        ],
      ),
    );
    if (selected != null && mounted) {
      await _transaction(ledger, template: selected);
    }
  }

  Future<void> _budget(FinanceLedger ledger, [FinanceBudget? current]) async {
    final result = await showDialog<({FinanceBudget? budget, bool remove})>(
      context: context,
      builder: (context) => _FinanceBudgetDialog(
        ledger: ledger,
        month: _month,
        budget: current,
      ),
    );
    if (result == null || !mounted) return;
    final updated = result.budget;
    await _save(ledger.copyWith(budgets: [
      for (final item in ledger.budgets)
        if (item.key != current?.key && item.key != updated?.key) item,
      if (!result.remove && updated != null) updated,
    ]));
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<FinanceLedger?>(
        future: _load,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Scaffold(
                body: Center(child: CircularProgressIndicator()));
          }
          if (snapshot.hasError) {
            return Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () =>
                      setState(() => _load = widget.store.loadFinance()),
                  child: const AppText(
                      'Could not open budgeting data. Tap to retry.'),
                ),
              ),
            );
          }
          final locale =
              WidgetsBinding.instance.platformDispatcher.locale.toString();
          final currency =
              NumberFormat.simpleCurrency(locale: locale).currencyName;
          final ledger = _edited ??
              snapshot.data ??
              FinanceLedger(
                currency:
                    financeCurrencies.contains(currency) ? currency! : 'GBP',
              );
          _ledger = ledger;
          return _workspace(context, ledger);
        },
      );

  Widget _workspace(BuildContext context, FinanceLedger ledger) {
    final theme = Theme.of(context);
    final showAdd = _view == _FinanceView.transactions;
    final money = _financeMoney(context, ledger.currency);
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        key: const ValueKey('finance-workspace'),
        floatingActionButton: showAdd
            ? FloatingActionButton(
                key: const ValueKey('finance-add-transaction'),
                tooltip: localizeText(context, 'add transaction'),
                backgroundColor: switch (theme.appearance) {
                  AppTheme.sv => _svControlFace(theme),
                  AppTheme.pixel ||
                  AppTheme.cyberpunk =>
                    theme.colorScheme.surface,
                  AppTheme.pastel => _milkSurface,
                  _ => theme.colorScheme.primary,
                },
                foregroundColor: switch (theme.appearance) {
                  AppTheme.sv => _svControlInk(theme),
                  AppTheme.pixel => theme.colorScheme.primary,
                  AppTheme.pastel => _pastelMutedInk,
                  _ => _contrastingInk(theme.colorScheme.primary),
                },
                shape: _financeAddFrame(theme),
                onPressed: _saving ? null : () => _transaction(ledger),
                child: _AppIcon(
                  Icons.add,
                  size: 28,
                  color: theme.appearance == AppTheme.cyberpunk
                      ? _brandYellow
                      : null,
                  cyberpunkEffect: false,
                ),
              )
            : null,
        bottomNavigationBar: Material(
          color: theme.dialogTheme.backgroundColor ?? theme.colorScheme.surface,
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Divider(
                    height: 1,
                    color: theme.colorScheme.outline.withValues(alpha: .5)),
                IntrinsicHeight(
                    child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                      SizedBox(
                        width: 44,
                        child: IconButton(
                          key: const ValueKey('finance-back'),
                          tooltip: MaterialLocalizations.of(context)
                              .backButtonTooltip,
                          style:
                              IconButton.styleFrom(shape: _pastelShape(theme)),
                          onPressed: _saving
                              ? null
                              : () => Navigator.maybePop(context),
                          icon: const _AppIcon(Icons.arrow_back_rounded,
                              size: 20),
                        ),
                      ),
                      for (final (tab, label, icon) in [
                        (
                          _FinanceView.transactions,
                          'transactions',
                          Icons.receipt_long_outlined
                        ),
                        (_FinanceView.stats, 'stats', _financePieIcon(theme)),
                        (
                          _FinanceView.settings,
                          'settings',
                          Icons.settings_outlined
                        ),
                      ])
                        Expanded(
                          child: Semantics(
                            selected: _view == tab,
                            child: TextButton(
                              key: ValueKey('finance-tab-${tab.name}'),
                              style: TextButton.styleFrom(
                                side: BorderSide.none,
                                foregroundColor: _view == tab
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.onSurface,
                                padding: const EdgeInsets.symmetric(
                                    vertical: 7, horizontal: 3),
                              ),
                              onPressed: () => setState(() => _view = tab),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _AppIcon(icon,
                                      size: 20, active: _view == tab),
                                  const SizedBox(height: 2),
                                  AppText(label, textAlign: TextAlign.center),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ])),
              ],
            ),
          ),
        ),
        body: _AppearanceBackdrop(
          landscapeX: _view == _FinanceView.transactions ? _landscapeX : null,
          child: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: _workspaceContents(context, ledger, money),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _workspaceContents(
      BuildContext context, FinanceLedger ledger, _FinanceMoney money) {
    if (_view == _FinanceView.stats) return _statistics(context, ledger, money);
    if (_view == _FinanceView.settings) {
      return ListView(
        key: ValueKey('finance-scroll-${_view.name}'),
        padding: const EdgeInsets.fromLTRB(13, 3, 13, 18),
        children: _settings(ledger, money),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(13, 3, 13, 0),
      child: LayoutBuilder(
        builder: (context, size) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: size.maxHeight * .65),
              child: SingleChildScrollView(
                primary: false,
                child: _activityControls(context, ledger),
              ),
            ),
            Expanded(
              child: _FinanceActivityPages(
                period: _period,
                onScroll: Theme.of(context).appearance == AppTheme.sv
                    ? _panLandscape
                    : null,
                onChanged: (period) => setState(() => _period = period),
                pageBuilder: (context, period) =>
                    _activityPage(context, ledger, money, period),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _activityControls(BuildContext context, FinanceLedger ledger) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _periodHeader(context,
            year: _period == _FinancePeriod.monthly,
            trailing: [
              IconButton(
                key: const ValueKey('finance-bookmarks'),
                tooltip: localizeText(context, 'saved transactions'),
                icon: const _AppIcon(Icons.bookmark_border_rounded),
                onPressed: _saving ? null : () => _bookmarks(ledger),
              ),
              IconButton(
                tooltip: localizeText(context, 'search transactions'),
                icon: _AppIcon(_searching ? Icons.close : Icons.search),
                onPressed: () => setState(() {
                  _searching = !_searching;
                  if (!_searching) _query = '';
                }),
              ),
              _FinanceMenu<String>(
                tooltip: localizeText(context, 'filter transactions'),
                icon: _AppIcon(Icons.tune, active: _filter != null),
                onSelected: (kind) => setState(() => _filter =
                    kind.isEmpty ? null : FinanceKind.values.byName(kind)),
                initialValue: _filter?.name ?? '',
                items: [
                  for (final (kind, label) in [
                    (null, 'all transactions'),
                    (FinanceKind.expense, 'expenses'),
                    (FinanceKind.income, 'income'),
                    (FinanceKind.transfer, 'transfers'),
                  ])
                    _FinanceMenuItem(kind?.name ?? '', AppText(label)),
                ],
              ),
            ]),
        if (_searching)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: TextFormField(
              initialValue: _query,
              autofocus: true,
              decoration: InputDecoration(
                  labelText: localizeText(context, 'search transactions')),
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
        if (_accountFilter != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: InputChip(
              label: Text(_accountLabel(context, ledger, _accountFilter!)),
              onDeleted: () => setState(() => _accountFilter = null),
            ),
          ),
        _financePanel(
          theme,
          Row(
            key: const ValueKey('finance-period-bar'),
            children: [
              for (final period in _FinancePeriod.values)
                Expanded(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: period == _FinancePeriod.values.last
                          ? null
                          : BorderDirectional(
                              end: BorderSide(
                                  color:
                                      scheme.outline.withValues(alpha: .42))),
                    ),
                    child: Semantics(
                      key: ValueKey('finance-period-selection-${period.name}'),
                      selected: period == _period,
                      child: TextButton(
                        key: ValueKey('finance-period-${period.name}'),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(0, 40),
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          side: BorderSide.none,
                          backgroundColor: period == _period
                              ? scheme.primary.withValues(alpha: .20)
                              : null,
                          foregroundColor: period == _period
                              ? scheme.primary
                              : scheme.onSurface,
                        ),
                        onPressed: () => setState(() => _period = period),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: AppText(period.label),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          padding: EdgeInsets.zero,
        ),
      ],
    );
  }

  Widget _activityPage(BuildContext context, FinanceLedger ledger,
      _FinanceMoney money, _FinancePeriod period) {
    final summary = period == _FinancePeriod.monthly
        ? FinanceMonthSummary.fromEntries(ledger.transactions.where(
            (entry) => ledger.periodMonth(entry.date).year == _month.year))
        : FinanceMonthSummary(ledger, _month);
    final query = _query.trim().toLowerCase();
    final visible = summary.transactions
        .where((item) =>
            (_filter == null || _filter == item.kind) &&
            (_accountFilter == null ||
                _accountFilter == item.account ||
                _accountFilter == item.destination) &&
            (query.isEmpty ||
                [
                  item.category,
                  item.note,
                  item.description,
                  ...item.tags,
                  _accountLabel(context, ledger, item.account)
                ].any((value) => value.toLowerCase().contains(query))))
        .toList();
    final theme = Theme.of(context);
    final framed = theme.appearance == AppTheme.sv &&
        const {
          _FinancePeriod.daily,
          _FinancePeriod.monthly,
          _FinancePeriod.graphs,
        }.contains(period);
    final totals = Padding(
      padding: EdgeInsets.only(top: 8, bottom: framed ? 0 : 9),
      child: _financeTotals(context, summary, money),
    );
    final rows = SliverList.list(
      children: switch (period) {
        _FinancePeriod.daily => _dayRows(context, ledger, visible, money),
        _FinancePeriod.calendar => _dayRows(
            context,
            ledger,
            visible
                .where((item) => DateUtils.isSameDay(item.date, _date))
                .toList(),
            money),
        _FinancePeriod.monthly => _monthRows(context, visible, money),
        _FinancePeriod.total => _budgets(context, ledger, summary, money),
        _FinancePeriod.graphs =>
          _expenseGraphs(context, ledger, _month, visible, money),
      },
    );
    return CustomScrollView(
      key: PageStorageKey('finance-scroll-${period.name}'),
      slivers: [
        SliverToBoxAdapter(child: totals),
        if (period == _FinancePeriod.calendar)
          SliverLayoutBuilder(
            builder: (context, constraints) {
              const floatingButtonSpace = 78.0;
              final gridHeight = math.max(
                _financeCalendarWeeks * 48.0 + 34,
                constraints.viewportMainAxisExtent -
                    constraints.precedingScrollExtent -
                    floatingButtonSpace,
              );
              return SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: floatingButtonSpace),
                  child: SizedBox(
                    height: gridHeight,
                    child: _financeCalendar(context, visible, money),
                  ),
                ),
              );
            },
          ),
        SliverPadding(
          padding: const EdgeInsets.only(bottom: 84),
          sliver: framed
              ? DecoratedSliver(
                  key: ValueKey('sv-finance-entries-${period.name}'),
                  decoration: ShapeDecoration(
                    color: (theme.custom(_ThemeColour.panel) ?? _svPaper)
                        .withValues(alpha: .75),
                    shape: _svControlFrame(theme),
                  ),
                  sliver: SliverPadding(
                    padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
                    sliver: rows,
                  ),
                )
              : rows,
        ),
      ],
    );
  }

  Widget _periodHeader(BuildContext context,
      {required bool year, List<Widget> trailing = const []}) {
    final labels = MaterialLocalizations.of(context);
    final step = year ? 12 : 1;
    final previous =
        _ledger.periodStart(DateUtils.addMonthsToMonthDate(_month, -step));
    final next =
        _ledger.periodStart(DateUtils.addMonthsToMonthDate(_month, step));
    return Row(children: [
      IconButton(
        key: const ValueKey('finance-previous-month'),
        tooltip: year
            ? localizeText(context, 'previous year')
            : labels.previousMonthTooltip,
        onPressed:
            previous.year < 1 ? null : () => setState(() => _date = previous),
        icon: const _AppIcon(Icons.chevron_left_rounded),
      ),
      Expanded(
        child: _periodLabel(context, labels, year: year),
      ),
      IconButton(
        key: const ValueKey('finance-next-month'),
        tooltip:
            year ? localizeText(context, 'next year') : labels.nextMonthTooltip,
        onPressed: next.year > 9999 ? null : () => setState(() => _date = next),
        icon: const _AppIcon(Icons.chevron_right_rounded),
      ),
      ...trailing,
    ]);
  }

  Widget _periodLabel(BuildContext context, MaterialLocalizations labels,
      {required bool year}) {
    final theme = Theme.of(context);
    final title = theme.textTheme.titleMedium;
    final yearText = labels.formatYear(_month);
    final dateText = year ? yearText : labels.formatMonthYear(_month);
    if (!year && _ledger.payday != 1) {
      final end =
          DateUtils.addDaysToDate(_ledger.periodEndExclusive(_month), -1);
      return FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
              '${labels.formatShortDate(_start)}\n– ${labels.formatShortDate(end)}',
              key: const ValueKey('finance-month'),
              style: title,
              textAlign: TextAlign.center));
    }
    final singleLine = Text(
      dateText,
      key: const ValueKey('finance-month'),
      style: title,
      maxLines: 2,
      textAlign: TextAlign.center,
    );
    if (year) return singleLine;
    return LayoutBuilder(builder: (context, size) {
      final measure = TextPainter(
        text: TextSpan(text: dateText, style: title),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      final fits = measure.width <= size.maxWidth;
      measure.dispose();
      if (fits) return singleLine;

      final locale = Localizations.localeOf(context).toString();
      return Semantics(
        label: dateText,
        excludeSemantics: true,
        child: Column(
          key: const ValueKey('finance-month-stacked'),
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(DateFormat.LLLL(locale).format(_month), style: title),
            ),
            Text(yearText, style: theme.textTheme.labelSmall),
          ],
        ),
      );
    });
  }

  List<Widget> _dayRows(BuildContext context, FinanceLedger ledger,
      List<FinanceTransaction> entries, _FinanceMoney money) {
    final labels = MaterialLocalizations.of(context);
    final theme = Theme.of(context);
    final inks = {
      for (final c in ledger.categories)
        if (c.colour != null) c.key: Color(c.colour!)
    };
    final defaultInk = switch (theme.appearance) {
      AppTheme.sv => const Color(0xff83421d),
      AppTheme.pastel => const Color(0xff1553a3),
      AppTheme.pencil => const Color(0xff535860),
      AppTheme.cyberpunk => _brandYellow,
      _ => theme.colorScheme.secondary,
    };
    final groups = <DateTime, List<FinanceTransaction>>{};
    for (final entry in entries) {
      (groups[entry.date] ??= []).add(entry);
    }
    return [
      if (entries.isEmpty)
        const Padding(
            padding: EdgeInsets.symmetric(vertical: 18),
            child: AppText('No transactions to show.')),
      for (final (index, group) in groups.entries.indexed) ...[
        if (index > 0)
          Divider(
              key: ValueKey('finance-day-divider-$index'),
              color: theme.colorScheme.outline),
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 8, 2, 2),
          child: Text(labels.formatFullDate(group.key),
              style: theme.textTheme.labelLarge
                  ?.copyWith(decoration: TextDecoration.underline)),
        ),
        for (final item in group.value)
          ListTile(
            key: ValueKey('finance-transaction-${item.id}'),
            contentPadding: const EdgeInsetsDirectional.only(start: 2),
            title:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (item.description.isNotEmpty || item.note.isNotEmpty)
                Text(item.description.isNotEmpty ? item.description : item.note,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              Text(
                  item.kind == FinanceKind.transfer
                      ? localizeText(context, 'transfer')
                      : item.category,
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: inks[
                              '${item.kind.name}:${financeCategoryKey(item.category)}'] ??
                          defaultInk)),
            ]),
            subtitle: Text([
              _accountLabel(context, ledger, item.account) +
                  (item.destination == null
                      ? ''
                      : ' → ${_accountLabel(context, ledger, item.destination!)}'),
              if (item.minute case final minute?)
                labels.formatTimeOfDay(
                    TimeOfDay(hour: minute ~/ 60, minute: minute % 60)),
              if (item.note.isNotEmpty && item.description.isNotEmpty)
                item.note,
              ...item.tags.map((tag) => '#$tag'),
            ].join(' · ')),
            onTap: _saving ? null : () => _transaction(ledger, entry: item),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(money(item.kind == FinanceKind.expense
                    ? -item.amount
                    : item.amount)),
                _FinanceMenu<bool>(
                  tooltip: localizeText(context, 'transaction options'),
                  enabled: !_saving,
                  onSelected: (edit) => edit
                      ? _transaction(ledger, entry: item)
                      : _delete(ledger, item),
                  items: const [
                    _FinanceMenuItem(true, AppText('edit')),
                    _FinanceMenuItem(false, AppText('delete')),
                  ],
                  icon: const _AppIcon(Icons.more_vert),
                ),
              ],
            ),
          ),
      ],
    ];
  }

  int get _financeCalendarWeeks =>
      (_start.weekday - DateTime.monday + _ledger.periodDays(_month) + 6) ~/ 7;

  Widget _financeCalendar(BuildContext context,
      List<FinanceTransaction> entries, _FinanceMoney money) {
    final theme = Theme.of(context);
    final labels = MaterialLocalizations.of(context);
    final offset = _start.weekday - DateTime.monday;
    final days = _ledger.periodDays(_month);
    final byDay = <DateTime, List<FinanceTransaction>>{};
    for (final entry in entries) {
      (byDay[entry.date] ??= []).add(entry);
    }
    return _financePanel(
      theme,
      Column(
        key: const ValueKey('finance-calendar-grid'),
        children: [
          SizedBox(
            height: 22,
            child: Row(children: [
              for (var index = 0; index < 7; index++)
                Expanded(
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(labels.narrowWeekdays[(index + 1) % 7]),
                    ),
                  ),
                ),
            ]),
          ),
          for (var row = 0; row < _financeCalendarWeeks; row++)
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var col = 0; col < 7; col++)
                    Expanded(
                      child: switch (row * 7 + col - offset + 1) {
                        final day when day >= 1 && day <= days => _financeDay(
                            context,
                            DateUtils.addDaysToDate(_start, day - 1),
                            byDay,
                            money),
                        _ => const SizedBox.shrink(),
                      },
                    ),
                ],
              ),
            ),
        ],
      ),
      padding: const EdgeInsets.all(6),
    );
  }

  Widget _financeDay(BuildContext context, DateTime date,
      Map<DateTime, List<FinanceTransaction>> byDay, _FinanceMoney money) {
    final theme = Theme.of(context);
    final labels = MaterialLocalizations.of(context);
    final entries = byDay[date] ?? const <FinanceTransaction>[];
    final day = date.day;
    final light = theme.brightness == Brightness.light;
    final amounts = [
      for (final entry in entries)
        if (entry.kind != FinanceKind.transfer)
          (
            text: money(entry.kind == FinanceKind.expense
                ? -entry.amount
                : entry.amount),
            colour: entry.kind == FinanceKind.income
                ? (light ? const Color(0xFF17613A) : const Color(0xFF77E69B))
                : (light ? const Color(0xFFA41C32) : const Color(0xFFFF8890)),
          ),
    ];
    return Semantics(
      selected: DateUtils.isSameDay(_date, date),
      label: labels.formatFullDate(date),
      child: TextButton(
        key: ValueKey(_ledger.payday == 1
            ? 'finance-calendar-day-$day'
            : 'finance-calendar-day-${calendarDateText(date)}'),
        style: TextButton.styleFrom(
          side: BorderSide(
              color: theme.colorScheme.outline.withValues(alpha: .3)),
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          foregroundColor: theme.colorScheme.onSurface,
          backgroundColor: DateUtils.isSameDay(_date, date)
              ? theme.colorScheme.primary.withValues(alpha: .18)
              : null,
        ),
        onPressed: () => setState(() => _date = date),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 17,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(labels.formatDecimal(day)),
              ),
            ),
            if (amounts.isNotEmpty)
              Expanded(child: _FinanceDayAmounts(amounts: amounts))
            else if (entries.isNotEmpty)
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.topStart,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(labels.formatDecimal(entries.length),
                        style: theme.textTheme.labelSmall),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _monthRows(BuildContext context,
      List<FinanceTransaction> entries, _FinanceMoney money) {
    final labels = MaterialLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final byMonth = <int, List<FinanceTransaction>>{};
    for (final item in entries) {
      (byMonth[_ledger.periodMonth(item.date).month] ??= []).add(item);
    }
    return [
      for (var month = 12; month >= 1; month--)
        _financeMonthRow(
            context, month, byMonth[month] ?? const [], money, labels, locale),
    ];
  }

  Widget _financeMonthRow(
      BuildContext context,
      int number,
      List<FinanceTransaction> entries,
      _FinanceMoney money,
      MaterialLocalizations labels,
      String locale) {
    final month = _ledger.periodStart(DateTime(_month.year, number));
    final end = DateUtils.addDaysToDate(_ledger.periodEndExclusive(month), -1);
    final weeks = <DateTime, List<FinanceTransaction>>{};
    for (var day = month;
        !day.isAfter(end);
        day = DateUtils.addDaysToDate(day, 1)) {
      weeks.putIfAbsent(calendarWeekStart(day), () => []);
    }
    for (final entry in entries) {
      weeks[calendarWeekStart(entry.date)]!.add(entry);
    }
    return Column(children: [
      ListTile(
        contentPadding: EdgeInsets.zero,
        key: ValueKey('finance-month-row-$number'),
        title: Text(DateFormat.MMMM(locale).format(month)),
        subtitle: _financeTotals(
            context, FinanceMonthSummary.fromEntries(entries), money,
            compact: true),
        trailing: _AppIcon(
            _expandedMonth == number ? Icons.expand_less : Icons.expand_more),
        onTap: () => setState(
            () => _expandedMonth = _expandedMonth == number ? null : number),
      ),
      if (_expandedMonth == number)
        for (final week in weeks.entries.toList().reversed)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 3, 4, 8),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                      '${labels.formatShortDate(week.key.isBefore(month) ? month : week.key)} – '
                      '${labels.formatShortDate(DateUtils.addDaysToDate(week.key, 6).isAfter(end) ? end : DateUtils.addDaysToDate(week.key, 6))}'),
                  _financeTotals(context,
                      FinanceMonthSummary.fromEntries(week.value), money,
                      compact: true),
                ]),
          ),
      const Divider(height: 1),
    ]);
  }

  List<Widget> _budgets(BuildContext context, FinanceLedger ledger,
      FinanceMonthSummary summary, _FinanceMoney money) {
    final limits = ledger.budgets.where((item) => item.month == _month).toList()
      ..sort((a, b) => (a.category ?? '').compareTo(b.category ?? ''));
    return [
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: OutlinedButton(
          key: const ValueKey('finance-set-budget'),
          onPressed: _saving ? null : () => _budget(ledger),
          child: const AppText('set budget'),
        ),
      ),
      if (limits.isEmpty)
        const AppText('Set a limit for the month or a spending category.'),
      for (final limit in limits)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: _financePanel(
            Theme.of(context),
            _financeBudgetRow(context, limit, summary.spentOn(limit.category),
                money, _saving ? null : () => _budget(ledger, limit)),
          ),
        ),
    ];
  }

  Widget _statistics(
      BuildContext context, FinanceLedger ledger, _FinanceMoney money) {
    final header = _periodHeader(context, year: _yearly, trailing: [
      _FinanceMenu<bool>(
        key: const ValueKey('finance-stats-period'),
        tooltip: localizeText(context, 'stats period'),
        initialValue: _yearly,
        onSelected: (value) => setState(() => _yearly = value),
        items: const [
          _FinanceMenuItem(false, AppText('monthly')),
          _FinanceMenuItem(true, AppText('yearly')),
        ],
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          child: AppText(_yearly ? 'yearly' : 'monthly'),
        ),
      ),
    ]);
    const padding = EdgeInsets.fromLTRB(13, 3, 13, 10);
    if (_yearly) {
      return ListView(
        key: const ValueKey('finance-scroll-stats'),
        padding: padding,
        children: [
          header,
          const SizedBox(height: 8),
          _FinanceYearStats(
            ledger: ledger,
            year: _month.year,
            money: money,
            onMonth: (month) => setState(() {
              _date = ledger.periodStart(DateTime(_month.year, month));
              _yearly = false;
            }),
          ),
        ],
      );
    }
    return Padding(
      padding: padding,
      child: Column(
        children: [
          header,
          const SizedBox(height: 8),
          Expanded(
            child: _FinancePie(
              categories: ledger.categories,
              summary: FinanceMonthSummary(ledger, _month),
              income: _showIncome,
              money: money,
              onIncomeChanged: (value) => setState(() => _showIncome = value),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _settings(FinanceLedger ledger, _FinanceMoney money) => [
        _FinanceSettings(
          ledger: ledger,
          money: money,
          onSave: _save,
          disabled: _saving,
          onAccount: (id) => setState(() {
            _view = _FinanceView.transactions;
            _period = _FinancePeriod.daily;
            _panLandscape(_period.index.toDouble());
            _accountFilter = id;
          }),
        ),
      ];
}

class _FinanceActivityPages extends StatefulWidget {
  const _FinanceActivityPages({
    this.onScroll,
    required this.period,
    required this.onChanged,
    required this.pageBuilder,
  });

  final ValueChanged<double>? onScroll;
  final _FinancePeriod period;
  final ValueChanged<_FinancePeriod> onChanged;
  final Widget Function(BuildContext, _FinancePeriod) pageBuilder;

  @override
  State<_FinanceActivityPages> createState() => _FinanceActivityPagesState();
}

class _FinanceActivityPagesState extends State<_FinanceActivityPages> {
  late final PageController _pages =
      PageController(initialPage: widget.period.index)
        ..addListener(() {
          if (widget.onScroll != null && _pages.hasClients) {
            widget.onScroll!(_pages.page ?? widget.period.index.toDouble());
          }
        });
  double _drag = 0;

  @override
  void didUpdateWidget(covariant _FinanceActivityPages oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.period == widget.period) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final target = widget.period.index;
      if (!_pages.hasClients) {
        widget.onScroll?.call(target.toDouble());
        return;
      }
      if (_pages.page?.round() != target) _pages.jumpToPage(target);
    });
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const key = ValueKey('finance-period-swipe');
    if (MediaQuery.disableAnimationsOf(context)) {
      return GestureDetector(
        key: key,
        behavior: HitTestBehavior.translucent,
        onHorizontalDragStart: (_) => _drag = 0,
        onHorizontalDragUpdate: (details) => _drag += details.primaryDelta ?? 0,
        onHorizontalDragEnd: (details) {
          final velocity = details.primaryVelocity ?? 0;
          if (_drag.abs() < 34 && velocity.abs() < 250) return;
          final movement = _drag.abs() >= 34 ? _drag : velocity;
          final forward = (movement < 0) !=
              (Directionality.of(context) == TextDirection.rtl);
          final next = widget.period.index + (forward ? 1 : -1);
          if (next >= 0 && next < _FinancePeriod.values.length) {
            widget.onChanged(_FinancePeriod.values[next]);
          }
        },
        child: widget.pageBuilder(context, widget.period),
      );
    }
    return PageView.builder(
      key: key,
      controller: _pages,
      itemCount: _FinancePeriod.values.length,
      onPageChanged: (index) {
        final period = _FinancePeriod.values[index];
        if (period != widget.period) widget.onChanged(period);
      },
      itemBuilder: (context, index) =>
          widget.pageBuilder(context, _FinancePeriod.values[index]),
    );
  }
}

class _FinanceDayAmounts extends StatelessWidget {
  const _FinanceDayAmounts({required this.amounts});

  final List<({String text, Color colour})> amounts;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.labelSmall?.copyWith(height: 1.1);
    final scale = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    final line = TextPainter(
      text: TextSpan(text: '0', style: style),
      textDirection: direction,
      textScaler: scale,
    );
    final lineHeight = line.preferredLineHeight;
    line.dispose();
    return LayoutBuilder(
      builder: (context, size) {
        final capacity = (size.maxHeight / lineHeight).floor();
        if (capacity < 1) return const SizedBox.shrink();
        final overflow = amounts.length > capacity;
        return Semantics(
          label: amounts.map((amount) => amount.text).join(', '),
          excludeSemantics: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final amount
                  in amounts.take(overflow ? capacity - 1 : capacity))
                Text(amount.text,
                    style: style?.copyWith(color: amount.colour),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              if (overflow) Text('...', style: style, maxLines: 1),
            ],
          ),
        );
      },
    );
  }
}

typedef _FinanceMoney = String Function(int);

_FinanceMoney _financeMoney(BuildContext context, String currency) {
  final format = NumberFormat.simpleCurrency(
    locale: Localizations.localeOf(context).toString(),
    name: currency,
    decimalDigits: 2,
  );
  return (minor) => format.format(minor / 100);
}

Future<bool> _confirmFinance(BuildContext context, String title) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => _popupAlert(
        context,
        title: AppText(title),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const AppText('cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const AppText('delete')),
        ],
      ),
    ) ??
    false;

Widget _financeTotals(
    BuildContext context, FinanceMonthSummary summary, _FinanceMoney money,
    {bool compact = false}) {
  final theme = Theme.of(context);
  final row = Row(children: [
    for (final (label, amount, ink) in [
      ('income', summary.income, theme.colorScheme.primary),
      ('expenses', summary.expenses, theme.colorScheme.error),
      ('balance', summary.balance, theme.colorScheme.onSurface),
    ])
      Expanded(
        child: Column(
          children: [
            AppText(label,
                textAlign: TextAlign.center, style: theme.textTheme.labelSmall),
            FittedBox(
              child: Text(
                money(amount),
                key: compact ? null : ValueKey('finance-total-$label'),
                style: (compact
                        ? theme.textTheme.bodyMedium
                        : theme.textTheme.titleMedium)
                    ?.copyWith(color: ink),
              ),
            ),
          ],
        ),
      ),
  ]);
  return compact ? row : _financePanel(theme, row);
}

Widget _financeBudgetRow(BuildContext context, FinanceBudget budget, int spent,
    _FinanceMoney money, VoidCallback? edit) {
  final theme = Theme.of(context);
  final remaining = budget.limit - spent;
  final category = budget.category;
  final progress = (spent / budget.limit).clamp(0, 1).toDouble();
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(children: [
        Expanded(
            child: category == null
                ? const AppText('overall budget')
                : Text(category)),
        IconButton(
            tooltip: localizeText(context, 'edit budget'),
            onPressed: edit,
            icon: const _AppIcon(Icons.edit_outlined)),
      ]),
      if (theme.appearance == AppTheme.sv)
        _SvWaterBar(
          key: ValueKey(budget.key),
          value: progress,
          height: 6,
          paintKey: ValueKey('finance-budget-water-${budget.key}'),
        )
      else
        LinearProgressIndicator(
          value: progress,
          color: remaining < 0
              ? theme.colorScheme.error
              : theme.colorScheme.primary,
          borderRadius: _pastelRadius(theme),
        ),
      const SizedBox(height: 5),
      AppText('{spent} of {limit}',
          arguments: {'spent': money(spent), 'limit': money(budget.limit)}),
      AppText(remaining >= 0 ? '{amount} left' : '{amount} over budget',
          arguments: {'amount': money(remaining.abs())}),
    ],
  );
}

Widget _financePanel(
  ThemeData theme,
  Widget child, {
  EdgeInsets padding = const EdgeInsets.all(12),
}) {
  return _taskSurface(
    theme,
    DecoratedBox(
      decoration: ShapeDecoration(
        shape: theme.appearance == AppTheme.pastel ||
                theme.appearance == AppTheme.sv
            ? const RoundedRectangleBorder()
            : theme.dialogTheme.shape!,
        color: theme.appearance == AppTheme.pastel ||
                theme.appearance == AppTheme.sv
            ? Colors.transparent
            : theme.dialogTheme.backgroundColor ?? theme.colorScheme.surface,
      ),
      child: Padding(
        padding: padding,
        child: Material(type: MaterialType.transparency, child: child),
      ),
    ),
    completed: false,
  );
}

OutlinedBorder _financeAddFrame(ThemeData theme) {
  final scheme = theme.colorScheme;
  final side = BorderSide(color: scheme.onSurface, width: 2);
  return switch (theme.appearance) {
    AppTheme.cyberpunk => _CyberpunkCalendarDay(
        const BorderSide(color: _brandYellow, width: 2),
        selected: true),
    AppTheme.sv => _svControlFrame(theme),
    AppTheme.pastel => RoundedRectangleBorder(
        borderRadius: _pastelRadius(theme),
        side: const BorderSide(color: _pastelMutedInk, width: 2)),
    AppTheme.copper => _copperFrame(
        theme,
        RoundedRectangleBorder(
            side: BorderSide(color: scheme.outline, width: 2))),
    AppTheme.pixel =>
      RoundedRectangleBorder(side: BorderSide(color: scheme.primary, width: 2)),
    AppTheme.pencil => _PencilFrame(side: side),
    _ => RoundedRectangleBorder(side: side),
  };
}

IconData _financePieIcon(ThemeData theme) => theme.appearance == AppTheme.sv
    ? Icons.pie_chart_rounded
    : Icons.pie_chart_outline;
