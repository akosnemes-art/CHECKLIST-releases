part of 'main.dart';

const _financeControlHeight = 40.0;
const _financeMenuHeight = 216.0;

InputDecoration _financeControlDecoration(
  String? label, {
  Widget? action,
  String? suffix,
}) =>
    InputDecoration(
      labelText: label,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      counterText: '',
      suffixText: suffix,
      // Reserve the same field height for a dropdown and an inline icon action.
      suffixIcon: action ?? const SizedBox.shrink(),
      suffixIconConstraints: BoxConstraints.tightFor(
        width: action == null ? 0 : _financeControlHeight,
        height: _financeControlHeight,
      ),
    );

const _financeUnframedMenuStyle = ButtonStyle(
  side: WidgetStatePropertyAll(BorderSide.none),
  backgroundColor: WidgetStatePropertyAll(Colors.transparent),
  backgroundBuilder: _plainButtonFace,
);

class _FinanceMenuItem<T extends Object> {
  const _FinanceMenuItem(this.value, this.label, {this.enabled = true});

  final T value;
  final Widget label;
  final bool enabled;
}

class _FinanceMenu<T extends Object> extends StatelessWidget {
  const _FinanceMenu({
    super.key,
    required this.items,
    required this.onSelected,
    required this.tooltip,
    this.initialValue,
    this.icon,
    this.child,
    this.enabled = true,
    this.style,
  });

  final List<_FinanceMenuItem<T>> items;
  final ValueChanged<T> onSelected;
  final String tooltip;
  final T? initialValue;
  final Widget? icon;
  final Widget? child;
  final bool enabled;
  final ButtonStyle? style;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _AppPopupMenuButton<T>(
      tooltip: tooltip,
      enabled: enabled && items.any((item) => item.enabled),
      initialValue: initialValue,
      padding: EdgeInsets.zero,
      position: PopupMenuPosition.under,
      constraints: const BoxConstraints(
        minWidth: 144,
        maxWidth: 280,
        maxHeight: _financeMenuHeight,
      ),
      menuPadding: theme.popupMenuTheme.menuPadding ??
          const EdgeInsets.symmetric(vertical: 4),
      popUpAnimationStyle: _cyberpunkMenuMotion(context),
      style: style,
      icon: icon,
      onSelected: onSelected,
      itemBuilder: _cyberpunkMenuBuilder((_) => [
            for (final item in items)
              PopupMenuItem<T>(
                value: item.value,
                enabled: item.enabled,
                height: _financeControlHeight,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: initialValue == null
                    ? item.label
                    : Semantics(
                        selected: item.value == initialValue,
                        child: Row(children: [
                          SizedBox(
                            width: 21,
                            child: item.value == initialValue
                                ? theme.isCopper
                                    ? _copperCheckmark(16)
                                    : const _AppIcon(Icons.done, size: 16)
                                : null,
                          ),
                          Expanded(child: item.label),
                        ]),
                      ),
              ),
          ]),
      child: child,
    );
  }
}

class _FinanceDropdown<T extends Object> extends FormField<T> {
  _FinanceDropdown({
    super.key,
    required String label,
    required List<_FinanceMenuItem<T>> items,
    required ValueChanged<T> onChanged,
    super.initialValue,
    super.validator,
  }) : super(builder: (field) {
          Widget? selected;
          for (final item in items) {
            if (item.value == field.value) {
              selected = item.label;
              break;
            }
          }
          return _FinanceMenu<T>(
            tooltip: label,
            items: items,
            initialValue: field.value,
            onSelected: (value) {
              field.didChange(value);
              onChanged(value);
            },
            child: InputDecorator(
              isEmpty: selected == null,
              decoration: _financeControlDecoration(
                label,
                action: const Center(
                    child: _AppIcon(Icons.arrow_drop_down, size: 19)),
              ).copyWith(errorText: field.errorText),
              child: selected == null
                  ? const SizedBox.shrink()
                  : DefaultTextStyle.merge(
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                      style: Theme.of(field.context).textTheme.titleMedium,
                      child: selected,
                    ),
            ),
          );
        });

  @override
  FormFieldState<T> createState() => _FinanceDropdownState<T>();
}

