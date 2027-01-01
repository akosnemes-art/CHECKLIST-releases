part of 'main.dart';

const _financeSeparator = ' / ';

String _accountName(BuildContext context, FinanceAccount account) =>
    account.name.isNotEmpty
        ? account.name
        : localizeText(context, account.type.name);

String _accountLabel(BuildContext context, FinanceLedger ledger, String id) {
  for (final account in ledger.accounts) {
    if (account.id == id) return _accountName(context, account);
  }
  return id;
}

List<String> _financeCategoryNames(
    BuildContext context, FinanceLedger ledger, FinanceKind kind,
    {bool presetsEnabled = true}) {
  final presets = kind == FinanceKind.income
      ? const ['salary', 'gifts', 'other income']
      : const [
          'food',
          'housing',
          'transport',
          'shopping',
          'health',
          'entertainment',
          'pets',
          'education',
          'other'
        ];
  final names = <String, String>{};
  void add(String name) =>
      names.putIfAbsent(financeCategoryKey(name), () => name);
  final configured = ledger.categories.where((item) => item.kind == kind);
  for (final item in configured) {
    add(item.name);
  }
  if (presetsEnabled) {
    for (final preset in presets) {
      add(localizeText(context, preset));
    }
  }
  for (final item in ledger.transactions.where((entry) => entry.kind == kind)) {
    add(item.category);
  }
  if (kind == FinanceKind.expense) {
    for (final budget in ledger.budgets) {
      if (budget.category case final category?) add(category);
    }
  }
  final hidden = configured
      .where((item) => item.hidden)
      .map((item) => financeCategoryKey(item.name))
      .toSet();
  return [
    for (final name in names.values)
      if (!hidden.contains(financeCategoryKey(name))) name,
  ];
}

class _FinanceSettings extends StatefulWidget {
  const _FinanceSettings(
      {required this.ledger,
      required this.money,
      required this.onSave,
      required this.disabled,
      required this.onAccount});

  final FinanceLedger ledger;
  final _FinanceMoney money;
  final Future<bool> Function(FinanceLedger) onSave;
  final bool disabled;
  final ValueChanged<String> onAccount;

  @override
  State<_FinanceSettings> createState() => _FinanceSettingsState();
}

class _FinanceSettingsState extends State<_FinanceSettings> {
  FinanceKind _kind = FinanceKind.expense;

  Future<void> _account([FinanceAccount? current]) async {
    final entry = await showDialog<FinanceAccount>(
      context: context,
      builder: (context) => _FinanceAccountDialog(
          account: current, currency: widget.ledger.currency),
    );
    if (entry == null || !mounted) return;
    final ledger = widget.ledger;
    await widget.onSave(ledger.copyWith(accounts: [
      for (final item in ledger.accounts) item.id == entry.id ? entry : item,
      if (current == null) entry,
    ]));
  }

  List<FinanceCategory> _categories() {
    final ledger = widget.ledger;
    final configured = {for (final c in ledger.categories) c.key: c};
    return [
      for (final name in _financeCategoryNames(context, ledger, _kind,
          presetsEnabled: false))
        configured['${_kind.name}:${financeCategoryKey(name)}'] ??
            FinanceCategory(_kind, name),
    ];
  }

  Future<void> _remove(FinanceCategory category) async {
    final ledger = widget.ledger;
    // Keep a marker so historical transaction labels don't recreate the item.
    await widget.onSave(ledger.copyWith(categories: [
      ...ledger.categories.where((item) => item.key != category.key),
      FinanceCategory(category.kind, category.name,
          hidden: true, colour: category.colour)
    ]));
  }

