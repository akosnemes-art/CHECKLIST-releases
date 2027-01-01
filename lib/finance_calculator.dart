part of 'main.dart';

class _FinanceCalculator extends StatefulWidget {
  const _FinanceCalculator({required this.amount});
  final int? amount;

  @override
  State<_FinanceCalculator> createState() => _FinanceCalculatorState();
}

class _FinanceCalculatorState extends State<_FinanceCalculator> {
  static const _number = r'(?:[0-9]{1,9}(?:[.,][0-9]{0,2})?|[.,][0-9]{1,2})';
  static final _expressionPattern =
      RegExp('^−?(?:$_number(?:[+−×÷]$_number)*[+−×÷]?)?\$');
  static final _tokens = RegExp('$_number|[+−×÷]');
  static const _operatorLabels = {
    '+': 'add',
    '−': 'subtract',
    '×': 'multiply',
    '÷': 'divide',
  };
  late final _expression = TextEditingController(
    text: widget.amount == null ? '' : financeAmountInput(widget.amount!),
  );
  final _scroll = ScrollController();

  @override
  void dispose() {
    _expression.dispose();
    _scroll.dispose();
    super.dispose();
  }

  int? get _result {
    final expression = _expression.text;
    final tokens = _tokens.allMatches(expression).map((match) => match[0]!);
    if (expression.isEmpty ||
        _operatorLabels.containsKey(expression[expression.length - 1])) {
      return null;
    }

    // Keep fractions of a cent through the calculation and round once for Done.
    var subtotal = _FinanceFraction(BigInt.zero, BigInt.one);
    var term = subtotal;
    var operator = '+';
    final centsPerUnit = BigInt.from(100);
    for (final token in tokens) {
      if (_operatorLabels.containsKey(token)) {
        operator = token;
        continue;
      }
      final decimal = token.replaceAll(',', '.');
      final normalized = '${decimal.startsWith('.') ? '0' : ''}$decimal'
          '${decimal.endsWith('.') ? '0' : ''}';
      final operand = BigInt.from(parseFinanceAmount(normalized) ?? 0);
      switch (operator) {
        case '×':
          term = _FinanceFraction.reduced(
            term.numerator * operand,
            term.denominator * centsPerUnit,
          );
        case '÷':
          if (operand == BigInt.zero) return null;
          term = _FinanceFraction.reduced(
            term.numerator * centsPerUnit,
            term.denominator * operand,
          );
        default:
          subtotal = subtotal + term;
          term = _FinanceFraction(
              operator == '−' ? -operand : operand, BigInt.one);
      }
    }
    final total = subtotal + term;
    final result = (total.numerator + total.denominator ~/ BigInt.two) ~/
        total.denominator;
    return result > BigInt.zero && result <= BigInt.from(99999999999)
        ? result.toInt()
        : null;
  }

  void _key(String key) {
    final text = _expression.text;
    final selection = _expression.selection;
    var start = selection.isValid ? selection.start : text.length;
    final end = selection.isValid ? selection.end : text.length;
    var replacement = key;
    final followsOperator =
        start > 0 && _operatorLabels.containsKey(text[start - 1]);
    if (key == '⌫') {
      if (start == end) start = math.max(0, start - 1);
      replacement = '';
    } else if (key == '.' && (start == 0 || followsOperator)) {
      replacement = '0.';
    } else if (_operatorLabels.containsKey(key) &&
        start == end &&
        followsOperator) {
      start--;
    }
    final updated = text.replaceRange(start, end, replacement);
    if (!_expressionPattern.hasMatch(updated)) return;
    final caret = start + replacement.length;
    setState(() => _expression.value = TextEditingValue(
          text: updated,
          selection: TextSelection.collapsed(offset: caret),
        ));
    if (caret == updated.length) _showEnd();
  }

