import 'package:material_ui/material_ui.dart';

/// Limiar de fonte grande usado pelas telas do leitor para empilhar
/// controles em vez de mantê-los lado a lado.
class AppTextScale {
  const AppTextScale._();

  static const double largeThreshold = 1.6;

  static bool isLarge(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(1) >= largeThreshold;
}
