part of 'main.dart';

class _PencilFinish extends StatelessWidget {
  const _PencilFinish({required this.enabled, required this.child});

  final bool enabled;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.expand,
        children: [
          child,
          if (enabled)
            const Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(
                    key: ValueKey('pencil-paper-finish'),
                    painter: _PencilPaper(),
                  ),
                ),
              ),
            ),
        ],
      );
}

class _PencilPaper extends CustomPainter {
  const _PencilPaper();

  static const _tileSize = 192.0;
  static final _paper = _makePaper();
  static final _graphite = _makeGraphite();

  static ui.Picture _makePaper() {
    final random = math.Random(641);
    final recorder = ui.PictureRecorder();
    final tile = Offset.zero & const Size.square(_tileSize);
    final canvas = Canvas(recorder, tile)..clipRect(tile);
    final paint = Paint()..strokeWidth = .55;
    for (var i = 0; i < 2600; i++) {
      final origin = Offset(
        random.nextDouble() * _tileSize,
        random.nextDouble() * _tileSize,
      );
      paint.color =
          i.isEven ? const Color(0x190F0F0F) : const Color(0x2EFFFFFF);
      canvas.drawLine(
        origin,
        origin.translate(1 + random.nextDouble() * 2, -random.nextDouble()),
        paint,
      );
    }
    return recorder.endRecording();
  }

  static ui.Picture _makeGraphite() {
    final random = math.Random(752);
    final recorder = ui.PictureRecorder();
    final tile = Offset.zero & const Size.square(_tileSize);
    final canvas = Canvas(recorder, tile)..clipRect(tile);
    final paint = Paint()..strokeWidth = .65;
    for (var i = 0; i < 480; i++) {
      final origin = Offset(
        random.nextDouble() * _tileSize,
        random.nextDouble() * _tileSize,
      );
      final length = 3 + random.nextDouble() * 13;
      paint.color =
          i.isEven ? const Color(0x170F0F0F) : const Color(0x19FFFFFF);
      canvas.drawLine(origin, origin.translate(length, -length * .52), paint);
    }
    return recorder.endRecording();
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (var y = 0.0; y < size.height; y += _tileSize) {
      for (var x = 0.0; x < size.width; x += _tileSize) {
        canvas.save();
        canvas.translate(x, y);
        canvas.drawPicture(_paper);
        canvas.drawPicture(_graphite);
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_PencilPaper oldDelegate) => false;
}

class _PencilFrame extends RoundedRectangleBorder {
  const _PencilFrame({super.side, super.borderRadius});

  @override
  _PencilFrame copyWith(
          {BorderSide? side, BorderRadiusGeometry? borderRadius}) =>
      _PencilFrame(
        side: side ?? this.side,
        borderRadius: borderRadius ?? this.borderRadius,
      );

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none || rect.isEmpty) return;
    if (rect.shortestSide < 8 || borderRadius != BorderRadius.zero) {
      super.paint(canvas, rect, textDirection: textDirection);
      return;
    }
    final edge = rect.deflate(side.width / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(.75, side.width * .67)
      ..color = side.color;
    final outline = Path()
      ..moveTo(edge.left, edge.top + .25)
      ..lineTo(edge.left + edge.width * .24, edge.top - .35)
      ..lineTo(edge.left + edge.width * .65, edge.top + .3)
      ..lineTo(edge.right - .2, edge.top)
      ..lineTo(edge.right + .35, edge.top + edge.height * .45)
      ..lineTo(edge.right, edge.bottom - .15)
      ..lineTo(edge.left + edge.width * .72, edge.bottom + .35)
      ..lineTo(edge.left + edge.width * .33, edge.bottom - .3)
      ..lineTo(edge.left + .15, edge.bottom)
      ..lineTo(edge.left - .35, edge.top + edge.height * .55)
      ..close();
    canvas.drawPath(outline, paint);
    canvas.drawPath(
      getOuterPath(rect.deflate(side.width + 1), textDirection: textDirection),
      paint
        ..strokeWidth = .55
        ..color = side.color.withValues(alpha: side.color.a * .37),
    );
  }
}

class _PencilField extends OutlineInputBorder {
  const _PencilField(
      {super.borderSide,
      super.gapPadding,
      super.borderRadius = BorderRadius.zero});

  @override
  _PencilField copyWith({
    BorderSide? borderSide,
    BorderRadius? borderRadius,
    double? gapPadding,
  }) =>
      _PencilField(
        borderSide: borderSide ?? this.borderSide,
        borderRadius: borderRadius ?? this.borderRadius,
        gapPadding: gapPadding ?? this.gapPadding,
      );

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) =>
      b is OutlineInputBorder ? _interpolate(this, b, t) : super.lerpTo(b, t);

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) =>
      a is OutlineInputBorder ? _interpolate(a, this, t) : super.lerpFrom(a, t);

  _PencilField _interpolate(
          OutlineInputBorder a, OutlineInputBorder b, double t) =>
      _PencilField(
        borderSide: BorderSide.lerp(a.borderSide, b.borderSide, t),
        borderRadius: BorderRadius.lerp(a.borderRadius, b.borderRadius, t)!,
        gapPadding: ui.lerpDouble(a.gapPadding, b.gapPadding, t)!,
      );

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    double? gapStart,
    double gapExtent = 0,
    double gapPercentage = 0,
    TextDirection? textDirection,
  }) {
    if (borderSide.style == BorderStyle.none || rect.shortestSide < 8) return;
    if (gapPercentage == 0 || gapExtent == 0) {
      _PencilFrame(side: borderSide, borderRadius: borderRadius)
          .paint(canvas, rect, textDirection: textDirection);
    } else {
      super.paint(canvas, rect,
          gapStart: gapStart,
          gapExtent: gapExtent,
          gapPercentage: gapPercentage,
          textDirection: textDirection);
      OutlineInputBorder(
        borderRadius: borderRadius,
        gapPadding: gapPadding,
        borderSide: BorderSide(
          color: borderSide.color.withValues(alpha: borderSide.color.a * .37),
          width: .55,
        ),
      ).paint(canvas, rect.deflate(2),
          gapStart: gapStart == null ? null : gapStart - 2,
          gapExtent: gapExtent,
          gapPercentage: gapPercentage,
          textDirection: textDirection);
    }
  }
}