class _FinanceDropdownState<T extends Object> extends FormFieldState<T> {
  @override
  void didUpdateWidget(covariant _FinanceDropdown<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialValue != oldWidget.initialValue) {
      setValue(widget.initialValue);
    }
  }
}

class _FinanceSwitchTile extends StatelessWidget {
  const _FinanceSwitchTile({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final Widget title;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final appearance = theme.appearance;
    final enabled = onChanged != null;
    final pastel = appearance == AppTheme.pastel;
    final edge = BorderSide(color: value ? scheme.primary : scheme.outline);
    final shape = switch (appearance) {
      AppTheme.cyberpunk => _cyberpunkBevel.copyWith(side: edge),
      AppTheme.sv => _svControlFrame(theme),
      _ => _copperFrame(theme, RoundedRectangleBorder(side: edge)),
    };
    final thumbColor = switch (appearance) {
      AppTheme.pastel => value ? _pastelLavender : _milkSurface,
      AppTheme.sv => value ? scheme.primary : _svPaper,
      _ => value ? scheme.primary : scheme.outline,
    };
    final motion = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 150);
    final thumb = SizedBox.square(
      dimension: 18,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: thumbColor,
          shape: pastel
              ? const RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(9)))
              : appearance == AppTheme.cyberpunk
                  ? _cyberpunkBevel.copyWith(side: BorderSide.none)
                  : const RoundedRectangleBorder(),
          shadows: appearance == AppTheme.pixel && value
              ? [
                  BoxShadow(
                      color: thumbColor.withValues(alpha: .48), blurRadius: 5)
                ]
              : null,
        ),
      ),
    );
    final slider = SizedBox(
      width: 46,
      height: 26,
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: AnimatedAlign(
          duration: motion,
          alignment: value
              ? AlignmentDirectional.centerEnd
              : AlignmentDirectional.centerStart,
          child: thumb,
        ),
      ),
    );
    final track = pastel
        ? _pastelLift(theme, slider,
            colour: _milkAqua,
            inset: true,
            radius: const BorderRadius.all(Radius.circular(13)))
        : DecoratedBox(
            decoration: ShapeDecoration(
              color: appearance == AppTheme.sv
                  ? _svControlFace(theme, selected: value)
                  : Color.alphaBlend(
                      scheme.primary.withValues(alpha: value ? .18 : 0),
                      scheme.surface),
              shape: shape,
            ),
            child: slider,
          );
    void toggle() => onChanged?.call(!value);
    return Semantics(
      toggled: value,
      enabled: enabled,
      onTap: enabled ? toggle : null,
      child: InkWell(
        onTap: enabled ? toggle : null,
        excludeFromSemantics: true,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(children: [
            Expanded(child: title),
            const SizedBox(width: 8),
            Opacity(opacity: enabled ? 1 : .5, child: track),
          ]),
        ),
      ),
    );
  }
}

class _FinanceCategoryField extends StatelessWidget {
  const _FinanceCategoryField({
    required this.controller,
    required this.suggestions,
    this.onAdd,
  });

  final TextEditingController controller;
  final List<String> suggestions;
  final ValueChanged<String>? onAdd;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      key: const ValueKey('finance-category'),
      controller: controller,
      maxLength: 48,
      textCapitalization: TextCapitalization.none,
      textInputAction: TextInputAction.next,
      decoration: _financeControlDecoration(
        localizeText(context, 'category'),
        action: ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, entry, _) {
            final name = entry.text.trim();
            if (onAdd != null &&
                name.isNotEmpty &&
                !suggestions.any(
                    (s) => financeCategoryKey(s) == financeCategoryKey(name))) {
              return IconButton(
                  key: const ValueKey('finance-category-plus'),
                  tooltip: localizeText(context, 'add category'),
                  onPressed: () => onAdd!(name),
                  icon: const _AppIcon(Icons.add, size: 19));
            }
            return _FinanceMenu<String>(
              key: const ValueKey('finance-category-dropdown'),
              tooltip: localizeText(context, 'choose category'),
              style: _financeUnframedMenuStyle,
              initialValue:
                  suggestions.contains(entry.text) ? entry.text : null,
              onSelected: (name) => controller.text = name,
              icon: const _AppIcon(Icons.arrow_drop_down, size: 19),
              items: [
                for (final name in suggestions)
                  _FinanceMenuItem(name, Text(name)),
              ],
            );
          },
        ),
      ),
      validator: (value) => value == null || value.trim().isEmpty
          ? localizeText(context, 'Enter a category.')
          : null,
    );
  }
}

