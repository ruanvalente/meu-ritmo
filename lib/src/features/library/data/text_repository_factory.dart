export 'text_repository_factory_stub.dart'
    if (dart.library.io) 'text_repository_factory_io.dart'
    if (dart.library.js_interop) 'text_repository_factory_web.dart';
