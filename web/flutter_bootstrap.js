{{flutter_js}}
{{flutter_build_config}}
// Sem serviceWorkerSettings: o service worker do Flutter só se
// desregistra; o cache offline é o nosso web/sw.js (issue #70),
// registrado no index.html.
_flutter.loader.load();