class _FinanceAmountField extends StatelessWidget {
  const _FinanceAmountField(
      {required this.controller, required this.currency, this.onCalculate});

  final TextEditingController controller;
  final String currency;
  final VoidCallback? onCalculate;

  @override
  Widget build(BuildContext context) => TextFormField(
        key: const ValueKey('finance-amount'),
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textInputAction: TextInputAction.next,
        maxLength: 12,
        decoration: _financeControlDecoration(
          localizeText(context, 'amount'),
          suffix: currency,
          action: onCalculate == null
              ? null
              : IconButton(
                  key: const ValueKey('finance-calculator-button'),
                  tooltip: localizeText(context, 'calculator'),
                  padding: EdgeInsets.zero,
                  onPressed: onCalculate,
                  icon: const _AppIcon(Icons.calculate_outlined, size: 19),
                ),
        ),
        validator: (value) => parseFinanceAmount(value ?? '') == null
            ? localizeText(
                context, 'Enter an amount with up to two decimal places.')
            : null,
      );
}

class _FinanceTransactionDialog extends StatefulWidget {
  const _FinanceTransactionDialog({
    required this.entry,
    required this.template,
    required this.onAdd,
    required this.ledger,
  });

  final FinanceTransaction? entry;
  final FinanceTransaction? template;
  final Future<bool> Function(FinanceCategory) onAdd;
  final FinanceLedger ledger;

  @override
  State<_FinanceTransactionDialog> createState() =>
      _FinanceTransactionDialogState();
}

class _FinanceTransactionDialogState extends State<_FinanceTransactionDialog> {
  final _form = GlobalKey<FormState>();
  FinanceTransaction? get _source => widget.entry ?? widget.template;
  FinanceTransaction? get _last => widget.ledger.transactions.lastOrNull;
  late FinanceKind _kind = _source?.kind ?? _last?.kind ?? FinanceKind.expense;
  late FinanceLedger _choices = widget.ledger;
  bool _adding = false;
  Future<void> _addCategory(String name) async {
    if (_adding) return;
    final category = FinanceCategory(_kind, name);
    setState(() => _adding = true);
    final saved = await widget.onAdd(category);
    if (!mounted) return;
    setState(() {
      _adding = false;
      if (saved) {
        _choices = _choices.copyWith(categories: [
          ..._choices.categories.where((c) => c.key != category.key),
          category
        ]);
      }
    });
  }

  late DateTime _date =
      widget.entry?.date ?? DateUtils.dateOnly(DateTime.now());
  late TimeOfDay _time = switch (widget.entry?.minute) {
    final minute? => TimeOfDay(hour: minute ~/ 60, minute: minute % 60),
    null => TimeOfDay.now(),
  };
  late String _account =
      _source?.account ?? _last?.account ?? widget.ledger.accounts.first.id;
  late String? _destination = _source?.destination ??
      (_kind == FinanceKind.transfer ? _last?.destination : null);
  late bool _favourite = widget.entry?.favourite ?? false;
  late String? _receipt = widget.entry?.receipt;
  late final _category = TextEditingController(
      text: _source?.category ?? widget.ledger.lastCategory(_kind));
  late final _note = TextEditingController(text: _source?.note);
  late final _tags = TextEditingController(text: _source?.tags.join(', '));
  late final _description = TextEditingController(text: _source?.description);
  late final _amount = TextEditingController(
    text: _source == null ? null : financeAmountInput(_source!.amount),
  );
  FinanceSchedule _schedule = FinanceSchedule.once;
  int _count = 2;
  bool _loadingPhoto = false;

