part of 'main.dart';

class _FinancePie extends StatefulWidget {
  const _FinancePie({
    required this.summary,
    required this.categories,
    required this.income,
    required this.money,
    required this.onIncomeChanged,
  });

  final List<FinanceCategory> categories;
  final FinanceMonthSummary summary;
  final bool income;
  final _FinanceMoney money;
  final ValueChanged<bool> onIncomeChanged;

  @override
  State<_FinancePie> createState() => _FinancePieState();
}

class _FinancePieState extends State<_FinancePie> {
  String? _selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final data =
        widget.income ? widget.summary.earnings : widget.summary.spending;
    final total =
        widget.income ? widget.summary.income : widget.summary.expenses;
    final order = data.keys.toList()..sort();
    final ranked = data.entries.toList()
      ..sort((a, b) {
        final amount = b.value.amount.compareTo(a.value.amount);
        return amount == 0 ? a.key.compareTo(b.key) : amount;
      });
    final kind = widget.income ? FinanceKind.income : FinanceKind.expense;
    final colours = {
      for (final c in widget.categories)
        if (c.kind == kind && c.colour != null)
          financeCategoryKey(c.name): Color(c.colour!)
    };
    final slices = [
      for (final item in ranked)
        (
          key: item.key,
          name: item.value.name,
          amount: item.value.amount,
          colour: colours[item.key] ??
              _financeSliceColour(theme, order.indexOf(item.key)),
        ),
    ];
    final selected = slices.indexWhere((item) => item.key == _selected);
    final format = NumberFormat.decimalPercentPattern(
      locale: Localizations.localeOf(context).toString(),
      decimalDigits: 1,
    );
    final incomeTitle = localizeText(context, 'income by category');
    final expenseTitle = localizeText(context, 'spending by category');
    final incomeTotal = widget.money(widget.summary.income);
    final expenseTotal = widget.money(widget.summary.expenses);
    final titleStyle = theme.textTheme.titleMedium;
    final chart = LayoutBuilder(
      builder: (context, constraints) {
        if (total == 0) {
          return Center(
            child: AppText(widget.income
                ? 'No income this month.'
                : 'No expenses this month.'),
          );
        }
        final extent = math.max(
          0.0,
          math.min(
              180.0,
              math.min(
                constraints.maxWidth - 16,
                constraints.maxHeight * .62 - 16,
              )),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(
                  vertical: math.min(8.0, constraints.maxHeight / 2)),
              child: Center(
                child: GestureDetector(
                  onTapUp: (details) {
                    final point =
                        details.localPosition - Offset(extent / 2, extent / 2);
                    if (point.distance > extent / 2 - 6) return;
                    var angle = (math.atan2(point.dy, point.dx) + math.pi / 2) %
                        (2 * math.pi);
                    for (final slice in slices) {
                      angle -= slice.amount / total * 2 * math.pi;
                      if (angle < 0) {
                        setState(() => _selected =
                            _selected == slice.key ? null : slice.key);
                        break;
                      }
                    }
                  },
                  child: CustomPaint(
                    key: const ValueKey('finance-pie-chart'),
                    size: Size.square(extent),
                    painter: _FinancePiePainter(
                      [for (final item in slices) item.amount / total],
                      [for (final item in slices) item.colour],
                      selected,
                      theme.colorScheme.surface,
                      theme.appearance ?? AppTheme.boi,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                key: const ValueKey('finance-pie-legend'),
                padding: EdgeInsets.zero,
                primary: false,
                itemCount: slices.length,
                itemBuilder: (context, index) {
                  final item = slices[index];
                  return ListTile(
                    key: ValueKey('finance-pie-category-${item.key}'),
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    selected: item.key == _selected,
                    onTap: () => setState(() =>
                        _selected = _selected == item.key ? null : item.key),
                    leading: DecoratedBox(
                      decoration: BoxDecoration(
                        color: item.colour,
                        borderRadius: _pastelRadius(theme, scale: .35),
                      ),
                      child: const SizedBox.square(dimension: 14),
                    ),
                    title: Text(item.name),
                    subtitle: Text(format.format(item.amount / total)),
                    trailing: Text(widget.money(item.amount)),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
    final scheme = theme.colorScheme;
    return _financeStatsPanel(
      context,
      Column(
        key: const ValueKey('finance-pie-panel'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            key: const ValueKey('finance-pie-selector'),
            children: [
              for (final (income, label) in [
                (true, 'income'),
                (false, 'expenses')
              ])
                Expanded(
                  child: Semantics(
                    selected: income == widget.income,
                    child: TextButton(
                      key: ValueKey('finance-pie-$label'),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 8),
                        foregroundColor: income == widget.income
                            ? scheme.primary
                            : scheme.onSurface,
                        backgroundColor: income == widget.income
                            ? scheme.primary.withValues(alpha: .13)
                            : null,
                        side: BorderSide.none,
                        shape: RoundedRectangleBorder(
                            borderRadius: _pastelRadius(theme, scale: .5)),
                      ),
                      onPressed: () {
                        if (widget.income == income) return;
                        setState(() => _selected = null);
                        widget.onIncomeChanged(income);
                      },
                      child: AppText(label, textAlign: TextAlign.center),
                    ),
                  ),
                ),
            ],
          ),
          Divider(height: 1, color: scheme.outline.withValues(alpha: .45)),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Both modes reserve the taller header, even when only one wraps.
                final measure = TextPainter(
                  textDirection: Directionality.of(context),
                  textScaler: MediaQuery.textScalerOf(context),
                );
                var height = 0.0;
                for (final text in [
                  incomeTitle,
                  expenseTitle,
                  incomeTotal,
                  expenseTotal
                ]) {
                  measure.text = TextSpan(text: text, style: titleStyle);
                  measure.layout(maxWidth: constraints.maxWidth / 2);
                  height = math.max(height, measure.height);
                }
                measure.dispose();
                return ConstrainedBox(
                  constraints: BoxConstraints(minHeight: height),
                  child: Row(children: [
                    Expanded(
                      child: Text(widget.income ? incomeTitle : expenseTitle,
                          style: titleStyle),
                    ),
                    Flexible(
                      child: Text(widget.income ? incomeTotal : expenseTotal,
                          textAlign: TextAlign.end, style: titleStyle),
                    ),
                  ]),
                );
              },
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: chart,
            ),
          ),
        ],
      ),
      padding: EdgeInsets.zero,
    );
  }
}

class _FinancePiePainter extends CustomPainter {
  const _FinancePiePainter(
      this.values, this.colours, this.selected, this.edge, this.appearance);

  final List<double> values;
  final List<Color> colours;
  final int selected;
  final Color edge;
  final AppTheme appearance;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.shortestSide <= 17) return;
    final bounds = (Offset.zero & size).deflate(6);
    final scribble = appearance == AppTheme.sv;
    final holographic = appearance == AppTheme.cyberpunk;
    if (scribble) {
      final disc = _scribbleDisc(bounds);
      canvas.drawPath(
          disc,
          Paint()
            ..color = _svWood
            ..isAntiAlias = false);
      canvas.save();
      canvas.clipPath(_scribbleDisc(bounds.deflate(2.5)), doAntiAlias: false);
    }
    var angle = -math.pi / 2;
    for (var index = 0; index < values.length; index++) {
      final sweep = values[index] * 2 * math.pi;
      final colour = colours[index];
      final intensity = selected < 0 || selected == index ? 1.0 : .45;
      final slice = Path();
      if (values.length == 1) {
        slice.addOval(bounds);
      } else {
        slice
          ..moveTo(bounds.center.dx, bounds.center.dy)
          ..arcTo(bounds, angle, sweep, false)
          ..close();
      }
      final paint = Paint()
        ..color = scribble && intensity < 1
            ? Color.lerp(colour, _svPaper, .53)!
            : colour.withValues(alpha: intensity);
      if (holographic ||
          appearance == AppTheme.copper ||
          appearance == AppTheme.pastel) {
        paint.shader = RadialGradient(
          center: const Alignment(-.35, -.55),
          radius: 1.2,
          colors: holographic
              ? [
                  colour.withValues(alpha: .36 * intensity),
                  colour.withValues(alpha: .10 * intensity),
                  colour.withValues(alpha: .47 * intensity),
                ]
              : [
                  Color.lerp(colour, Colors.white, .34)!
                      .withValues(alpha: intensity),
                  colour.withValues(alpha: intensity),
                  Color.lerp(colour, edge, .40)!.withValues(alpha: intensity),
                ],
          stops: const [0, .64, 1],
        ).createShader(bounds);
      }
      canvas.drawPath(slice, paint);
      if (holographic ||
          appearance == AppTheme.pencil ||
          appearance == AppTheme.pixel) {
        canvas.save();
        canvas.clipPath(slice);
        final hatch = Paint()
          ..color =
              (holographic ? colour : edge).withValues(alpha: .22 * intensity)
          ..strokeWidth = .75;
        for (var y = bounds.top; y < bounds.bottom + bounds.width; y += 5) {
          canvas.drawLine(
              Offset(bounds.left, y),
              Offset(bounds.right,
                  appearance == AppTheme.pencil ? y - bounds.width : y),
              hatch);
          if (appearance != AppTheme.pencil && y >= bounds.bottom) break;
        }
        canvas.restore();
      }
      if (holographic) {
        canvas.drawPath(
            slice,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3.2
              ..color = colour.withValues(alpha: .75 * intensity)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
      }
      if (!scribble || values.length > 1) {
        canvas.drawPath(
            slice,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = scribble ? 1.2 : 1.4
              ..color = holographic
                  ? Color.lerp(colour, Colors.white, .30)!
                      .withValues(alpha: intensity)
                  : scribble
                      ? _svWood
                      : edge);
      }
      angle += sweep;
    }
    if (scribble) canvas.restore();
  }

  Path _scribbleDisc(Rect bounds) {
    final path = Path();
    const rows = 40;
    final pixel = bounds.height / rows;
    final radius = rows / 2;
    for (var row = 0; row < rows; row++) {
      final dy = row + .5 - radius;
      final span = math.sqrt(radius * radius - dy * dy).round() * pixel;
      path.addRect(Rect.fromLTWH(
          bounds.center.dx - span, bounds.top + row * pixel, span * 2, pixel));
    }
    return path;
  }

  @override
  bool shouldRepaint(_FinancePiePainter oldDelegate) =>
      !listEquals(values, oldDelegate.values) ||
      !listEquals(colours, oldDelegate.colours) ||
      selected != oldDelegate.selected ||
      edge != oldDelegate.edge ||
      appearance != oldDelegate.appearance;
}

class _FinanceYearStats extends StatelessWidget {
  const _FinanceYearStats(
      {required this.ledger,
      required this.year,
      required this.money,
      required this.onMonth});

