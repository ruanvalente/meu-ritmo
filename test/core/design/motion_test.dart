import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:meu_ritmo/src/core/design/motion.dart';

void main() {
  test('motion calmo dentro dos limites G-RD-11', () {
    expect(CalmMotion.breathMaxScale, lessThanOrEqualTo(1.02));
    expect(CalmMotion.breathCycle, const Duration(seconds: 3));
    expect(
      CalmMotion.transition,
      lessThanOrEqualTo(const Duration(milliseconds: 200)),
    );
  });

  testWidgets('reduced motion mantém o filho estático', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: CalmBreathing(child: SizedBox(width: 10, height: 10)),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    final transform = tester.widget<Transform>(find.byType(Transform));
    expect(transform.transform.getMaxScaleOnAxis(), 1.0);
  });
}