  @override
  void dispose() {
    _category.dispose();
    _note.dispose();
    _tags.dispose();
    _description.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
        context: context,
        initialDate: _date,
        firstDate: DateTime(1),
        lastDate: DateTime(9999, 12, 31));
    if (date != null && mounted) setState(() => _date = date);
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(context: context, initialTime: _time);
    if (time != null && mounted) setState(() => _time = time);
  }

  Future<void> _pickReceipt(bool camera) async {
    if (_loadingPhoto) return;
    setState(() => _loadingPhoto = true);
    try {
      final bytes = camera
          ? await _capturePhoto(context, forCover: false)
          : await DocumentTransfer.pick(DocumentInput.receipt);
      if (bytes == null || !mounted) return;
      final receipt = await compute(_financeReceiptThumbnail, bytes);
      if (mounted) setState(() => _receipt = receipt);
    } catch (_) {
      if (mounted) {
        await showDialog<void>(
          context: context,
          builder: (context) => _popupAlert(
            context,
            content: const AppText('Could not open this receipt photo.'),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const AppText('close'))
            ],
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loadingPhoto = false);
    }
  }

  Future<void> _calculator() async {
    final result = await showDialog<int>(
        context: context,
        builder: (context) =>
            _FinanceCalculator(amount: parseFinanceAmount(_amount.text)));
    if (result != null && mounted) _amount.text = financeAmountInput(result);
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final entry = FinanceTransaction(
      id: widget.entry?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      kind: _kind,
      date: _date,
      amount: parseFinanceAmount(_amount.text)!,
      category: _kind == FinanceKind.transfer ? '' : _category.text.trim(),
      note: _note.text.trim(),
      account: _account,
      destination: _kind == FinanceKind.transfer ? _destination : null,
      minute: _time.hour * 60 + _time.minute,
      tags: _tags.text
          .split(',')
          .map((tag) => tag.trim())
          .where((tag) => tag.isNotEmpty)
          .toSet()
          .toList(),
      description: _description.text.trim(),
      favourite: _favourite,
      receipt: _receipt,
    );
    final latest = DateTime(_date.year,
        _date.month + (_schedule == FinanceSchedule.once ? 0 : _count - 1));
    if (latest.year > 9999 ||
        (_schedule == FinanceSchedule.instalments && entry.amount < _count)) {
      showDialog<void>(
        context: context,
        builder: (context) => _popupAlert(
          context,
          content: const AppText(
              'The schedule needs a valid date and a positive amount for each payment.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const AppText('close'))
          ],
        ),
      );
      return;
    }
    Navigator.pop(context, financeSchedule(entry, _schedule, _count));
  }

  @override
  Widget build(BuildContext context) {
    final transfer = _kind == FinanceKind.transfer;
    final labels = MaterialLocalizations.of(context);
    return _popupAlert(
      context,
      key: const ValueKey('finance-transaction-editor'),
      title: Row(children: [
        Expanded(
            child: AppText(
                widget.entry == null ? 'add transaction' : 'edit transaction')),
        IconButton(
          tooltip: localizeText(context, 'save as favourite'),
          isSelected: _favourite,
          onPressed: () => setState(() => _favourite = !_favourite),
          icon: _AppIcon(
              _favourite
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_border_rounded,
              active: _favourite),
        ),
      ]),
      scrollable: true,
      content: SizedBox(
        width: 360,
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(spacing: 4, children: [
                for (final (kind, label) in [
                  (FinanceKind.expense, 'expense'),
                  (FinanceKind.income, 'income'),
                  (FinanceKind.transfer, 'transfer'),
                ])
                  Expanded(
                      child: ChoiceChip(
                    showCheckmark: false,
                    labelPadding: EdgeInsets.zero,
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    key: ValueKey('finance-kind-${kind.name}'),
                    label:
                        FittedBox(fit: BoxFit.scaleDown, child: AppText(label)),
                    selected: kind == _kind,
                    onSelected: kind == FinanceKind.transfer &&
                            widget.ledger.accounts.length < 2
                        ? null
                        : (_) => setState(() {
                              if (_kind != kind) {
                                _category.text =
                                    _choices.lastCategory(kind) ?? "";
                              }
                              _kind = kind;
                              if (kind == FinanceKind.transfer &&
                                  (_destination == null ||
                                      _destination == _account)) {
                                _destination = widget.ledger.accounts
                                    .firstWhere((item) => item.id != _account)
                                    .id;
                              }
                            }),
                  )),
              ]),
              Wrap(spacing: 6, children: [
                OutlinedButton.icon(
                  key: const ValueKey('finance-date'),
                  onPressed: _pickDate,
                  icon: const _AppIcon(Icons.calendar_month_outlined),
                  label: Text(labels.formatMediumDate(_date)),
                ),
                OutlinedButton.icon(
                  key: const ValueKey('finance-time'),
                  onPressed: _pickTime,
                  icon: const _AppIcon(Icons.schedule),
                  label: Text(labels.formatTimeOfDay(_time)),
                ),
              ]),
              const SizedBox(height: 8),
              _FinanceAmountField(
                  controller: _amount,
                  currency: widget.ledger.currency,
                  onCalculate: _calculator),
              if (!transfer) ...[
                const SizedBox(height: 8),
                _FinanceCategoryField(
                    controller: _category,
                    onAdd: _addCategory,
                    suggestions:
                        _financeCategoryNames(context, _choices, _kind)),
              ],
              const SizedBox(height: 8),
              _accountField(destination: false),
              if (transfer) ...[
                const SizedBox(height: 8),
                _accountField(destination: true),
              ],
              const SizedBox(height: 8),
              _textField('note', _note, limit: 240),
              const SizedBox(height: 8),
              _textField('tags', _tags,
                  limit: 120, hint: 'separate tags with commas'),
              const SizedBox(height: 8),
              _textField('description', _description, limit: 480),
              const SizedBox(height: 8),
              Wrap(spacing: 5, children: [
                OutlinedButton.icon(
                  onPressed: _loadingPhoto ? null : () => _pickReceipt(false),
                  icon: const _AppIcon(Icons.image_outlined),
                  label: const AppText('attach receipt'),
                ),
                if (defaultTargetPlatform == TargetPlatform.android ||
                    defaultTargetPlatform == TargetPlatform.iOS)
                  IconButton(
                    tooltip: localizeText(context, 'take a photo'),
                    onPressed: _loadingPhoto ? null : () => _pickReceipt(true),
                    icon: const _AppIcon(Icons.photo_camera_outlined),
                  ),
                if (_receipt != null)
                  IconButton(
                      tooltip: localizeText(context, 'remove receipt'),
                      onPressed: () => setState(() => _receipt = null),
                      icon: const _AppIcon(Icons.close)),
              ]),
              if (_receipt case final receipt?)
                Image.memory(base64Decode(receipt),
                    height: 110,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stack) =>
                        const AppText('Could not open this receipt photo.')),
              if (widget.entry == null) ...[
                const SizedBox(height: 8),
                _FinanceDropdown<FinanceSchedule>(
                  key: const ValueKey('finance-schedule'),
                  label: localizeText(context, 'schedule'),
                  initialValue: _schedule,
                  items: const [
                    _FinanceMenuItem(FinanceSchedule.once, AppText('once')),
                    _FinanceMenuItem(
                        FinanceSchedule.monthly, AppText('repeat monthly')),
                    _FinanceMenuItem(FinanceSchedule.instalments,
                        AppText('monthly instalments')),
                  ],
                  onChanged: (value) => setState(() => _schedule = value),
                ),
                if (_schedule != FinanceSchedule.once)
                  _FinanceDropdown<int>(
                    initialValue: _count,
                    label: localizeText(context, 'number of payments'),
                    items: [
                      for (var index = 2; index <= 36; index++)
                        _FinanceMenuItem(
                            index, Text(labels.formatDecimal(index))),
                    ],
                    onChanged: (value) => setState(() => _count = value),
                  ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const AppText('cancel')),
        FilledButton(
            key: const ValueKey('finance-save'),
            onPressed: _loadingPhoto || _adding ? null : _save,
            child: const AppText('save')),
      ],
    );
  }

  Widget _accountField({required bool destination}) => _FinanceDropdown<String>(
        key: ValueKey(
            destination ? 'finance-destination' : 'finance-account-input'),
        initialValue: destination ? _destination : _account,
        label: localizeText(
            context,
            destination
                ? 'to account'
                : _kind == FinanceKind.transfer
                    ? 'from account'
                    : 'account'),
        items: [
          for (final account in widget.ledger.accounts)
            _FinanceMenuItem(
              account.id,
              Text(_accountName(context, account)),
              enabled: destination
                  ? account.id != _account
                  : _kind != FinanceKind.transfer || account.id != _destination,
            ),
        ],
        onChanged: (value) => setState(() {
          if (destination) {
            _destination = value;
          } else {
            _account = value;
          }
        }),
        validator: (value) =>
            value == null || (destination && value == _account)
                ? localizeText(context, 'Choose an account.')
                : null,
      );

  Widget _textField(String label, TextEditingController controller,
          {required int limit, String? hint}) =>
      TextFormField(
        key: ValueKey('finance-$label'),
        controller: controller,
        maxLength: limit,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
            labelText: localizeText(context, label),
            hintText: hint == null ? null : localizeText(context, hint),
            counterText: ''),
      );
}

