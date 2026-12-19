import 'memory_text_repository.dart';
import 'ready_texts_source.dart';

typedef AppTextRepository = MemoryTextRepository;

AppTextRepository createTextRepository({
  required ReadyTextsSource readyTextsSource,
  Future<void> Function()? prepareStorage,
}) => MemoryTextRepository(readyTextsSource: readyTextsSource);
