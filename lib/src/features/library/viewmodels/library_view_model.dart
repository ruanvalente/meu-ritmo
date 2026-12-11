import 'package:flutter/foundation.dart';

import '../../../core/design/library_layout.dart';
import '../domain/library_snapshot.dart';
import '../domain/library_text.dart';
import '../domain/text_repository.dart';

enum LibraryStatus { loading, ready, error }

/// Estado da Home/Biblioteca. Sem `BuildContext`, sem rota; falha de
/// leitura vira estado de erro, nunca exceção para a View.
class LibraryViewModel extends ChangeNotifier {
  LibraryViewModel(this._repository);

  final TextRepository _repository;

  LibraryStatus _status = LibraryStatus.loading;
  LibrarySnapshot? _snapshot;
  bool _showAllMyTexts = false;
  bool _showAllReadyTexts = false;
  bool _inFlight = false;
  bool _disposed = false;

  LibraryStatus get status => _status;
  LibrarySnapshot? get snapshot => _snapshot;
  bool get showAllMyTexts => _showAllMyTexts;
  bool get showAllReadyTexts => _showAllReadyTexts;

  String? get errorMessage {
    if (_status != LibraryStatus.error) {
      return null;
    }
    return 'Não consegui abrir sua biblioteca. Tente de novo.';
  }

  List<LibraryText> get visibleMyTexts =>
      _visible(_snapshot?.myTexts ?? const [], _showAllMyTexts);

  List<LibraryText> get visibleReadyTexts =>
      _visible(_snapshot?.readyTexts ?? const [], _showAllReadyTexts);

  List<LibraryText> _visible(List<LibraryText> texts, bool expanded) {
    if (expanded) {
      return texts;
    }
    return texts.take(LibraryLayout.maxCardsPerList).toList();
  }

  Future<void> load() async {
    if (_inFlight) {
      return;
    }
    _inFlight = true;
    _status = LibraryStatus.loading;
    _notify();
    try {
      final snapshot = await _repository.loadLibrary();
      _snapshot = snapshot;
      _showAllMyTexts = false;
      _showAllReadyTexts = false;
      _status = LibraryStatus.ready;
    } on Exception {
      _snapshot = null;
      _status = LibraryStatus.error;
    } finally {
      _inFlight = false;
      _notify();
    }
  }

  void expandMyTexts() {
    if (_showAllMyTexts) {
      return;
    }
    _showAllMyTexts = true;
    _notify();
  }

  void expandReadyTexts() {
    if (_showAllReadyTexts) {
      return;
    }
    _showAllReadyTexts = true;
    _notify();
  }

  void _notify() {
    if (_disposed) {
      return;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
