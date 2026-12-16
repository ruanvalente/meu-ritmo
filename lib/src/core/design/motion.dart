import 'package:material_ui/material_ui.dart';

/// Motion calmo do mascote (G-RD-11, DESIGN.md §3.6): respiro de escala
/// até 2% em ciclo de 3 s, só onde a pessoa chega ou descansa — nunca na
/// Sessão. Reduced motion para tudo.
class CalmMotion {
  const CalmMotion._();

  static const Duration breathCycle = Duration(seconds: 3);
  static const double breathMaxScale = 1.02;
  static const Duration transition = Duration(milliseconds: 200);
}

/// Aplica o respiro calmo ao filho; com reduced motion, filho estático.
class CalmBreathing extends StatefulWidget {
  const CalmBreathing({required this.child, super.key});

  final Widget child;

  @override
  State<CalmBreathing> createState() => _CalmBreathingState();
}

class _CalmBreathingState extends State<CalmBreathing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: CalmMotion.breathCycle,
  );
  bool _animating = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (reduced && _animating) {
      _controller.stop();
      _controller.value = 0;
      _animating = false;
    } else if (!reduced && !_animating) {
      _controller.repeat(reverse: true);
      _animating = true;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final scale =
            1 +
            (CalmMotion.breathMaxScale - 1) *
                Curves.easeInOut.transform(_controller.value);
        return Transform.scale(
          scale: scale,
          alignment: Alignment.bottomCenter,
          child: child,
        );
      },
      child: widget.child,
    );
  }
}
