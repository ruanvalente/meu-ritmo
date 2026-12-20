#!/usr/bin/env python3
"""Gera os estilos da tela de espera web a partir dos tokens canônicos.

Os tokens de `lib/src/core/design/` são a única fonte de valores de
cor, tipografia e espaçamento no código (AGENTS.md §5): nenhum valor
pode ser repetido fora daquela pasta. A casca web (`web/index.html` e
`web/manifest.json`) é HTML/JSON e não importa Dart, então os valores
dela são gerados por este script a partir dos tokens — nunca escritos
à mão. O teste `test/core/design/web_shell_tokens_test.dart` falha se
a casca divergir dos tokens, mesmo sem rodar este script.

Mapeamento (token -> casca web):
- `AppColors.bg`               -> `--mr-bg`, `theme-color`,
                                  `background_color`/`theme_color`
- `AppColors.primary`          -> `--mr-primary` (texto da espera)
- `AppColors.textMuted`        -> `--mr-text-muted` (frase)
- `AppColorsDark.bg`           -> `--mr-bg-dark` (espera escura, #69)
- `AppColorsDark.text`         -> `--mr-text-dark` (marca no escuro)
- `AppColorsDark.textMuted`    -> `--mr-text-muted-dark` (frase escura)
- `AppSpacing.betweenCards`    -> `--espera-gap`
- `AppSpacing.marginTablet`    -> `--espera-padding`
- `AppTextStyles.displayTitle` -> marca: família display + fallback,
                                  tamanho, altura de linha e peso
- `AppTypography.fontFamily`, `interfaceBodySize`,
  `interfaceLineHeight`, `bodyWeight` -> frase

As fontes empacotadas (Noto Serif Display, Atkinson Hyperlegible) só
carregam junto com o Flutter; enquanto a espera aparece, o navegador
usa os fallbacks da pilha (Georgia/serif da marca, vindos de
`displayFontFallback`; pilha do sistema na frase, que é fallback da
casca web e não token de design).

Uso (a partir da raiz do repositório, só biblioteca padrão):
    python3 tool/generate_web_shell.py           # gera/atualiza
    python3 tool/generate_web_shell.py --check   # só verifica
"""

import argparse
import difflib
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DESIGN = ROOT / "lib/src/core/design"
INDEX = ROOT / "web/index.html"
MANIFEST = ROOT / "web/manifest.json"

START_MARKER = "/* tokens-web:inicio */"
END_MARKER = "/* tokens-web:fim */"

# Fallback da frase enquanto a Atkinson empacotada não carregou.
SYSTEM_SANS_FALLBACK = ["system-ui", "-apple-system", "Segoe UI", "sans-serif"]
GENERIC_FAMILIES = {"serif", "sans-serif", "system-ui", "-apple-system"}


def fail(message):
    raise SystemExit(f"generate_web_shell: {message}")


def read(path):
    if not path.is_file():
        fail(f"arquivo não encontrado: {path.relative_to(ROOT)}")
    return path.read_text(encoding="utf-8")


def class_segment(source, class_name, next_class=None):
    start = source.find(f"class {class_name} {{")
    if start < 0:
        fail(f"classe {class_name} não encontrada nos tokens")
    if next_class is None:
        return source[start:]
    end = source.find(f"class {next_class} {{", start)
    if end < 0:
        fail(f"classe {next_class} não encontrada nos tokens")
    return source[start:end]


def search(segment, pattern, description):
    match = re.search(pattern, segment)
    if match is None:
        fail(f"token não encontrado: {description}")
    return match


def color_hex(segment, name):
    match = search(
        segment,
        rf"static const Color {name} = Color\(0x([0-9A-Fa-f]{{8}})\);",
        f"token de cor {name}",
    )
    argb = match.group(1).upper()
    if not argb.startswith("FF"):
        fail(f"token de cor {name} não é opaco (0x{argb}); a casca web usa hex")
    return f"#{argb[2:]}"


def double_value(segment, name, owner):
    match = search(
        segment, rf"static const double {name} = ([0-9]+(?:\.[0-9]+)?);",
        f"{owner}.{name}",
    )
    return float(match.group(1))


def string_value(segment, name, owner):
    match = search(
        segment, rf"static const String {name} = '([^']+)';", f"{owner}.{name}"
    )
    return match.group(1)


def weight_value(segment, name):
    match = search(
        segment,
        rf"static const FontWeight {name} = FontWeight\.w([0-9]+);",
        f"AppTypography.{name}",
    )
    return int(match.group(1))


def display_title(typography_source):
    segment = class_segment(typography_source, "AppTextStyles")
    block = search(
        segment, r"displayTitle = TextStyle\((?s:(.*?))\n  \);", "AppTextStyles.displayTitle"
    ).group(1)
    size = float(search(block, r"fontSize: ([0-9]+(?:\.[0-9]+)?),",
                        "displayTitle.fontSize").group(1))
    height = search(
        block,
        r"height: ([0-9]+(?:\.[0-9]+)?)(?:\s*/\s*([0-9]+(?:\.[0-9]+)?))?,",
        "displayTitle.height",
    )
    line_height = float(height.group(1))
    if height.group(2) is not None:
        line_height /= float(height.group(2))
    return size, line_height


def fmt_number(value):
    rounded = round(value, 4)
    if rounded == int(rounded):
        return str(int(rounded))
    return f"{rounded:.4f}".rstrip("0").rstrip(".")


def fmt_px(value):
    return f"{fmt_number(value)}px"


