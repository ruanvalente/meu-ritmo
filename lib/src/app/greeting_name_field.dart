import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../core/design/palette.dart';
import '../core/design/radius.dart';
import '../core/design/spacing.dart';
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
        Text('Nome ou apelido (opcional)', style: secondaryStyle),
        const SizedBox(height: AppSpacing.grid),
        Semantics(
          label: 'Nome ou apelido (opcional)',
          textField: true,
          child: TextField(
            controller: widget.controller,
            maxLength: greetingNameMaxGraphemes,
            maxLengthEnforcement: MaxLengthEnforcement.enforced,
            autocorrect: false,
            enableSuggestions: false,
            textCapitalization: TextCapitalization.none,
            textInputAction: TextInputAction.done,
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
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.grid * 2,
                vertical: AppSpacing.grid * 2,
              ),
              border: _border(palette.border),
              enabledBorder: _border(palette.border),
              focusedBorder: _border(palette.primary, width: 2),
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
            minHeight: MediaQuery.textScalerOf(context).scale(22),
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

  OutlineInputBorder _border(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.field),
      borderSide: BorderSide(color: color, width: width),
    );
  }
}

/// Quebra de linha e caracteres de controle colados viram um espaço só;
/// a normalização ao guardar colapsa os espaços repetidos.
class _SingleLineFormatter extends TextInputFormatter {
  static final RegExp _control = RegExp(r'[\u0000-\u001F\u007F]+');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (!_control.hasMatch(newValue.text)) return newValue;
    final text = newValue.text.replaceAll(_control, ' ');
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(
        offset: newValue.selection.end.clamp(0, text.length),
      ),
    );
  }
}
