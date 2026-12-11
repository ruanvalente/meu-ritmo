import 'package:material_ui/material_ui.dart';

import '../core/design/spacing.dart';

/// Tela honesta para uma parte que ainda não existe. Não é regra de
/// negócio: só mostra o nome fixo e a issue responsável.
class PendingScreen extends StatelessWidget {
  const PendingScreen({required this.title, required this.mr, super.key});

  final String title;
  final String mr;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.marginPhone),
          child: Text('$title — a implementar ($mr).'),
        ),
      ),
    );
  }
}
