import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/design/calm_visual.dart';

/// Zona visual do Onboarding: bolha calma centrada, decorativa.
class OnboardingVisual extends StatelessWidget {
  const OnboardingVisual({required this.kind, super.key});

  final CalmVisualKind kind;

  static const double maxBubbleWidth = 280;
  static const double bubbleHeight = 190;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = math.min(constraints.maxWidth * 0.8, maxBubbleWidth);
          return Center(
            child: SizedBox(
              width: width,
              height: bubbleHeight,
              child: CalmVisual(kind: kind),
            ),
          );
        },
      ),
    );
  }
}
