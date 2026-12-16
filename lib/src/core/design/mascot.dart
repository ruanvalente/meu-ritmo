import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import 'motion.dart';

/// Variantes do mascote coruja (DESIGN.md §3.6, G-RD-03/G-RD-07).
/// SVG original validado no redesign v2; nunca na Sessão nem atrás
/// de texto.
enum MascotVariant {
  principal('assets/mascote/mascote-coruja-principal.svg'),
  boasVindas('assets/mascote/mascote-coruja-boas-vindas.svg'),
  curiosa('assets/mascote/mascote-coruja-curiosa.svg'),
  pausa('assets/mascote/mascote-coruja-pausa.svg'),
  contorno('assets/mascote/mascote-coruja-contorno.svg'),
  sobreEscuro('assets/mascote/mascote-coruja-sobre-escuro.svg'),
  pretaCards('assets/mascote/mascote-coruja-preta-cards.svg');

  const MascotVariant(this.assetPath);

  final String assetPath;
}

/// Coruja lendo um livro. Decorativa por padrão para o leitor de tela;
/// com [semanticLabel], anuncia-se como marca da tela. Nunca é o único
/// sinal de uma ação. [breathing] liga o respiro calmo (G-RD-11), que
/// para com reduced motion — usar só em Splash/Onboarding/Pausa.
class Mascot extends StatelessWidget {
  const Mascot({
    this.variant = MascotVariant.principal,
    this.size = 160,
    this.semanticLabel,
    this.breathing = false,
    super.key,
  });

  final MascotVariant variant;
  final double size;
  final String? semanticLabel;
  final bool breathing;

  @override
  Widget build(BuildContext context) {
    final label = semanticLabel;
    Widget mascot = SvgPicture.asset(
      variant.assetPath,
      width: size,
      height: size,
      excludeFromSemantics: label == null,
      semanticsLabel: label,
    );
    if (label == null) {
      mascot = ExcludeSemantics(child: mascot);
    }
    if (breathing) {
      mascot = CalmBreathing(child: mascot);
    }
    return mascot;
  }
}
