import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/design/calm_visual.dart';
import '../core/design/onboarding_layout.dart';

/// Zona visual do Onboarding: bolha calma centrada, decorativa.
class OnboardingVisual extends StatelessWidget {
  const OnboardingVisual({
    required this.kind,
    this.height,
    this.maxWidth,
    super.key,
  });

  final CalmVisualKind kind;

  /// Menor no passo do nome, para caber o campo sem apertar (DESIGN §4.1).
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
