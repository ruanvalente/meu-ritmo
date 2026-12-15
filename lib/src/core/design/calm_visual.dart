import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'onboarding_layout.dart';
import 'palette.dart';

enum CalmVisualKind { book, bookWithSound, shelf }

/// Elemento visual calmo desenhado só com tokens (G-NI-05): formas
/// simples, sem pessoas, sem texto embutido. Decorativo — quem usa
/// envolve em `ExcludeSemantics`.
class CalmVisual extends StatelessWidget {
  const CalmVisual({required this.kind, this.showBubble = true, super.key});

  final CalmVisualKind kind;
  final bool showBubble;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: CalmVisualPainter(
        kind: kind,
        palette: AppPalette.of(context),
        showBubble: showBubble,
      ),
    );
  }
}

/// Zona visual calma centrada e decorativa (bolha do Onboarding,
/// reutilizada na Pausa): largura é fração do disponível até o
/// máximo; [height]/[maxWidth] menores quando o texto precisa do
/// espaço (passo do nome, fonte grande).
class CalmVisualZone extends StatelessWidget {
  const CalmVisualZone({
    required this.kind,
    this.height,
    this.maxWidth,
    super.key,
  });

  final CalmVisualKind kind;
  final double? height;
  final double? maxWidth;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = math.min(
            constraints.maxWidth * OnboardingLayout.bubbleWidthFraction,
            maxWidth ?? OnboardingLayout.bubbleMaxWidth,
          );
          return Center(
            child: SizedBox(
              width: width,
              height: height ?? OnboardingLayout.bubbleHeight,
              child: CalmVisual(kind: kind),
            ),
          );
        },
      ),
    );
  }
}

class CalmVisualPainter extends CustomPainter {
  const CalmVisualPainter({
    required this.kind,
    required this.palette,
    required this.showBubble,
  });

  final CalmVisualKind kind;
  final AppPalette palette;
  final bool showBubble;

  static const double _strokeWidth = 3;

  Paint get _fill => Paint()..color = palette.surface;
  Paint get _stroke => Paint()
    ..color = palette.primary
    ..style = PaintingStyle.stroke
    ..strokeWidth = _strokeWidth
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  @override
  void paint(Canvas canvas, Size size) {
    if (showBubble) {
      canvas.drawOval(Offset.zero & size, Paint()..color = palette.surface2);
    }
    switch (kind) {
      case CalmVisualKind.book:
        _paintBook(canvas, _objectRect(size, 0.52, 0.46));
      case CalmVisualKind.bookWithSound:
        _paintBook(canvas, _objectRect(size, 0.46, 0.44, dx: -0.06));
        _paintSoundArcs(canvas, size);
      case CalmVisualKind.shelf:
        _paintShelf(canvas, _objectRect(size, 0.56, 0.5));
    }
  }

  Rect _objectRect(
    Size size,
    double widthFraction,
    double heightFraction, {
    double dx = 0,
  }) {
    final width = size.width * widthFraction;
    final height = size.height * heightFraction;
    return Rect.fromCenter(
      center: Offset(size.width * (0.5 + dx), size.height / 2),
      width: width,
      height: height,
    );
  }

  void _paintBook(Canvas canvas, Rect rect) {
    final spineX = rect.center.dx;
    final topDip = rect.height * 0.12;
    final left = Path()
      ..moveTo(spineX, rect.top + topDip)
      ..quadraticBezierTo(
        rect.left + rect.width * 0.22,
        rect.top - topDip * 0.4,
        rect.left,
        rect.top + topDip * 0.4,
      )
      ..lineTo(rect.left, rect.bottom - topDip * 0.4)
      ..quadraticBezierTo(
        rect.left + rect.width * 0.22,
        rect.bottom - topDip * 1.2,
        spineX,
        rect.bottom - topDip,
      )
      ..close();
    final right = Path()
      ..moveTo(spineX, rect.top + topDip)
      ..quadraticBezierTo(
        rect.right - rect.width * 0.22,
        rect.top - topDip * 0.4,
        rect.right,
        rect.top + topDip * 0.4,
      )
      ..lineTo(rect.right, rect.bottom - topDip * 0.4)
      ..quadraticBezierTo(
        rect.right - rect.width * 0.22,
        rect.bottom - topDip * 1.2,
        spineX,
        rect.bottom - topDip,
      )
      ..close();
    canvas.drawPath(left, _fill);
    canvas.drawPath(right, _fill);
    canvas.drawPath(left, _stroke);
    canvas.drawPath(right, _stroke);
    canvas.drawLine(
      Offset(spineX, rect.top + topDip),
      Offset(spineX, rect.bottom - topDip),
      _stroke,
    );
    final bookmark = Rect.fromLTWH(
      spineX + rect.width * 0.14,
      rect.top + rect.height * 0.16,
      rect.width * 0.09,
      rect.height * 0.3,
    );
    canvas.drawRect(bookmark, Paint()..color = palette.highlight);
  }

  void _paintSoundArcs(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.72, size.height * 0.42);
    for (final radius in [size.height * 0.12, size.height * 0.22]) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 3,
        2 * math.pi / 3,
        false,
        _stroke,
      );
    }
  }

  void _paintShelf(Canvas canvas, Rect rect) {
    final shelfY = rect.bottom;
    final bookWidth = rect.width * 0.2;
    final gap = rect.width * 0.1;
    final heights = [0.78, 0.95, 0.68];
    var x = rect.left + rect.width * 0.05;
    for (var index = 0; index < heights.length; index++) {
      final height = rect.height * heights[index];
      final book = Rect.fromLTWH(x, shelfY - height, bookWidth, height);
      canvas.drawRect(
        book,
        index == 1 ? (Paint()..color = palette.highlight) : _fill,
      );
      canvas.drawRect(book, _stroke);
      x += bookWidth + gap;
    }
    canvas.drawLine(
      Offset(rect.left - rect.width * 0.04, shelfY),
      Offset(rect.right + rect.width * 0.04, shelfY),
      _stroke,
    );
  }

  @override
  bool shouldRepaint(CalmVisualPainter oldDelegate) {
    return oldDelegate.kind != kind ||
        oldDelegate.showBubble != showBubble ||
        oldDelegate.palette.surface2 != palette.surface2 ||
        oldDelegate.palette.primary != palette.primary ||
        oldDelegate.palette.surface != palette.surface ||
        oldDelegate.palette.highlight != palette.highlight;
  }
}
