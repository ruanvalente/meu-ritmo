import 'memory_text_repository.dart';
import 'ready_texts_source.dart';

typedef AppTextRepository = MemoryTextRepository;

/// Na web desta fatia a biblioteca vive em memória (#65);
/// [prepareStorage] é do banco nativo e não se aplica.
AppTextRepository createTextRepository({
  required ReadyTextsSource readyTextsSource,
  Future<void> Function()? prepareStorage,
}) => MemoryTextRepository(readyTextsSource: readyTextsSource);