  final FinanceLedger ledger;
  final int year;
  final _FinanceMoney money;
  final ValueChanged<int> onMonth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final names = DateFormat.MMMM(locale);
    final shortNames = DateFormat.MMM(locale);
    final months = [
      for (var month = 1; month <= 12; month++)
        FinanceMonthSummary(ledger, DateTime(year, month)),
    ];
    final peak = months.fold(0, (max, month) => math.max(max, month.expenses));
    final largest = months.fold(1,
        (max, month) => math.max(max, math.max(month.income, month.expenses)));
    final balance = [
      for (var index = 1; index <= 12; index++)
        ledger.netBefore(ledger.periodStart(DateTime(year, index + 1)))
    ];
    final wholeYear = FinanceMonthSummary.fromEntries(ledger.transactions
        .where((entry) => ledger.periodMonth(entry.date).year == year));
    final endBalance = balance.last;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _financeStatsPanel(
          context,
          _financeTotals(context, wholeYear, money, compact: true),
        ),
        const SizedBox(height: 8),
        _financeStatsPanel(
            context,
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppText('yearly spending', style: theme.textTheme.titleMedium),
                if (peak > 0) ...[
                  const AppText('highest spending'),
                  for (var index = 0; index < months.length; index++)
                    if (months[index].expenses == peak)
                      AppText('{month} · {amount}',
                          key: ValueKey('finance-peak-${index + 1}'),
                          arguments: {
                            'month': names.format(DateTime(year, index + 1)),
                            'amount': money(peak)
                          },
                          style: theme.textTheme.bodyLarge
                              ?.copyWith(color: theme.colorScheme.primary)),
                ] else
                  const AppText('No expenses this year.'),
                const SizedBox(height: 8),
                SizedBox(
                  height: 128,
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (var index = 0; index < months.length; index++)
                          Expanded(
                              child: InkWell(
                            onTap: () => onMonth(index + 1),
                            child: Column(
                              children: [
                                Expanded(
                                    child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    for (final (amount, colour) in [
                                      (
                                        months[index].income,
                                        theme.colorScheme.primary
                                      ),
                                      (
                                        months[index].expenses,
                                        theme.colorScheme.error
                                      ),
                                    ])
                                      Expanded(
                                          child: FractionallySizedBox(
                                        heightFactor: amount / largest,
                                        child: ColoredBox(color: colour),
                                      )),
                                    const SizedBox(width: 3),
                                  ],
                                )),
                                const SizedBox(height: 4),
                                FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                        shortNames
                                            .format(DateTime(year, index + 1)),
                                        style: theme.textTheme.labelSmall)),
                              ],
                            ),
                          )),
                      ]),
                ),
                const SizedBox(height: 8),
                Wrap(spacing: 14, children: [
                  AppText('income',
                      style: TextStyle(color: theme.colorScheme.primary)),
                  AppText('expenses',
                      style: TextStyle(color: theme.colorScheme.error)),
                ]),
              ],
            )),
        const SizedBox(height: 8),
        _financeStatsPanel(
            context,
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppText('balance trend', style: theme.textTheme.titleMedium),
                Text(money(endBalance)),
                const SizedBox(height: 10),
                SizedBox(
                    height: 98,
                    child: CustomPaint(
                      painter: _FinanceTrendPainter(balance,
                          theme.colorScheme.primary, theme.dividerColor),
                    )),
              ],
            )),
        for (var index = 0; index < months.length; index++)
          ListTile(
            key: ValueKey('finance-year-month-${index + 1}'),
            contentPadding: EdgeInsets.zero,
            title: Text(names.format(DateTime(year, index + 1))),
            subtitle: Text(money(months[index].expenses)),
            selected: peak > 0 && months[index].expenses == peak,
            trailing: const _AppIcon(Icons.chevron_right_rounded),
            onTap: () => onMonth(index + 1),
          ),
      ],
    );
  }
}