  Future<void> _category([FinanceCategory? current]) async {
    final ledger = widget.ledger;
    final items = _categories();
    final removed = {
      for (final item in ledger.categories)
        if (item.kind == _kind && item.hidden) financeCategoryKey(item.name),
    };

    final result = await showDialog<({String name, int? colour})>(
      context: context,
      builder: (context) => _FinanceCategoryDialog(
        existing: current?.name,
        reserved: removed,
        colour: current?.colour,
        items: [
          for (final item in items) item.name,
          // Prevent renames from merging with historical categories and
          // creating duplicate budget keys. Explicit re-adding remains valid.
          if (current != null) ...removed,
        ],
        parents: _financeCategoryNames(context, ledger, _kind),
        subcategories: ledger.subcategories,
      ),
    );
    if (result == null || !mounted) return;
    final selected = result.name;
    final old = current?.name;
    String rename(String value) {
      if (old == null) return value;
      if (removed.contains(financeCategoryKey(value))) return value;
      if (financeCategoryKey(value) == financeCategoryKey(old)) return selected;
      final prefix = '$old$_financeSeparator';
      if (value.toLowerCase().startsWith(prefix.toLowerCase())) {
        return '$selected${value.substring(old.length)}';
      }
      return value;
    }

    final updated = [
      for (final item in items)
        FinanceCategory(_kind, rename(item.name),
            colour: item.key == current?.key ? result.colour : item.colour),
      if (current == null)
        FinanceCategory(_kind, selected, colour: result.colour),
    ];
    final keys = updated.map((item) => item.key).toSet();
    await widget.onSave(ledger.copyWith(
      categories: [
        ...ledger.categories.where((item) =>
            item.kind != _kind || (item.hidden && !keys.contains(item.key))),
        ...updated,
      ],
      transactions: [
        for (final item in ledger.transactions)
          item.kind == _kind
              ? item.copyWith(category: rename(item.category))
              : item,
      ],
      budgets: [
        for (final item in ledger.budgets)
          _kind == FinanceKind.expense && item.category != null
              ? FinanceBudget(
                  month: item.month,
                  limit: item.limit,
                  category: rename(item.category!))
              : item,
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    final ledger = widget.ledger;
    final theme = Theme.of(context);
    final categories = _categories();
    var assets = 0;
    var liabilities = 0;
    final tomorrow = DateUtils.addDaysToDate(DateTime.now(), 1);
    final balances = {
      for (final item in ledger.accounts)
        item.id: ledger.accountBalance(item, before: tomorrow),
    };
    for (final amount in balances.values) {
      if (amount < 0) {
        liabilities -= amount;
      } else {
        assets += amount;
      }
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ListTile(
        contentPadding: EdgeInsets.zero,
        title: const AppText('budget period'),
        trailing: _FinanceMenu<int>(
          key: const ValueKey('finance-payday'),
          tooltip: localizeText(context, 'budget period'),
          enabled: !widget.disabled,
          initialValue: ledger.payday,
          onSelected: (day) => widget.onSave(ledger.copyWith(payday: day)),
          items: [
            const _FinanceMenuItem(1, AppText('monthly')),
            for (var day = 2; day <= 31; day++)
              _FinanceMenuItem(
                  day,
                  Text(
                      '${localizeText(context, 'payday')} · ${MaterialLocalizations.of(context).formatDecimal(day)}')),
          ],
          child: Padding(
              padding: const EdgeInsets.all(8),
              child: Text(ledger.payday == 1
                  ? localizeText(context, 'monthly')
                  : '${localizeText(context, 'payday')} · ${MaterialLocalizations.of(context).formatDecimal(ledger.payday)} ▾')),
        ),
      ),
      ListTile(
        contentPadding: EdgeInsets.zero,
        title: const AppText('currency'),
        trailing: _FinanceMenu<String>(
          key: const ValueKey('finance-currency'),
          enabled: ledger.isEmpty && !widget.disabled,
          tooltip: localizeText(context, 'currency'),
          initialValue: ledger.currency,
          onSelected: (code) => widget.onSave(ledger.copyWith(currency: code)),
          items: [
            for (final code in financeCurrencies)
              _FinanceMenuItem(code, Text(code)),
          ],
          child: Padding(
              padding: const EdgeInsets.all(8), child: Text(ledger.currency)),
        ),
      ),
      const SizedBox(height: 8),
      _financePanel(
          theme,
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(
                  child:
                      AppText('accounts', style: theme.textTheme.titleMedium)),
              IconButton(
                key: const ValueKey('finance-add-account'),
                tooltip: localizeText(context, 'add account'),
                onPressed: widget.disabled ? null : () => _account(),
                icon: const _AppIcon(Icons.add),
              ),
            ]),
            Row(children: [
              for (final (label, amount) in [
                ('assets', assets),
                ('liabilities', liabilities),
                ('net worth', assets - liabilities)
              ])
                Expanded(
                    child: Column(children: [
                  AppText(label,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelSmall),
                  FittedBox(child: Text(widget.money(amount))),
                ])),
            ]),
            for (final type in FinanceAccountType.values)
              if (ledger.accounts.any((item) => item.type == type)) ...[
                const SizedBox(height: 8),
                AppText(type.name, style: theme.textTheme.labelLarge),
                for (final account
                    in ledger.accounts.where((item) => item.type == type))
                  ListTile(
                    key: ValueKey('finance-account-${account.id}'),
                    contentPadding: EdgeInsets.zero,
                    title: Text(_accountName(context, account)),
                    subtitle: Text(widget.money(balances[account.id]!)),
                    onTap: () => widget.onAccount(account.id),
                    trailing: IconButton(
                      tooltip: localizeText(context, 'edit account'),
                      onPressed:
                          widget.disabled ? null : () => _account(account),
                      icon: const _AppIcon(Icons.edit_outlined),
                    ),
                  ),
              ],
          ])),
      const SizedBox(height: 10),
      _financePanel(
          theme,
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(
                  child: AppText('categories',
                      style: theme.textTheme.titleMedium)),
              IconButton(
                key: const ValueKey('finance-add-category'),
                tooltip: localizeText(context, 'add category'),
                onPressed: widget.disabled ? null : () => _category(),
                icon: const _AppIcon(Icons.add),
              ),
            ]),
            _FinanceSwitchTile(
              key: const ValueKey('finance-subcategories'),
              title: const AppText('subcategories'),
              value: ledger.subcategories,
              onChanged: widget.disabled
                  ? null
                  : (value) =>
                      widget.onSave(ledger.copyWith(subcategories: value)),
            ),
            Wrap(spacing: 6, children: [
              for (final (kind, label) in [
                (FinanceKind.expense, 'expenses'),
                (FinanceKind.income, 'income')
              ])
                ChoiceChip(
                  selected: kind == _kind,
                  label: AppText(label),
                  onSelected: (_) => setState(() => _kind = kind),
                ),
            ]),
            for (final category in categories)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(category.name),
                leading: category.colour == null
                    ? null
                    : ColoredBox(
                        color: Color(category.colour!),
                        child: const SizedBox.square(dimension: 18)),
                onTap: widget.disabled ? null : () => _category(category),
                trailing: _FinanceMenu<String>(
                  enabled: !widget.disabled,
                  tooltip: localizeText(context, 'category settings'),
                  onSelected: (action) {
                    if (action == 'edit') {
                      _category(category);
                      return;
                    }
                    _remove(category);
                  },
                  items: const [
                    _FinanceMenuItem('edit', AppText('edit')),
                    _FinanceMenuItem('remove', AppText('remove')),
                  ],
                  icon: const _AppIcon(Icons.more_vert),
                ),
              ),
          ])),
    ]);
  }
}

