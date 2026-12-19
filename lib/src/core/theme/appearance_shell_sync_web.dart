import 'dart:js_interop';

import 'package:material_ui/material_ui.dart';

import '../design/colors.dart';
import 'appearance_preference.dart';

/// Mantém a casca do navegador coerente com a escolha feita no
/// app — `color-scheme`, fundo do documento e `theme-color` — para
/// a barra do navegador e a rolagem acompanharem a troca sem
/// recarregar. A abertura já nasce certa pelo script da casca
/// (web/index.html); isto cobre a troca durante o uso e, com
/// Sistema, a mudança do tema do aparelho com a página aberta.
typedef AppearanceShellSync = void Function(AppearancePreference preference);

AppearanceShellSync createAppearanceShellSync() {
  var current = AppearancePreference.system;

  void apply() {
    final dark = switch (current) {
      AppearancePreference.dark => true,
      AppearancePreference.light => false,
      AppearancePreference.system =>
        _window.matchMedia('(prefers-color-scheme: dark)').matches,
    };
    final background = _hex(dark ? AppColorsDark.bg : AppColors.bg);
    final document = _window.document;
    final root = document.documentElement;
    root.dataset.theme = dark ? 'dark' : 'light';
    root.style.colorScheme = dark ? 'dark' : 'light';
    root.style.backgroundColor = background;
    document.body?.style.backgroundColor = background;
    document
        .querySelector('meta[name="theme-color"]')
        ?.setAttribute('content', background);
  }

  _window
      .matchMedia('(prefers-color-scheme: dark)')
      .addEventListener('change', (() => apply()).toJS);

  return (preference) {
    current = preference;
    apply();
  };
}

String _hex(Color color) {
  final rgb = color.toARGB32() & 0xFFFFFF;
  return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
}

@JS('window')
external _Window get _window;

extension type _Window(JSObject _) implements JSObject {
  external _Document get document;
  external _MediaQueryList matchMedia(String query);
}

extension type _Document(JSObject _) implements JSObject {
  external _Element get documentElement;
  external _Element? get body;
  external _Element? querySelector(String selector);
}

extension type _Element(JSObject _) implements JSObject {
  external _Dataset get dataset;
  external _Style get style;
  external void setAttribute(String name, String value);
}

extension type _Dataset(JSObject _) implements JSObject {
  external set theme(String value);
}

extension type _Style(JSObject _) implements JSObject {
  external set colorScheme(String value);
  external set backgroundColor(String value);
}

extension type _MediaQueryList(JSObject _) implements JSObject {
  external bool get matches;
  external void addEventListener(String type, JSFunction listener);
}