class _FinanceTrendPainter extends CustomPainter {
  const _FinanceTrendPainter(this.balance, this.ink, this.grid);

  final List<int> balance;
  final Color ink;
  final Color grid;

  @override
  void paint(Canvas canvas, Size size) {
    final max = balance.reduce(math.max);
    final min = balance.reduce(math.min);
    final span = math.max(1, max - min);
    final paint = Paint()
      ..color = grid.withValues(alpha: .4)
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = size.height * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
    final points = [
      for (var i = 0; i < balance.length; i++)
        Offset(size.width * i / (balance.length - 1),
            size.height * (1 - (balance[i] - min) / span)),
    ];
    canvas.drawPoints(
        ui.PointMode.polygon,
        points,
        paint
          ..color = ink
          ..strokeWidth = 2);
    for (final point in points) {
      canvas.drawCircle(point, 2.5, paint);
    }
  }

  @override
  bool shouldRepaint(_FinanceTrendPainter oldDelegate) => true;
}

Color _financeSliceColour(ThemeData theme, int index) {
  final scheme = theme.colorScheme;
  final palette = switch (theme.appearance) {
    AppTheme.pencil => const [
        Color(0xFF3B3B3B),
        Color(0xFF777777),
        Color(0xFFAAAAAA),
        Color(0xFF545454),
        Color(0xFF929292),
        Color(0xFFC5C5C5),
      ],
    AppTheme.pastel => [
        _milkAccent,
        _pastelPriorityMedium,
        _pastelPriorityLow,
        const Color(0xFF5A9BFF),
        _pastelPriorityHigh
      ],
    AppTheme.copper => [
        scheme.outline,
        scheme.primary,
        const Color(0xFFCD8A72),
        const Color(0xFF946486),
        const Color(0xFFDAAE81)
      ],
    AppTheme.blackMetal => [
        scheme.primary,
        const Color(0xFF8A848B),
        _blackMetalMedium,
        const Color(0xFFB05A56),
        const Color(0xFF626A77)
      ],
    AppTheme.pixel => [
        scheme.primary,
        const Color(0xFF58DDAA),
        _defaultNoteBlue,
        _brandYellow,
        const Color(0xFFEF76F7)
      ],
    AppTheme.cyberpunk => [
        _cyberpunkCyan,
        _cyberpunkRed,
        _brandYellow,
        _cyberpunkProgressBlue,
        const Color(0xFFF184C5)
      ],
    AppTheme.sv => [
        _svInk,
        const Color(0xFF568552),
        const Color(0xFF397E9D),
        const Color(0xFFB66745),
        const Color(0xFF956DA2)
      ],
    AppTheme.boi || null => null,
  };
  if (palette != null) {
    final colour = palette[index % palette.length];
    return Color.lerp(
        colour, scheme.onSurface, (index ~/ palette.length % 3) * .17)!;
  }
  final primary = HSLColor.fromColor(scheme.primary);
  return primary
      .withHue((primary.hue + index * 137.5) % 360)
      .withSaturation(primary.saturation.clamp(.50, .86))
      .withLightness(.60)
      .toColor();
}