  void _showEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final end = _scroll.position.maxScrollExtent;
      if (end == _scroll.offset) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        _scroll.jumpTo(end);
      } else {
        unawaited(_scroll.animateTo(end,
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeOut));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final appearance = theme.appearance;
    final result = _result;
    final text = _expression.text;
    final last = text.isEmpty ? '' : text[text.length - 1];
    final selectedOperator = _operatorLabels.containsKey(last) ? last : null;
    final displayInk = switch (appearance) {
      AppTheme.cyberpunk => _cyberpunkCyan,
      AppTheme.pastel => _milkInk,
      AppTheme.sv => _svInk,
      AppTheme.pencil => scheme.onSurface,
      _ => scheme.primary,
    };
    final digits = theme.textTheme.titleLarge?.copyWith(
      color: displayInk,
      fontFeatures: const [ui.FontFeature.tabularFigures()],
      shadows: appearance == AppTheme.cyberpunk || appearance == AppTheme.pixel
          ? [Shadow(color: displayInk.withValues(alpha: .64), blurRadius: 7)]
          : null,
    );
    final display = Padding(
      padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _expressionField(digits),
          Divider(height: 1, color: displayInk.withValues(alpha: .35)),
          Row(children: [
            IconButton(
              key: const ValueKey('finance-calculator-clear'),
              tooltip: localizeText(context, 'clear calculator'),
              onPressed: () => setState(_expression.clear),
              style: IconButton.styleFrom(
                side: BorderSide.none,
                backgroundColor: Colors.transparent,
              ).copyWith(backgroundBuilder: _plainButtonFace),
              icon: const _AppIcon(Icons.restart_alt_rounded, size: 20),
            ),
            Expanded(
              child: Semantics(
                liveRegion: true,
                label: localizeText(context, 'calculator result'),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerEnd,
                  child: Text(
                    result == null ? '—' : '= ${financeAmountInput(result)}',
                    key: const ValueKey('finance-calculator-result'),
                    style: digits?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ),
          ]),
        ],
      ),
    );
    final displayFrame = _financeCalculatorFrame(theme,
        colour: appearance == AppTheme.cyberpunk ? displayInk : scheme.outline);
    final screen = appearance == AppTheme.pastel
        ? _pastelLift(theme, display, colour: _milkAqua, inset: true)
        : _cyberpunkOutline(
            theme,
            DecoratedBox(
              decoration: ShapeDecoration(
                color: theme.custom(_ThemeColour.background) ??
                    (appearance == AppTheme.sv
                        ? _svPaper
                        : theme.scaffoldBackgroundColor),
                shape: displayFrame,
              ),
              child: display,
            ),
            shape: displayFrame,
            colour: displayInk,
          );

    return _popupAlert(
      context,
      key: const ValueKey('finance-calculator'),
      title: Row(
        children: [
          const _AppIcon(Icons.calculate_outlined, size: 23),
          const SizedBox(width: 8),
          Expanded(
            child: theme.appearance == AppTheme.cyberpunk
                ? _cyberpunkHudTitle(context, 'calculator')
                : const AppText('calculator'),
          ),
        ],
      ),
      scrollable: true,
      content: SizedBox(
        width: 290,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            KeyedSubtree(
              key: const ValueKey('finance-calculator-display'),
              child: screen,
            ),
            const SizedBox(height: 12),
            for (final row in const ['789÷', '456×', '123−', '.0⌫+'])
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(children: [
                  for (final (index, key) in row.split('').indexed) ...[
                    if (index > 0) const SizedBox(width: 6),
                    Expanded(
                      child: _FinanceCalculatorKey(
                        glyph: key,
                        operator: _operatorLabels.containsKey(key),
                        selected: selectedOperator == key,
                        tooltip: _operatorLabels[key] ??
                            (key == '⌫' ? 'delete digit' : null),
                        onTap: () => _key(key),
                      ),
                    ),
                  ],
                ]),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const AppText('cancel'),
        ),
        FilledButton(
          key: const ValueKey('finance-calculator-done'),
          style: _cyberpunkCutAction(context),
          onPressed:
              result == null ? null : () => Navigator.pop(context, result),
          child: const AppText('done'),
        ),
      ],
    );
  }

  Widget _expressionField(TextStyle? style) => TextField(
        key: const ValueKey('finance-calculator-expression'),
        controller: _expression,
        scrollController: _scroll,
        scrollPhysics: const ClampingScrollPhysics(),
        dragStartBehavior: DragStartBehavior.down,
        keyboardType:
            const TextInputType.numberWithOptions(decimal: true, signed: true),
        textInputAction: TextInputAction.done,
        inputFormatters: [
          TextInputFormatter.withFunction((oldValue, newValue) {
            final text = newValue.text
                .replaceAll('-', '−')
                .replaceAll('*', '×')
                .replaceAll('/', '÷');
            return _expressionPattern.hasMatch(text)
                ? newValue.copyWith(text: text)
                : oldValue;
          }),
        ],
        onChanged: (_) => setState(() {}),
        textAlign: TextAlign.end,
        style: style,
        decoration: InputDecoration(
          labelText: localizeText(context, 'calculator expression'),
          labelStyle: Theme.of(context).textTheme.labelSmall,
          floatingLabelBehavior: FloatingLabelBehavior.always,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
          filled: false,
          enabledBorder: UnderlineInputBorder(
            borderSide:
                BorderSide(color: Theme.of(context).colorScheme.primary),
          ),
          focusedBorder: UnderlineInputBorder(
            borderSide:
                BorderSide(color: Theme.of(context).colorScheme.primary),
          ),
        ),
      );
}