class _FinanceAccountDialog extends StatefulWidget {
  const _FinanceAccountDialog({required this.account, required this.currency});
  final FinanceAccount? account;
  final String currency;

  @override
  State<_FinanceAccountDialog> createState() => _FinanceAccountDialogState();
}

class _FinanceAccountDialogState extends State<_FinanceAccountDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.account?.name);
  late final _opening = TextEditingController(
      text: financeAmountInput(widget.account?.opening.abs() ?? 0));
  late FinanceAccountType _type =
      widget.account?.type ?? FinanceAccountType.cash;
  late bool _negative = (widget.account?.opening ?? 0) < 0;

  @override
  void dispose() {
    _name.dispose();
    _opening.dispose();
    super.dispose();
  }

  int? get _balance {
    final value = _opening.text.trim();
    if (value.isEmpty || RegExp(r'^0+(?:[.,]0{1,2})?$').hasMatch(value)) {
      return 0;
    }
    return parseFinanceAmount(value);
  }

  @override
  Widget build(BuildContext context) => _popupAlert(
        context,
        title: AppText(widget.account == null ? 'add account' : 'edit account'),
        scrollable: true,
        content: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  key: const ValueKey('finance-account-name'),
                  controller: _name,
                  maxLength: 48,
                  decoration: InputDecoration(
                      labelText: localizeText(context, 'account name'),
                      hintText: localizeText(context, _type.name),
                      counterText: ''),
                ),
                _FinanceDropdown<FinanceAccountType>(
                  initialValue: _type,
                  label: localizeText(context, 'account type'),
                  items: [
                    for (final type in FinanceAccountType.values)
                      _FinanceMenuItem(type, AppText(type.name)),
                  ],
                  onChanged: (type) => setState(() => _type = type),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  key: const ValueKey('finance-account-opening'),
                  controller: _opening,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                      labelText: localizeText(context, 'opening balance'),
                      suffixText: widget.currency),
                  validator: (_) => _balance == null
                      ? localizeText(context,
                          'Enter an amount with up to two decimal places.')
                      : null,
                ),
                _FinanceSwitchTile(
                  title: const AppText('negative opening balance'),
                  value: _negative,
                  onChanged: (value) => setState(() => _negative = value),
                ),
              ],
            )),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const AppText('cancel')),
          FilledButton(
            key: const ValueKey('finance-account-save'),
            onPressed: () {
              if (!_form.currentState!.validate()) return;
              Navigator.pop(
                  context,
                  FinanceAccount(
                    widget.account?.id ??
                        DateTime.now().microsecondsSinceEpoch.toString(),
                    _name.text.trim(),
                    _type,
                    opening: _negative ? -_balance! : _balance!,
                  ));
            },
            child: const AppText('save'),
          ),
        ],
      );
}