def fmt_family(names):
    parts = []
    for name in names:
        if name in GENERIC_FAMILIES or " " not in name:
            parts.append(name)
        else:
            parts.append(f'"{name}"')
    return ", ".join(parts)


def token_values():
    colors_source = read(DESIGN / "colors.dart")
    colors = class_segment(colors_source, "AppColors", "AppColorsDark")
    colors_dark = class_segment(colors_source, "AppColorsDark")
    typography_source = read(DESIGN / "typography.dart")
    typography = class_segment(typography_source, "AppTypography", "AppTextStyles")
    spacing = class_segment(read(DESIGN / "spacing.dart"), "AppSpacing")

    fallback = search(
        typography,
        r"static const List<String> displayFontFallback = \[([^\]]+)\];",
        "AppTypography.displayFontFallback",
    ).group(1)
    marca_families = [string_value(typography, "displayFontFamily", "AppTypography")]
    marca_families += re.findall(r"'([^']+)'", fallback)
    marca_size, marca_line_height = display_title(typography_source)
    frase_families = [string_value(typography, "fontFamily", "AppTypography")]
    frase_families += SYSTEM_SANS_FALLBACK

    return {
        "bg": color_hex(colors, "bg"),
        "primary": color_hex(colors, "primary"),
        "text_muted": color_hex(colors, "textMuted"),
        "bg_dark": color_hex(colors_dark, "bg"),
        "text_dark": color_hex(colors_dark, "text"),
        "text_muted_dark": color_hex(colors_dark, "textMuted"),
        "gap": double_value(spacing, "betweenCards", "AppSpacing"),
        "padding": double_value(spacing, "marginTablet", "AppSpacing"),
        "marca_family": fmt_family(marca_families),
        "marca_size": marca_size,
        "marca_line_height": marca_line_height,
        "marca_weight": weight_value(typography, "emphasisWeight"),
        "frase_family": fmt_family(frase_families),
        "frase_size": double_value(typography, "interfaceBodySize", "AppTypography"),
        "frase_line_height": double_value(
            typography, "interfaceLineHeight", "AppTypography"
        ),
        "frase_weight": weight_value(typography, "bodyWeight"),
    }


def render_token_block(values):
    lines = [
        ("--mr-bg", values["bg"]),
        ("--mr-primary", values["primary"]),
        ("--mr-text-muted", values["text_muted"]),
        ("--mr-bg-dark", values["bg_dark"]),
        ("--mr-text-dark", values["text_dark"]),
        ("--mr-text-muted-dark", values["text_muted_dark"]),
        ("--espera-gap", fmt_px(values["gap"])),
        ("--espera-padding", fmt_px(values["padding"])),
        ("--marca-font-family", values["marca_family"]),
        ("--marca-font-size", fmt_px(values["marca_size"])),
        ("--marca-line-height", fmt_number(values["marca_line_height"])),
        ("--marca-font-weight", str(values["marca_weight"])),
        ("--frase-font-family", values["frase_family"]),
        ("--frase-font-size", fmt_px(values["frase_size"])),
        ("--frase-line-height", fmt_number(values["frase_line_height"])),
        ("--frase-font-weight", str(values["frase_weight"])),
    ]
    return "\n".join(f"      {name}: {value};" for name, value in lines)


def render_index(current, values):
    start = current.find(START_MARKER)
    end = current.find(END_MARKER)
    if start < 0 or end < 0 or end < start:
        fail(
            "marcadores tokens-web não encontrados em web/index.html; "
            "restaure o bloco gerado antes de rodar o script"
        )
    block_start = current.find("\n", start) + 1
    block_end = current.rfind("\n", start, end) + 1
    rendered = (
        current[:block_start]
        + render_token_block(values)
        + "\n"
        + current[block_end:]
    )
    rendered, count = re.subn(
        r'(<meta name="theme-color" content=")#[0-9A-Fa-f]{6}(">)',
        rf"\g<1>{values['bg']}\g<2>",
        rendered,
    )
    if count != 1:
        fail("meta theme-color não encontrada em web/index.html")
    return rendered


def render_manifest(current, values):
    rendered = current
    for key in ("background_color", "theme_color"):
        rendered, count = re.subn(
            rf'("{key}": ")#[0-9A-Fa-f]{{6}}(")',
            rf"\g<1>{values['bg']}\g<2>",
            rendered,
        )
        if count != 1:
            fail(f"{key} não encontrado em web/manifest.json")
    return rendered


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument(
        "--check",
        action="store_true",
        help="só verifica se a casca web está gerada dos tokens atuais",
    )
    args = parser.parse_args()

    values = token_values()
    targets = [
        (INDEX, render_index(read(INDEX), values)),
        (MANIFEST, render_manifest(read(MANIFEST), values)),
    ]

    diverged = []
    for path, expected in targets:
        current = read(path)
        if current == expected:
            continue
        diverged.append(path)
        if args.check:
            diff = difflib.unified_diff(
                current.splitlines(keepends=True),
                expected.splitlines(keepends=True),
                fromfile=str(path.relative_to(ROOT)),
                tofile=f"{path.relative_to(ROOT)} (gerado dos tokens)",
            )
            sys.stdout.writelines(diff)
        else:
            path.write_text(expected, encoding="utf-8")
            print(f"atualizado: {path.relative_to(ROOT)}")

    if args.check and diverged:
        names = ", ".join(str(path.relative_to(ROOT)) for path in diverged)
        print(
            f"casca web divergente dos tokens: {names}. "
            "Rode: python3 tool/generate_web_shell.py",
            file=sys.stderr,
        )
        return 1
    if not diverged:
        print("casca web já está gerada dos tokens atuais.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