String _financeReceiptThumbnail(Uint8List bytes) {
  final decoder = image_library.findDecoderForData(bytes);
  final info = decoder?.startDecode(bytes);
  if (info == null || info.width * info.height > 16000000) {
    throw const FormatException('Invalid receipt image.');
  }
  final decoded = decoder!.decodeFrame(0);
  if (decoded == null) throw const FormatException('Invalid receipt image.');
  final image = image_library.bakeOrientation(decoded);
  final longest = math.max(image.width, image.height);
  final bounded = longest <= 640
      ? image
      : image_library.copyResize(
          image,
          width: (image.width * 640 / longest).round().clamp(1, 640),
        );
  final result = base64Encode(image_library.encodeJpg(bounded, quality: 62));
  if (result.length > 200000) {
    throw const FormatException('Receipt thumbnail too large.');
  }
  return result;
}

class _FinanceBudgetDialog extends StatefulWidget {
  const _FinanceBudgetDialog({
    required this.ledger,
    required this.month,
    required this.budget,
  });

  final FinanceLedger ledger;
  final DateTime month;
  final FinanceBudget? budget;

  @override
  State<_FinanceBudgetDialog> createState() => _FinanceBudgetDialogState();
}

class _FinanceBudgetDialogState extends State<_FinanceBudgetDialog> {
  final _form = GlobalKey<FormState>();
  late bool _overall = widget.budget?.category == null;
  late final _category = TextEditingController(text: widget.budget?.category);
  late final _amount = TextEditingController(
    text:
        widget.budget == null ? null : financeAmountInput(widget.budget!.limit),
  );