class _FinanceCategoryDialog extends StatefulWidget {
  const _FinanceCategoryDialog(
      {required this.existing,
      required this.reserved,
      required this.colour,
      required this.parents,
      required this.items,
      required this.subcategories});
  final Set<String> reserved;
  final String? existing;
  final int? colour;
  final List<String> parents;
  final List<String> items;
  final bool subcategories;

  @override
  State<_FinanceCategoryDialog> createState() => _FinanceCategoryDialogState();
}

class _FinanceCategoryDialogState extends State<_FinanceCategoryDialog> {
  final _form = GlobalKey<FormState>();
  HSLColor? _chosen;
  late final _name = TextEditingController(
      text: widget.existing?.split(_financeSeparator).last);
  late String _parent = (widget.existing?.contains(_financeSeparator) ?? false)
      ? widget.existing!.split(_financeSeparator).first
      : '';

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String get _fullName => [if (_parent.isNotEmpty) _parent, _name.text.trim()]
      .join(_financeSeparator);

  @override
  Widget build(BuildContext context) {
    final colour = _chosen ??
        HSLColor.fromColor(widget.colour == null
            ? Theme.of(context).colorScheme.primary
            : Color(widget.colour!));
    final parents = {
      if (_parent.isNotEmpty) _parent,
      ...widget.parents.where((item) =>
          item != widget.existing && !item.contains(_financeSeparator)),
    };
    return _popupAlert(
      context,
      title:
          AppText(widget.existing == null ? 'add category' : 'edit category'),
      scrollable: true,
      content: Form(
          key: _form,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextFormField(
              key: const ValueKey('finance-category-name'),
              controller: _name,
              textCapitalization: TextCapitalization.none,
              maxLength: 48,
              decoration: InputDecoration(
                  labelText: localizeText(context, 'category'),
                  counterText: ''),
              validator: (value) {
                if (value == null ||
                    value.trim().isEmpty ||
                    value.contains(_financeSeparator)) {
                  return localizeText(context, 'Enter a category.');
                }
                final name = financeCategoryKey(_fullName);
                final existing = financeCategoryKey(widget.existing ?? '');
                final renamed =
                    widget.items.map(financeCategoryKey).map((item) {
                  if (item == existing) return name;
                  if (existing.isNotEmpty &&
                      !widget.reserved.contains(item) &&
                      item.startsWith('$existing$_financeSeparator')) {
                    return '$name${item.substring(existing.length)}';
                  }
                  return item;
                }).toList();
                return renamed.toSet().length != renamed.length ||
                        (existing.isEmpty && renamed.contains(name))
                    ? localizeText(context, 'This category already exists.')
                    : null;
              },
            ),
            if (widget.subcategories &&
                (widget.existing == null || _parent.isNotEmpty))
              _FinanceDropdown<String>(
                initialValue: _parent,
                label: localizeText(context, 'parent category'),
                items: [
                  const _FinanceMenuItem('', AppText('none')),
                  for (final parent in parents)
                    _FinanceMenuItem(parent, Text(parent)),
                ],
                onChanged: (value) => setState(() => _parent = value),
              ),
            const SizedBox(height: 12),
            Container(height: 20, color: colour.toColor()),
            for (final (label, value, max, change) in [
              ('hue', colour.hue, 360.0, colour.withHue),
              ('saturation', colour.saturation, 1.0, colour.withSaturation),
              ('lightness', colour.lightness, 1.0, colour.withLightness),
            ]) ...[
              Row(children: [
                Expanded(child: AppText(label)),
                Text(max == 1
                    ? '${(value * 100).round()}%'
                    : '${value.round()}°')
              ]),
              Slider(
                  key: ValueKey('finance-category-$label'),
                  value: value,
                  max: max,
                  onChanged: (v) => setState(() => _chosen = change(v))),
            ],
          ])),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const AppText('cancel')),
        FilledButton(
          key: const ValueKey('finance-category-save'),
          onPressed: () {
            if (_form.currentState!.validate()) {
              Navigator.pop(context, (
                name: _fullName,
                colour: _chosen?.toColor().toARGB32() ?? widget.colour
              ));
            }
          },
          child: const AppText('save'),
        ),
      ],
    );
  }
}