class _FinanceFraction {
  const _FinanceFraction(this.numerator, this.denominator);

  factory _FinanceFraction.reduced(BigInt numerator, BigInt denominator) {
    final divisor = numerator.gcd(denominator);
    return _FinanceFraction(numerator ~/ divisor, denominator ~/ divisor);
  }

  final BigInt numerator;
  final BigInt denominator;

  _FinanceFraction operator +(_FinanceFraction other) =>
      _FinanceFraction.reduced(
        numerator * other.denominator + other.numerator * denominator,
        denominator * other.denominator,
      );
}

OutlinedBorder _financeCalculatorFrame(ThemeData theme,
    {required Color colour}) {
  final side =
      BorderSide(color: colour, width: theme.appearance == AppTheme.sv ? 2 : 1);
  return switch (theme.appearance) {
    AppTheme.pencil => _PencilFrame(side: side),
    AppTheme.cyberpunk => _cyberpunkBevel.copyWith(side: side),
    AppTheme.sv => _SvFrame(side: side),
    AppTheme.pastel =>
      RoundedRectangleBorder(borderRadius: _pastelRadius(theme, scale: .7)),
    _ => _copperFrame(theme, RoundedRectangleBorder(side: side)),
  };
}

class _FinanceCalculatorKey extends StatelessWidget {
  const _FinanceCalculatorKey({
    required this.glyph,
    required this.operator,
    required this.selected,
    required this.onTap,
    this.tooltip,
  });

  final String glyph;
  final bool operator;
  final bool selected;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final appearance = theme.appearance;
    final accent = appearance == AppTheme.cyberpunk && selected
        ? _brandYellow
        : scheme.primary;
    final surface = theme.custom(_ThemeColour.panel) ?? scheme.surface;
    final face = switch (appearance) {
      AppTheme.sv => _svControlFace(theme, selected: selected || operator),
      AppTheme.pastel => selected
          ? _pastelLavender
          : operator
              ? _milkAqua
              : _milkSurface,
      AppTheme.pixel => Color.alphaBlend(
          accent.withValues(alpha: selected ? .29 : .08), Colors.black),
      AppTheme.blackMetal => selected
          ? Color.lerp(
              _blackMetalPalette.checklistButton, scheme.onSurface, .24)!
          : _blackMetalPalette.checklistButton,
      _ => Color.alphaBlend(
          accent.withValues(alpha: selected ? .31 : (operator ? .18 : .07)),
          surface),
    };
    final ink = switch (appearance) {
      AppTheme.sv => _svControlInk(theme, selected: selected || operator),
      AppTheme.pastel => _milkInk,
      AppTheme.pixel ||
      AppTheme.cyberpunk =>
        operator ? accent : scheme.onSurface,
      _ => _contrastingInk(face),
    };
    final shape = _financeCalculatorFrame(theme,
        colour: selected || operator || appearance == AppTheme.pixel
            ? accent
            : scheme.outline);
    final label = theme.textTheme.titleMedium?.copyWith(
      fontFamily: appearance == AppTheme.sv ? _svButtonFont : null,
      fontSize: appearance == AppTheme.sv ? 13 : 20,
      fontWeight: FontWeight.w700,
      shadows: appearance == AppTheme.pixel || appearance == AppTheme.cyberpunk
          ? [Shadow(color: ink.withValues(alpha: .56), blurRadius: 4)]
          : null,
    );
    final style = FilledButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
      minimumSize: const Size(0, 44),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      backgroundColor:
          appearance == AppTheme.pastel ? Colors.transparent : face,
      foregroundColor: ink,
      shape: shape,
      side: shape.side,
      textStyle: label,
    );
    final button = FilledButton(
      key: ValueKey('finance-calculator-key-$glyph'),
      style: appearance == AppTheme.pastel
          ? style.copyWith(backgroundBuilder: _plainButtonFace)
          : _cyberpunkCutAction(context, style: style),
      onPressed: onTap,
      child: glyph == '⌫'
          ? _AppIcon(Icons.backspace_outlined, size: 17, color: ink)
          : Text(glyph),
    );
    return Semantics(
      selected: operator ? selected : null,
      child: _pastelPressable(
        theme,
        tooltip == null
            ? button
            : Tooltip(message: localizeText(context, tooltip!), child: button),
        colour: face,
        radius: _pastelRadius(theme, scale: .7),
      ),
    );
  }
}