  @override
  void dispose() {
    _category.dispose();
    _amount.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(context, (
      budget: FinanceBudget(
        month: widget.month,
        limit: parseFinanceAmount(_amount.text)!,
        category: _overall ? null : _category.text.trim(),
      ),
      remove: false,
    ));
  }

  @override
  Widget build(BuildContext context) => _popupAlert(
        context,
        key: const ValueKey('finance-budget-editor'),
        title: AppText(widget.budget == null ? 'set budget' : 'edit budget'),
        scrollable: true,
        content: SizedBox(
          width: 360,
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(MaterialLocalizations.of(context)
                    .formatMonthYear(widget.month)),
                if (widget.budget == null)
                  _FinanceSwitchTile(
                    key: const ValueKey('finance-budget-overall'),
                    title: const AppText('overall budget'),
                    value: _overall,
                    onChanged: (value) => setState(() => _overall = value),
                  ),
                if (!_overall) ...[
                  _FinanceCategoryField(
                    controller: _category,
                    suggestions: _financeCategoryNames(
                        context, widget.ledger, FinanceKind.expense),
                  ),
                  const SizedBox(height: 8),
                ],
                _FinanceAmountField(
                    controller: _amount, currency: widget.ledger.currency),
              ],
            ),
          ),
        ),
        actions: [
          if (widget.budget != null)
            TextButton(
              onPressed: () =>
                  Navigator.pop(context, (budget: null, remove: true)),
              child: const AppText('remove'),
            ),
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const AppText('cancel')),
          FilledButton(
            key: const ValueKey('finance-save'),
            onPressed: _save,
            child: const AppText('save'),
          ),
        ],
      );
}
