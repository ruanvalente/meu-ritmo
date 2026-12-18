#!/usr/bin/env python3
"""Gera os ícones do app (Android adaptive + legacy, iOS) a partir do mascote.

Fonte: assets/mascote/mascote-coruja-principal.svg
Fundo sólido único: #E9DFD0.

Especificação (issue #56, congelada no gate PO/UX/Arquitetura):
- Android adaptive: caixa do desenho a 58dp no canvas de 108dp (inset 25dp),
  centrada; as pontas do galho escapam do círculo seguro de 66dp e cortam
  na máscara circular — sangramento aceito pelo Ruan no gate da #56 em
  2026-12-18 (DESIGN.md §3.7), não reduzir sem novo gate;
  foreground PNG transparente em
  108/162/216/324/432px; background via @color/ic_launcher_background,
  gravada em values/ic_launcher_background.xml (arquivo dedicado do
  gerador; values/colors.xml nunca é tocado); sem camada monochrome
  (deliberado).
- iOS e Android legacy: caixa do desenho a 86% do canvas (inset 7%),
  PNG RGB sem alfa sobre o fundo #E9DFD0; legacy 48/72/96/144/192px;
  iOS nos 15 arquivos existentes do AppIcon.appiconset (1024 incluso).

Pré-requisito de desenvolvimento (NÃO é dependência do app):
    python3 -m venv /tmp/iconvenv
    /tmp/iconvenv/bin/pip install cairosvg Pillow
O cairosvg só é importado ao gerar/prévia (import preguiçoso);
--check roda só com Pillow.

Uso (a partir da raiz do repositório):
    /tmp/iconvenv/bin/python tool/generate_app_icons.py           # gera tudo
    python3 tool/generate_app_icons.py --check                    # só verifica (só Pillow)
    /tmp/iconvenv/bin/python tool/generate_app_icons.py --preview # folha em /tmp

O AndroidManifest.xml declara android:roundIcon="@mipmap/ic_launcher_round"
(edição única, fora deste script). Contents.json do iOS não é alterado;
--check apenas verifica a consistência dele com os PNGs.
"""

import argparse
import hashlib
import io
import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
SVG = ROOT / "assets/mascote/mascote-coruja-principal.svg"
RES = ROOT / "android/app/src/main/res"
IOS_SET = ROOT / "ios/Runner/Assets.xcassets/AppIcon.appiconset"
BG = (0xE9, 0xDF, 0xD0)
BG_HEX = "#E9DFD0"
MASTER_PX = 2600  # render 10x do viewBox 260x260

DENSITIES = ["mdpi", "hdpi", "xhdpi", "xxhdpi", "xxxhdpi"]
FOREGROUND_PX = [108, 162, 216, 324, 432]  # canvas adaptive 108dp por densidade
LEGACY_PX = [48, 72, 96, 144, 192]  # 48dp por densidade
ADAPTIVE_FRACTION = 58 / 108  # desenho a 58dp, inset 25dp
FLAT_FRACTION = 0.86  # iOS/legacy: inset 7%

ADAPTIVE_XML = """<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
</adaptive-icon>
"""

ROUND_FALLBACK_XML = """<?xml version="1.0" encoding="utf-8"?>
<bitmap xmlns:android="http://schemas.android.com/apk/res/android"
    android:src="@mipmap/ic_launcher" />
"""

BACKGROUND_COLOR_XML = f"""<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">{BG_HEX}</color>
</resources>
"""


def ios_files() -> list[tuple[str, int]]:
    """(filename, px) dos 15 PNGs, derivados do Contents.json existente."""
    contents = json.loads((IOS_SET / "Contents.json").read_text())
    seen: dict[str, int] = {}
    for entry in contents["images"]:
        size = float(entry["size"].split("x")[0])
        scale = float(entry["scale"].rstrip("x"))
        seen[entry["filename"]] = round(size * scale)
    return sorted(seen.items())


