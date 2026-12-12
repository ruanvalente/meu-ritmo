import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../core/design/button_styles.dart';
import '../core/design/palette.dart';
import '../core/design/radius.dart';
import '../core/design/spacing.dart';
import '../core/design/typography.dart';
import '../core/text/greeting.dart';

/// Campo do nome/apelido opcional (DESIGN.md §4.1): rótulo real acima,
/// linha de privacidade abaixo e frase calma do limite em espaço
/// reservado. Sem autocorreção, sugestões, capitalização automática ou
/// autofill — o app não importa o nome da conta do aparelho.
class GreetingNameField extends StatefulWidget {
  const GreetingNameField({required this.controller, super.key});

  final TextEditingController controller;

  @override
  State<GreetingNameField> createState() => _GreetingNameFieldState();
}

class _GreetingNameFieldState extends State<GreetingNameField> {
  bool get _atLimit =>
      graphemeCount(widget.controller.text) >= greetingNameMaxGraphemes;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    super.dispose();
  }

  void _onTextChanged() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final secondaryStyle = theme.textTheme.bodySmall?.copyWith(
      color: palette.textMuted,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Rótulo visível fora da semântica: o nome acessível é o do
        // campo abaixo, anunciado uma vez só.
        ExcludeSemantics(
          child: Text('Nome ou apelido (opcional)', style: secondaryStyle),
        ),
        const SizedBox(height: AppSpacing.grid),
        Semantics(
          label: 'Nome ou apelido (opcional)',
          textField: true,
          child: TextField(
            controller: widget.controller,
            // maxLines 2 de propósito: com 1, o EditableText roda o
            // singleLineFormatter interno antes do nosso e apaga a
            // quebra colada ("Maria\nClara" → "MariaClara"). Com 2, o
            // _SingleLineFormatter converte a quebra em espaço e o
            // conteúdo continua de uma linha só, na altura de 56 dp.
            minLines: 1,
            maxLines: 2,
            maxLength: greetingNameMaxGraphemes,
            maxLengthEnforcement: MaxLengthEnforcement.enforced,
            autocorrect: false,
            enableSuggestions: false,
            textCapitalization: TextCapitalization.none,
            textInputAction: TextInputAction.done,
            // A tecla de ação fecha o teclado sem avançar sozinha.
            onSubmitted: (_) => FocusScope.of(context).unfocus(),
            keyboardType: TextInputType.text,
            inputFormatters: [_SingleLineFormatter()],
            style: theme.textTheme.bodyMedium?.copyWith(color: palette.text),
            cursorColor: palette.primary,
            decoration: InputDecoration(
              hintText: 'Ex.: Maria',
              hintStyle: theme.textTheme.bodyMedium?.copyWith(
                color: palette.textMuted,
              ),
              counterText: '',
              filled: true,
              fillColor: palette.surface,
              constraints: const BoxConstraints(
                minHeight: AppSpacing.primaryButtonMinHeight,
              ),
              // Respiro vertical derivado dos tokens para a caixa medir
              // exatamente 56 dp a 100% (linha de 26 + 2 × 15) e crescer
              // com a fonte a 200% (DESIGN.md §4.1).
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.grid * 2,
                vertical:
                    (AppSpacing.primaryButtonMinHeight -
                        AppTypography.interfaceBodyLineHeight) /
                    2,
              ),
              border: _border(palette.border),
              enabledBorder: _border(palette.border),
              focusedBorder: _border(
                palette.primary,
                width: focusedFieldBorderWidth,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.grid),
        Text(
          'Fica só neste aparelho, sem conta e sem envio. '
          'Você pode apagar quando quiser.',
          style: secondaryStyle,
        ),
        ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: MediaQuery.textScalerOf(context)
                .scale(AppTypography.secondaryLineHeight),
          ),
          child: _atLimit
              ? Semantics(
                  liveRegion: true,
                  child: Text(
                    'Pode usar um nome mais curto, se quiser.',
                    style: secondaryStyle,
                  ),
                )
              : null,
        ),
      ],
    );
  }

  OutlineInputBorder _border(Color color, {double width = restingBorderWidth}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.field),
      borderSide: BorderSide(color: color, width: width),
    );
  }
}

/// Quebra de linha e controles de espaçamento colados viram um espaço
/// só ("Maria\nClara" → "Maria Clara"); controles invisíveis somem.
/// A normalização ao guardar colapsa os espaços repetidos.
class _SingleLineFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = sanitizeGreetingNameInput(newValue.text);
    if (text == newValue.text) return newValue;
    final selectionEnd = newValue.selection.end.clamp(0, newValue.text.length);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(
        offset: sanitizeGreetingNameInput(
          newValue.text.substring(0, selectionEnd),
        ).length,
      ),
    );
  }
}
