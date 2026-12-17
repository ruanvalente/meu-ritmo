import 'package:flutter/foundation.dart';

import '../../../core/design/library_layout.dart';
import '../domain/library_filter.dart';
import '../domain/library_search.dart';
import '../domain/library_snapshot.dart';
import '../domain/library_text.dart';
import '../domain/text_repository.dart';

enum LibraryStatus { loading, ready, error }

/// Estado da Home/Biblioteca. Sem `BuildContext`, sem rota; falha de
/// leitura vira estado de erro, nunca exceção para a View.
///
/// Busca e chip são estado efêmero: não persistem, não vão a rede e
/// morrem com o ViewModel (G-NI-03/G-NI-04).
class LibraryViewModel extends ChangeNotifier {
  LibraryViewModel(this._repository);

  final TextRepository _repository;

  LibraryStatus _status = LibraryStatus.loading;
  LibrarySnapshot? _snapshot;
  bool _showAllMyTexts = false;
  bool _showAllReadyTexts = false;
  bool _inFlight = false;
  bool _disposed = false;
  String _searchQuery = '';
  LibraryFilter _filter = LibraryFilter.all;

  LibraryStatus get status => _status;
  LibrarySnapshot? get snapshot => _snapshot;
  bool get showAllMyTexts => _showAllMyTexts;
  bool get showAllReadyTexts => _showAllReadyTexts;
  String get searchQuery => _searchQuery;
  LibraryFilter get filter => _filter;
  bool get hasSearch => normalizeForSearch(_searchQuery).isNotEmpty;

  String? get errorMessage {
    if (_status != LibraryStatus.error) {
      return null;
    }
    return 'Não consegui abrir sua biblioteca. Tente de novo.';
  }

  LibraryText? get filteredContinueText {
    final text = _snapshot?.continueText;
    if (text == null || !titleMatchesSearch(text.titulo, _searchQuery)) {
      return null;
    }
    return text;
  }

  List<LibraryText> get filteredMyTexts =>
      _filtered(_snapshot?.myTexts ?? const []);

  List<LibraryText> get filteredReadyTexts =>
      _filtered(_snapshot?.readyTexts ?? const []);

  List<LibraryText> _filtered(List<LibraryText> texts) {
    if (!hasSearch) {
      return texts;
    }
    return [
      for (final text in texts)
        if (titleMatchesSearch(text.titulo, _searchQuery)) text,
    ];
  }

  List<LibraryText> get visibleMyTexts =>
      _visible(filteredMyTexts, _showAllMyTexts);

  List<LibraryText> get visibleReadyTexts =>
      _visible(filteredReadyTexts, _showAllReadyTexts);

  List<LibraryText> _visible(List<LibraryText> texts, bool expanded) {
    if (expanded || hasSearch) {
      return texts;
    }
    return texts.take(LibraryLayout.maxCardsPerList).toList();
  }

  bool get hasNoSearchResults {
    if (!hasSearch) {
      return false;
    }
    return switch (_filter) {
      LibraryFilter.all =>
        filteredContinueText == null &&
            filteredMyTexts.isEmpty &&
            filteredReadyTexts.isEmpty,
      LibraryFilter.continueReading => filteredContinueText == null,
      LibraryFilter.myTexts => filteredMyTexts.isEmpty,
      LibraryFilter.readyTexts => filteredReadyTexts.isEmpty,
    };
  }

  void setSearchQuery(String query) {
    if (query == _searchQuery) {
      return;
    }
    _searchQuery = query;
    _notify();
  }

  void clearSearch() {
    setSearchQuery('');
  }

  void selectFilter(LibraryFilter filter) {
    if (filter == _filter) {
      return;
    }
    _filter = filter;
    _notify();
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
      _searchQuery = '';
      _filter = LibraryFilter.all;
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