def render_drawing() -> Image.Image:
    """SVG renderizado e recortado na caixa do desenho (bbox do alfa)."""
    import cairosvg  # preguiçoso: --check roda só com Pillow

    png = cairosvg.svg2png(url=str(SVG), output_width=MASTER_PX, output_height=MASTER_PX)
    master = Image.open(io.BytesIO(png)).convert("RGBA")
    return master.crop(master.getchannel("A").getbbox())


def compose(drawing: Image.Image, canvas_px: int, fraction: float, flat: bool) -> Image.Image:
    target = round(canvas_px * fraction)
    scale = target / max(drawing.size)
    size = (max(1, round(drawing.width * scale)), max(1, round(drawing.height * scale)))
    resized = drawing.resize(size, Image.LANCZOS)
    if flat:
        canvas = Image.new("RGB", (canvas_px, canvas_px), BG)
        canvas.paste(resized, ((canvas_px - size[0]) // 2, (canvas_px - size[1]) // 2), resized)
        return canvas
    canvas = Image.new("RGBA", (canvas_px, canvas_px), (0, 0, 0, 0))
    canvas.alpha_composite(resized, ((canvas_px - size[0]) // 2, (canvas_px - size[1]) // 2))
    return canvas


def outputs() -> list[tuple[Path, int, float, bool]]:
    """(caminho, canvas_px, fração do desenho, fundo sólido?) dos 25 binários."""
    items = []
    for density, fg_px, legacy_px in zip(DENSITIES, FOREGROUND_PX, LEGACY_PX):
        items.append((RES / f"mipmap-{density}/ic_launcher_foreground.png", fg_px, ADAPTIVE_FRACTION, False))
        items.append((RES / f"mipmap-{density}/ic_launcher.png", legacy_px, FLAT_FRACTION, True))
    for filename, px in ios_files():
        items.append((IOS_SET / filename, px, FLAT_FRACTION, True))
    return items


def generate() -> None:
    drawing = render_drawing()
    print(f"caixa do desenho no master {MASTER_PX}px: {drawing.size}")
    for path, px, fraction, flat in outputs():
        path.parent.mkdir(parents=True, exist_ok=True)
        compose(drawing, px, fraction, flat).save(path)
        print(f"  {path.relative_to(ROOT)} ({px}x{px})")
    anydpi = RES / "mipmap-anydpi-v26"
    anydpi.mkdir(parents=True, exist_ok=True)
    (anydpi / "ic_launcher.xml").write_text(ADAPTIVE_XML)
    (anydpi / "ic_launcher_round.xml").write_text(ADAPTIVE_XML)
    fallback = RES / "mipmap-anydpi"
    fallback.mkdir(parents=True, exist_ok=True)
    (fallback / "ic_launcher_round.xml").write_text(ROUND_FALLBACK_XML)
    values = RES / "values"
    values.mkdir(parents=True, exist_ok=True)
    (values / "ic_launcher_background.xml").write_text(BACKGROUND_COLOR_XML)
    print("  mipmap-anydpi-v26/ic_launcher.xml + ic_launcher_round.xml (idênticos)")
    print("  mipmap-anydpi/ic_launcher_round.xml (fallback pré-26 p/ legacy)")
    print("  values/ic_launcher_background.xml")


def occupancy(img: Image.Image, flat: bool) -> float:
    """Maior dimensão da caixa do desenho / canvas, medida nos pixels."""
    if flat:
        diff = Image.new("RGB", img.size, BG)
        mask = Image.frombytes("L", img.size, bytes(
            255 if a != b else 0
            for a, b in zip(img.convert("RGB").tobytes()[::3], diff.tobytes()[::3])
        ))
        # canal R basta: o desenho difere do fundo em R em toda a borda
        bbox = mask.getbbox()
    else:
        bbox = img.getchannel("A").getbbox()
    return max(bbox[2] - bbox[0], bbox[3] - bbox[1]) / img.width


def check() -> int:
    errors = []
    print(f"{'arquivo':<58} {'px':>5} {'modo':<5} {'ocup.':>6}  sha256")
    for path, px, fraction, flat in outputs():
        rel = str(path.relative_to(ROOT))
        if not path.exists():
            errors.append(f"{rel}: ausente")
            continue
        img = Image.open(path)
        digest = hashlib.sha256(path.read_bytes()).hexdigest()
        occ = occupancy(img, flat)
        print(f"{rel:<58} {px:>5} {img.mode:<5} {occ:>6.3f}  {digest}")
        if img.size != (px, px):
            errors.append(f"{rel}: dimensão {img.size}, esperado {px}x{px}")
        if flat and img.mode != "RGB":
            errors.append(f"{rel}: modo {img.mode}, esperado RGB sem alfa")
        if not flat and img.mode != "RGBA":
            errors.append(f"{rel}: modo {img.mode}, esperado RGBA transparente")
        corners = [img.getpixel(p) for p in [(0, 0), (px - 1, 0), (0, px - 1), (px - 1, px - 1)]]
        if flat and any(c != BG for c in corners):
            errors.append(f"{rel}: cantos {corners}, esperado {BG_HEX}")
        if not flat and any(c[3] != 0 for c in corners):
            errors.append(f"{rel}: cantos do foreground não transparentes {corners}")
        tol = max(2 / px, 0.015)
        if abs(occ - fraction) > tol:
            errors.append(f"{rel}: ocupação {occ:.3f}, esperado {fraction:.3f} ±{tol:.3f}")
    for name in ("ic_launcher.xml", "ic_launcher_round.xml"):
        if not (RES / "mipmap-anydpi-v26" / name).exists():
            errors.append(f"mipmap-anydpi-v26/{name}: ausente")
    if (RES / "mipmap-anydpi-v26/ic_launcher.xml").read_bytes() != (
        RES / "mipmap-anydpi-v26/ic_launcher_round.xml"
    ).read_bytes():
        errors.append("ic_launcher.xml e ic_launcher_round.xml diferem")
    fallback_xml = RES / "mipmap-anydpi/ic_launcher_round.xml"
    if not fallback_xml.exists():
        errors.append("mipmap-anydpi/ic_launcher_round.xml: ausente (fallback pré-26)")
    elif fallback_xml.read_text() != ROUND_FALLBACK_XML:
        errors.append("mipmap-anydpi/ic_launcher_round.xml difere do alias legacy")
    background_xml = RES / "values/ic_launcher_background.xml"
    if not background_xml.exists():
        errors.append("values/ic_launcher_background.xml: ausente")
    elif BG_HEX not in background_xml.read_text():
        errors.append(f"values/ic_launcher_background.xml sem {BG_HEX}")
    if 'android:roundIcon="@mipmap/ic_launcher_round"' not in (
        ROOT / "android/app/src/main/AndroidManifest.xml"
    ).read_text():
        errors.append("AndroidManifest.xml sem android:roundIcon")
    contents = json.loads((IOS_SET / "Contents.json").read_text())
    for entry in contents["images"]:
        px = round(float(entry["size"].split("x")[0]) * float(entry["scale"].rstrip("x")))
        path = IOS_SET / entry["filename"]
        if not path.exists() or Image.open(path).size != (px, px):
            errors.append(f"Contents.json: {entry['filename']} inconsistente com {px}px")
    if errors:
        print("\nFALHAS:")
        for error in errors:
            print(f"  - {error}")
        return 1
    print("\n--check OK: 25 binários, dimensões/alfa/cantos/ocupação/Contents.json consistentes.")
    return 0


def masked(icon: Image.Image, shape: str) -> Image.Image:
    size = icon.width
    mask = Image.new("L", (size, size), 0)
    draw = ImageDraw.Draw(mask)
    if shape == "circular":
        draw.ellipse((0, 0, size - 1, size - 1), fill=255)
    elif shape == "squircle":
        draw.rounded_rectangle((0, 0, size - 1, size - 1), radius=round(size * 0.2237), fill=255)
    else:
        draw.rectangle((0, 0, size - 1, size - 1), fill=255)
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    out.paste(icon.convert("RGBA"), (0, 0), mask)
    return out


def preview(path: Path) -> None:
    drawing = render_drawing()
    adaptive = Image.new("RGBA", (432, 432), BG + (255,))
    adaptive.alpha_composite(compose(drawing, 432, ADAPTIVE_FRACTION, False))
    # launchers mostram ~72dp do canvas de 108dp: recorte central de 2/3
    shown = adaptive.crop((72, 72, 360, 360)).resize((288, 288), Image.LANCZOS)
    legacy48 = compose(drawing, 48, FLAT_FRACTION, True)
    ios180 = compose(drawing, 180, FLAT_FRACTION, True)  # 60pt @3x
    ios1024 = compose(drawing, 1024, FLAT_FRACTION, True).resize((288, 288), Image.LANCZOS)

    font = ImageFont.load_default(size=20)
    cell, label_h = 320, 34
    sheet = Image.new("RGB", (cell * 4, (cell + label_h) * 3), (255, 255, 255))
    draw = ImageDraw.Draw(sheet)
    rows = [
        ("Android adaptive (recorte 72dp) - fundo claro", (245, 245, 245),
         [(masked(shown, s), s) for s in ("circular", "squircle", "quadrada")]),
        ("Android adaptive (recorte 72dp) - fundo escuro", (28, 28, 30),
         [(masked(shown, s), s) for s in ("circular", "squircle", "quadrada")]),
        ("Tamanhos reais e overlay", (245, 245, 245), []),
    ]
    for row, (title, bg, cells) in enumerate(rows):
        y = row * (cell + label_h)
        draw.rectangle((0, y, sheet.width, y + cell + label_h), fill=bg)
        ink = (20, 20, 20) if bg[0] > 128 else (240, 240, 240)
        draw.text((12, y + 6), title, font=font, fill=ink)
        for col, (icon, name) in enumerate(cells):
            x = col * cell + (cell - icon.width) // 2
            sheet.paste(icon, (x, y + label_h), icon)
            draw.text((col * cell + 12, y + label_h + cell - 26), name, font=font, fill=ink)
    y = 2 * (cell + label_h) + label_h
    sheet.paste(legacy48, (12, y + 120))  # 48px reais (48dp mdpi)
    draw.text((12, y + 180), "48px reais", font=font, fill=(20, 20, 20))
    zoom = legacy48.resize((192, 192), Image.NEAREST)
    sheet.paste(zoom, (150, y + 40))
    draw.text((150, y + 240), "legacy 48px x4", font=font, fill=(20, 20, 20))
    ios_shown = masked(ios180, "squircle")
    sheet.paste(ios_shown, (cell + 70, y + 40), ios_shown)
    draw.text((cell + 70, y + 240), "iOS 60pt@3x squircle", font=font, fill=(20, 20, 20))
    sheet.paste(masked(ios1024, "squircle"), (2 * cell + 16, y), masked(ios1024, "squircle"))
    draw.text((2 * cell + 16, y + cell - 26), "iOS 1024 (reduzido)", font=font, fill=(20, 20, 20))
    overlay = adaptive.resize((288, 288), Image.LANCZOS)
    od = ImageDraw.Draw(overlay)
    safe = 288 * 66 / 108
    inset = (288 - safe) / 2
    od.ellipse((inset, inset, 288 - inset, 288 - inset), outline=(220, 30, 30), width=3)
    shown_box = 288 * 72 / 108
    inset = (288 - shown_box) / 2
    od.rectangle((inset, inset, 288 - inset, 288 - inset), outline=(30, 90, 220), width=3)
    sheet.paste(overlay, (3 * cell + 16, y))
    draw.text((3 * cell + 16, y + cell - 26), "108dp: segura 66 / visivel 72",
              font=font, fill=(20, 20, 20))
    sheet.save(path)
    print(f"prévia salva em {path} ({sheet.size[0]}x{sheet.size[1]})")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="verifica sem gerar")
    parser.add_argument("--preview", action="store_true", help="gera a folha de prévia em /tmp")
    args = parser.parse_args()
    if args.check:
        return check()
    generate()
    if args.preview:
        preview(Path("/tmp/qa-56-preview.png"))
    return check()


if __name__ == "__main__":
    sys.exit(main())
