import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'ready_texts_source.dart';
import 'sqflite_text_repository.dart';

typedef AppTextRepository = SqfliteTextRepository;

/// Na web a biblioteca persiste no navegador (issue #70): o mesmo
/// repositório e o mesmo esquema local do celular, com SQLite WASM
/// guardado em IndexedDB. [prepareStorage] é do banco nativo e
/// não se aplica; aqui pede-se armazenamento persistente ao
/// navegador, quando ele oferece.
AppTextRepository createTextRepository({
  required ReadyTextsSource readyTextsSource,
  Future<void> Function()? prepareStorage,
}) => SqfliteTextRepository(
  readyTextsSource: readyTextsSource,
  databaseFactory: databaseFactoryFfiWeb,
  prepareStorage: _requestPersistentStorage,
);

extension type _StorageManager._(JSObject _) implements JSObject {
  external JSPromise<JSBoolean>? persist();
}

Future<void> _requestPersistentStorage() async {
  try {
    final navigator = globalContext.getProperty<JSObject?>('navigator'.toJS);
    final storage = navigator?.getProperty<_StorageManager?>('storage'.toJS);
    await storage?.persist()?.toDart;
  } on Object {
    // Persistência reforçada é melhoria, não requisito: sem ela a
    // biblioteca abre igual, e o aviso de limpeza continua valendo.
  }
}
