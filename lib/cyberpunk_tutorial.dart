part of 'main.dart';

enum _TutorialTarget {
  checklistMode,
  notesMode,
  newChecklist,
  taskComposer,
  reminder,
  newNote,
  noteCategory,
  noteFormatting,
  calendar,
  finance,
  settings,
}

class _TutorialStep {
  const _TutorialStep(this.title, this.message, this.targets,
      {this.sidebar = true, this.notes});

  final String title;
  final String message;
  final List<_TutorialTarget> targets;
  final bool sidebar;
  final bool? notes;
}

class _CyberpunkTutorial extends StatefulWidget {
  const _CyberpunkTutorial({
    required this.steps,
    required this.anchors,
    required this.showStep,
  });

  final List<_TutorialStep> steps;
  final Map<_TutorialTarget, GlobalKey> anchors;
  final ValueChanged<_TutorialStep> showStep;

  @override
  State<_CyberpunkTutorial> createState() => _CyberpunkTutorialState();
}

class _CyberpunkTutorialState extends State<_CyberpunkTutorial>
    with SingleTickerProviderStateMixin {
  late final _tracking = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  )..addListener(_measureTargets);
  int _index = 0;
  List<Rect> _targets = const [];

  _TutorialStep get _step => widget.steps[_index];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureTargets());
    _tracking.forward(from: 0);
  }

  void _measureTargets() {
    if (!mounted) return;
    final overlay = context.findRenderObject();
    if (overlay is! RenderBox || !overlay.hasSize) return;
    final screen = Offset.zero & overlay.size;
    final targets = <Rect>[];
    for (final target in _step.targets) {
      final anchor = widget.anchors[target]?.currentContext?.findRenderObject();
      if (anchor is! RenderBox || !anchor.attached || !anchor.hasSize) continue;
      final global = MatrixUtils.transformRect(
          anchor.getTransformTo(null), Offset.zero & anchor.size);
      final rect = Rect.fromPoints(
        overlay.globalToLocal(global.topLeft),
        overlay.globalToLocal(global.bottomRight),
      ).intersect(screen);
      if (!rect.isEmpty) targets.add(rect.inflate(3).intersect(screen));
    }
    if (!listEquals(targets, _targets)) setState(() => _targets = targets);
  }

  void _goTo(int index) {
    setState(() {
      _index = index;
      _targets = const [];
    });
    widget.showStep(_step);
    _tracking.forward(from: 0);
  }

  @override
  void dispose() {
    _tracking.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.outline;
    final shape = _cyberpunkBevel.copyWith(side: BorderSide(color: accent));
    final last = _index == widget.steps.length - 1;
    final viewport = MediaQuery.viewPaddingOf(context);
    return Material(
      key: const ValueKey('cyberpunk-tutorial'),
      type: MaterialType.transparency,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(
            key: const ValueKey('tutorial-highlight'),
            painter: _TutorialHighlight(_targets, accent),
          ),
          CustomSingleChildLayout(
            delegate: _TutorialCardLayout(_targets, viewport),
            child: _cyberpunkOutline(
              theme,
              Material(
                key: const ValueKey('tutorial-card'),
                shape: shape,
                clipBehavior: Clip.antiAlias,
                color: (theme.dialogTheme.backgroundColor ??
                        theme.colorScheme.surface)
                    .withValues(alpha: .94),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Semantics(
                              liveRegion: true,
                              child: AppText(_step.title,
                                  style: theme.textTheme.titleLarge),
                            ),
                          ),
                          IconButton(
                            key: const ValueKey('tutorial-close'),
                            tooltip: localizeText(context, 'close'),
                            onPressed: () => Navigator.pop(context),
                            icon: const _AppIcon(Icons.close),
                          ),
                        ],
                      ),
                      AppText(_step.message, style: theme.textTheme.bodyMedium),
                      const SizedBox(height: 12),
                      Wrap(
                        alignment: WrapAlignment.end,
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          if (_index > 0)
                            TextButton(
                              key: const ValueKey('tutorial-back'),
                              onPressed: () => _goTo(_index - 1),
                              child: const AppText('back'),
                            ),
                          FilledButton(
                            key: const ValueKey('tutorial-next'),
                            style: _cyberpunkCutAction(context),
                            onPressed: last
                                ? () => Navigator.pop(context)
                                : () => _goTo(_index + 1),
                            child: AppText(last ? 'done' : 'next'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              shape: shape,
            ),
          ),
        ],
      ),
    );
  }
}

class _TutorialHighlight extends CustomPainter {
  const _TutorialHighlight(this.targets, this.accent);

  final List<Rect> targets;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    var shade = Path()..addRect(Offset.zero & size);
    final frames = [
      for (final rect in targets) _cyberpunkBevel.getOuterPath(rect),
    ];
    for (final frame in frames) {
      shade = Path.combine(PathOperation.difference, shade, frame);
    }
    canvas.drawPath(shade, Paint()..color = const Color(0x7206030A));
    for (final frame in frames) {
      canvas.drawPath(
        frame,
        Paint()
          ..color = accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.drawPath(
        frame,
        Paint()
          ..color = Color.lerp(accent, Colors.white, .32)!
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
  }

  @override
  bool shouldRepaint(_TutorialHighlight oldDelegate) =>
      !listEquals(targets, oldDelegate.targets) || accent != oldDelegate.accent;
}

class _TutorialCardLayout extends SingleChildLayoutDelegate {
  const _TutorialCardLayout(this.targets, this.safeInsets);

  static const _gap = 12.0;
  final List<Rect> targets;
  final EdgeInsets safeInsets;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.loose(Size(
        math.max(
            0,
            math.min(
                390, constraints.maxWidth - safeInsets.horizontal - 2 * _gap)),
        math.max(0, constraints.maxHeight - safeInsets.vertical - 2 * _gap),
      ));

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final screen = (Offset.zero & size).deflate(_gap);
    final safe = safeInsets.deflateRect(screen);
    if (targets.isEmpty) return safe.center - childSize.center(Offset.zero);
    final target = targets.reduce((a, b) => a.expandToInclude(b));
    final below = safe.bottom - target.bottom - _gap;
    final above = target.top - safe.top - _gap;
    final top = below >= childSize.height || below >= above
        ? target.bottom + _gap
        : target.top - _gap - childSize.height;
    return Offset(
      (target.center.dx - childSize.width / 2)
          .clamp(safe.left, math.max(safe.left, safe.right - childSize.width)),
      top.clamp(safe.top, math.max(safe.top, safe.bottom - childSize.height)),
    );
  }

  @override
  bool shouldRelayout(_TutorialCardLayout oldDelegate) =>
      !listEquals(targets, oldDelegate.targets) ||
      safeInsets != oldDelegate.safeInsets;
}
