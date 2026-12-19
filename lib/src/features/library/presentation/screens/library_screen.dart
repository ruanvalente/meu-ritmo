import 'package:material_ui/material_ui.dart';

import 'package:flutter/foundation.dart';

import '../../../../core/design/library_layout.dart';
import '../../../../core/design/responsive_layout.dart';
import '../../../../core/design/spacing.dart';
import '../../domain/library_filter.dart';
import '../../domain/library_text.dart';
import '../../viewmodels/library_view_model.dart';
import '../widgets/library_error_state.dart';
import '../widgets/library_filter_chips.dart';
import '../widgets/library_header.dart';
import '../widgets/library_no_results.dart';
import '../widgets/library_search_field.dart';
import '../widgets/library_shelf.dart';
import '../widgets/library_skeleton.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({
    required this.viewModel,
    required this.onNewText,
    required this.onOpenText,
    required this.onOpenProgress,
    required this.onOpenSupport,
    this.onOpenAppearance,
    this.greetingName,
    this.isWeb = kIsWeb,
    this.clock = DateTime.now,
    this.routeObserver,
    super.key,
  });

  final LibraryViewModel viewModel;
  final VoidCallback onNewText;
  final ValueChanged<LibraryText> onOpenText;
  final VoidCallback onOpenProgress;
  final VoidCallback onOpenSupport;

  /// Entrada "Aparência" da web (#69); `null` fora dela.
  final VoidCallback? onOpenAppearance;
  final ValueListenable<String?>? greetingName;

  /// Aviso de biblioteca efêmera e altura da barra só na web (#65).
  final bool isWeb;
  final DateTime Function() clock;
  final RouteObserver<PageRoute<dynamic>>? routeObserver;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    widget.viewModel.addListener(_syncSearchField);
    widget.viewModel.load();
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_syncSearchField);
    _searchController.dispose();
    _searchFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _syncSearchField() {
    if (widget.viewModel.searchQuery.isEmpty &&
        _searchController.text.isNotEmpty) {
      _searchController.clear();
    }
  }

  void _clearSearch() {
    _searchController.clear();
    widget.viewModel.clearSearch();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Rolagem vertical única do topo às prateleiras: a saudação
            // cresce a 200% empurrando busca/chips/conteúdo, sem área
            // fracionada que corte texto nem scroll aninhado. Só o
            // "+ Novo texto" fica fixo no rodapé (AC-16, DESIGN §4.2).
            Expanded(
              child: ListenableBuilder(
                listenable: widget.viewModel,
                builder: (context, _) => SingleChildScrollView(
                  controller: _scrollController,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [_buildTop(), _buildContent()],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.marginPhone,
                AppSpacing.betweenCards,
                AppSpacing.marginPhone,
                AppSpacing.marginPhone,
              ),
              child: ElevatedButton(
                clipBehavior: Clip.none,
                onPressed: widget.onNewText,
                child: const Text('+ Novo texto'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTop() {
    final viewModel = widget.viewModel;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.marginPhone,
            AppSpacing.marginPhone,
            AppSpacing.marginPhone,
            0,
          ),
          child: _header(),
        ),
        if (viewModel.status == LibraryStatus.ready) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.marginPhone,
              AppSpacing.grid * 2,
              AppSpacing.marginPhone,
              0,
            ),
            child: LibrarySearchField(
              controller: _searchController,
              focusNode: _searchFocusNode,
              hasText: viewModel.searchQuery.isNotEmpty,
              onChanged: viewModel.setSearchQuery,
              onClear: _clearSearch,
            ),
          ),
          LibraryFilterChips(
            selected: viewModel.filter,
            onSelected: viewModel.selectFilter,
          ),
        ],
      ],
    );
  }

  Widget _header() {
    LibraryHeader header(String? greetingName) => LibraryHeader(
      onOpenProgress: widget.onOpenProgress,
      onOpenSupport: widget.onOpenSupport,
      onNewText: widget.onNewText,
      onGoHome: _goHome,
      onOpenAppearance: widget.onOpenAppearance,
      greetingName: greetingName,
      isWeb: widget.isWeb,
      clock: widget.clock,
      routeObserver: widget.routeObserver,
    );
    final nameViewModel = widget.greetingName;
    if (nameViewModel == null) return header(null);
    return ListenableBuilder(
      listenable: nameViewModel,
      builder: (context, _) => header(nameViewModel.value),
    );
  }

  /// Marca/Início do menu do celular web (#68): já estamos na Home,
  /// então voltar é subir ao topo, sem apagar busca nem filtro.
  void _goHome() {
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
  }

  Widget _buildContent() {
    final viewModel = widget.viewModel;
    switch (viewModel.status) {
      case LibraryStatus.loading:
        return const Padding(
          padding: EdgeInsets.only(top: AppSpacing.betweenSections),
          child: LibrarySkeleton(),
        );
      case LibraryStatus.error:
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.marginPhone,
            AppSpacing.betweenSections,
            AppSpacing.marginPhone,
            0,
          ),
          child: LibraryErrorState(onRetry: viewModel.load),
        );
      case LibraryStatus.ready:
        return _buildShelves(viewModel);
    }
  }

  Widget _buildShelves(LibraryViewModel viewModel) {
    if (viewModel.hasNoSearchResults) {
      return Padding(
        padding: const EdgeInsets.only(top: AppSpacing.grid),
        child: LibraryNoResults(
          onClearSearch: _clearSearch,
          showBackToAll: viewModel.filter != LibraryFilter.all,
          onBackToAll: () => viewModel.selectFilter(LibraryFilter.all),
        ),
      );
    }

    final children = <Widget>[];
    _addContinueShelf(children, viewModel);
    _addMyTextsShelf(children, viewModel);
    _addReadyTextsShelf(children, viewModel);

    return Padding(
      padding: const EdgeInsets.only(
        top: AppSpacing.grid,
        bottom: AppSpacing.betweenSections,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }

  /// Grade de 3 colunas só no desktop web (#66, D-WEB-03); tablet,
  /// celular e nativo mantêm a prateleira do app.
  bool get _desktopWebGrid =>
      widget.isWeb &&
      ResponsiveLayout.forWidth(MediaQuery.sizeOf(context).width).band ==
          ResponsiveBand.desktop;

  void _addSectionGap(List<Widget> children) {
    if (children.isNotEmpty) {
      children.add(const SizedBox(height: AppSpacing.betweenSections));
    }
  }

  void _addContinueShelf(List<Widget> children, LibraryViewModel viewModel) {
    if (viewModel.filter != LibraryFilter.all &&
        viewModel.filter != LibraryFilter.continueReading) {
      return;
    }
    final text = viewModel.filteredContinueText;
    if (text == null) {
      if (viewModel.filter == LibraryFilter.continueReading &&
          !viewModel.hasSearch) {
        _addSectionGap(children);
        children.add(
          LibraryShelf(
            title: 'Continuar lendo',
            texts: const [],
            asColumn: true,
            isContinueReading: true,
            onOpenText: widget.onOpenText,
          ),
        );
        children.add(const SizedBox(height: AppSpacing.betweenCards));
        children.add(
          const LibraryCalmMessage(
            message:
                'Quando você começar um texto, ele aparece aqui '
                'para continuar.',
          ),
        );
      }
      return;
    }
    _addSectionGap(children);
    children.add(
      LibraryShelf(
        title: 'Continuar lendo',
        texts: [text],
        asColumn: true,
        isContinueReading: true,
        onOpenText: widget.onOpenText,
      ),
    );
  }

  void _addMyTextsShelf(List<Widget> children, LibraryViewModel viewModel) {
    if (viewModel.filter != LibraryFilter.all &&
        viewModel.filter != LibraryFilter.myTexts) {
      return;
    }
    final snapshot = viewModel.snapshot;
    if (snapshot == null) {
      return;
    }
    if (viewModel.filteredMyTexts.isEmpty) {
      if (viewModel.hasSearch) {
        return;
      }
      _addSectionGap(children);
      children.add(
        LibraryShelf(
          title: 'Meus textos',
          texts: const [],
          asColumn: true,
          onOpenText: widget.onOpenText,
        ),
      );
      children.add(const SizedBox(height: AppSpacing.betweenCards));
      children.add(
        const LibraryCalmMessage(
          message:
              'Nenhum texto por aqui ainda. Que tal começar por um '
              'texto pronto?',
          showMascot: true,
        ),
      );
      return;
    }
    _addSectionGap(children);
    final grid = _desktopWebGrid;
    final canExpand =
        !grid &&
        !viewModel.hasSearch &&
        !viewModel.showAllMyTexts &&
        viewModel.filteredMyTexts.length > LibraryLayout.maxCardsPerList;
    children.add(
      LibraryShelf(
        title: 'Meus textos',
        texts: grid ? viewModel.filteredMyTexts : viewModel.visibleMyTexts,
        asColumn: !grid && (viewModel.hasSearch || viewModel.showAllMyTexts),
        asGrid: grid,
        actionLabel: canExpand ? 'Ver todos' : null,
        onAction: canExpand ? viewModel.expandMyTexts : null,
        onOpenText: widget.onOpenText,
      ),
    );
  }

  void _addReadyTextsShelf(List<Widget> children, LibraryViewModel viewModel) {
    if (viewModel.filter != LibraryFilter.all &&
        viewModel.filter != LibraryFilter.readyTexts) {
      return;
    }
    final snapshot = viewModel.snapshot;
    if (snapshot == null) {
      return;
    }
    if (viewModel.filteredReadyTexts.isEmpty && viewModel.hasSearch) {
      return;
    }
    _addSectionGap(children);
    final grid = _desktopWebGrid;
    final canExpand =
        !grid &&
        !viewModel.hasSearch &&
        !viewModel.showAllReadyTexts &&
        viewModel.filteredReadyTexts.length > LibraryLayout.maxCardsPerList;
    children.add(
      LibraryShelf(
        title: 'Textos prontos',
        texts: grid
            ? viewModel.filteredReadyTexts
            : viewModel.visibleReadyTexts,
        asColumn: !grid && (viewModel.hasSearch || viewModel.showAllReadyTexts),
        asGrid: grid,
        actionLabel: canExpand
            ? 'Ver os ${snapshot.readyTexts.length} textos'
            : null,
        onAction: canExpand ? viewModel.expandReadyTexts : null,
        onOpenText: widget.onOpenText,
      ),
    );
  }
}