Widget _financeStatsPanel(BuildContext context, Widget child,
    {EdgeInsets padding = const EdgeInsets.all(12)}) {
  final theme = Theme.of(context);
  if (theme.appearance == AppTheme.cyberpunk) {
    final edge = theme.colorScheme.outline;
    final shape =
        _cyberpunkBevel.copyWith(side: BorderSide(color: edge, width: 1.6));
    return _cyberpunkOutline(
      theme,
      Material(
        key: const ValueKey('finance-holographic-frame'),
        color: theme.colorScheme.surface,
        shape: shape,
        borderOnForeground: true,
        clipBehavior: Clip.antiAlias,
        child: _cyberpunkPanelGrain(
            context, Padding(padding: padding, child: child)),
      ),
      shape: shape,
    );
  }
  final panel = _financePanel(theme, child, padding: padding);
  return switch (theme.appearance) {
    AppTheme.blackMetal => _BlackMetalPanel(
        enabled: true,
        initialDelay: const Duration(milliseconds: 320),
        child: panel),
    AppTheme.pixel =>
      CustomPaint(foregroundPainter: const _PixelScanlines(), child: panel),
    _ => panel,
  };
}

List<Widget> _expenseGraphs(BuildContext context, FinanceLedger ledger,
    DateTime month, List<FinanceTransaction> entries, _FinanceMoney money) {
  final theme = Theme.of(context);
  final weeks = ledger.expenseWeeks(month, entries);
  final peak = weeks.expand((w) => w).fold(1, (m, d) => math.max(m, d.amount));
  final labels = MaterialLocalizations.of(context);
  final ink = theme.appearance == AppTheme.sv
      ? const Color(0xff226d89)
      : theme.colorScheme.primary;
  final format = DateFormat.MMMd(Localizations.localeOf(context).toString());
  return [
    for (final (i, week) in weeks.indexed)
      Padding(
        key: ValueKey('finance-graph-$i'),
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(children: [
          Row(children: [
            Expanded(
                child: Text(
                    '${format.format(week.first.date)} – ${format.format(week.last.date)}',
                    style: theme.textTheme.titleSmall)),
            Text(money(week.fold<int>(0, (sum, d) => sum + d.amount)),
                style: theme.textTheme.titleSmall),
          ]),
          const SizedBox(height: 8),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            for (final d in week)
              Expanded(
                  child: Tooltip(
                message:
                    '${labels.formatFullDate(d.date)} · ${money(d.amount)}',
                child: Column(children: [
                  SizedBox(
                      height: 18,
                      child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(d.amount == 0 ? '–' : money(d.amount),
                              style: theme.textTheme.labelSmall))),
                  const SizedBox(height: 3),
                  FractionallySizedBox(
                      widthFactor: .55,
                      child: Container(
                          height: d.amount == 0
                              ? 0
                              : math.max(2.0, 76 * d.amount / peak),
                          color: ink)),
                  Divider(height: 1, color: theme.colorScheme.outline),
                  Text(labels.formatDecimal(d.date.day),
                      style: theme.textTheme.labelSmall)
                ]),
              )),
          ]),
        ]),
      ),
  ];
}
