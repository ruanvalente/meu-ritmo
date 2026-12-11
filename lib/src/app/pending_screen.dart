import 'package:material_ui/material_ui.dart';

import '../core/design/spacing.dart';

/// Tela honesta para uma parte que ainda não existe. Não é regra de
/// negócio: só mostra o nome fixo e a issue responsável.
class PendingScreen extends StatelessWidget {
  const PendingScreen({
    required this.title,
    required this.mr,
    this.detail,
    super.key,
  });

  final String title;
  final String mr;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.marginPhone),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$title — a implementar ($mr).'),
              if (detail case final detail?) ...[
                const SizedBox(height: AppSpacing.betweenCards),
                Text(detail),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
