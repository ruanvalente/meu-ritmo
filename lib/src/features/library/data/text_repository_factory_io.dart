import 'ready_texts_source.dart';
import 'sqflite_text_repository.dart';

typedef AppTextRepository = SqfliteTextRepository;

AppTextRepository createTextRepository({
  required ReadyTextsSource readyTextsSource,
  Future<void> Function()? prepareStorage,
}) => SqfliteTextRepository(
  readyTextsSource: readyTextsSource,
  prepareStorage: prepareStorage,
);
