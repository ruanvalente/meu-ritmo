import 'package:material_ui/material_ui.dart';

import '../../../../core/design/button_styles.dart';
import '../../../../core/design/library_layout.dart';
import '../../../../core/design/spacing.dart';
import '../../domain/library_text.dart';
import '../../viewmodels/library_view_model.dart';
import '../widgets/library_error_state.dart';
import '../widgets/library_header.dart';
import '../widgets/library_skeleton.dart';
import '../widgets/text_card.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({
    required this.viewModel,
    required this.onNewText,
    required this.onOpenText,
    required this.onOpenProgress,
    required this.onOpenSupport,
    super.key,
  });

  final LibraryViewModel viewModel;
  final VoidCallback onNewText;
  final ValueChanged<LibraryText> onOpenText;
  final VoidCallback onOpenProgress;
  final VoidCallback onOpenSupport;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  @override
  void initState() {
    super.initState();
    widget.viewModel.load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.marginPhone),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LibraryHeader(
                onOpenProgress: widget.onOpenProgress,
                onOpenSupport: widget.onOpenSupport,
              ),
              const SizedBox(height: AppSpacing.betweenSections),
              Expanded(
                child: ListenableBuilder(
                  listenable: widget.viewModel,
                  builder: (context, _) => _buildBody(),
                ),
              ),
              const SizedBox(height: AppSpacing.betweenCards),
              ElevatedButton(
                clipBehavior: Clip.none,
                onPressed: widget.onNewText,
                child: const Text('+ Novo texto'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    final viewModel = widget.viewModel;
    switch (viewModel.status) {
      case LibraryStatus.loading:
        return const LibrarySkeleton();
      case LibraryStatus.error:
        return SingleChildScrollView(
          child: LibraryErrorState(onRetry: viewModel.load),
        );
      case LibraryStatus.ready:
        return _buildReady(viewModel);
    }
  }

  Widget _buildReady(LibraryViewModel viewModel) {
    final snapshot = viewModel.snapshot;
    if (snapshot == null) {
      return const LibrarySkeleton();
    }
    final children = <Widget>[];

    final continueText = snapshot.continueText;
    if (continueText != null) {
      children.add(_sectionHeader('Continuar de onde parei'));
      _addCard(children, continueText, showProgress: true);
      children.add(const SizedBox(height: AppSpacing.betweenSections));
    }

    children.add(_sectionHeader('Meus textos'));
    if (snapshot.myTextsIsEmpty) {
      children.add(const _EmptyMessage());
      children.add(const SizedBox(height: AppSpacing.betweenSections));
    } else {
      for (final text in viewModel.visibleMyTexts) {
        _addCard(children, text, showProgress: true);
      }
      if (snapshot.myTexts.length > LibraryLayout.maxCardsPerList &&
          !viewModel.showAllMyTexts) {
        children.add(_expandLink('Ver todos', viewModel.expandMyTexts));
      }
      children.add(const SizedBox(height: AppSpacing.betweenSections));
    }

    children.add(_sectionHeader('Textos prontos'));
    for (final text in viewModel.visibleReadyTexts) {
      _addCard(children, text, showProgress: false);
    }
    if (snapshot.readyTexts.length > LibraryLayout.maxCardsPerList &&
        !viewModel.showAllReadyTexts) {
      children.add(
        _expandLink(
          'Ver os ${snapshot.readyTexts.length} textos',
          viewModel.expandReadyTexts,
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        // O viewport inclui o anel externo, e o padding mantém os cartões alinhados.
        final viewportWidth = constraints.maxWidth + 2 * focusRingOuterInset;
        return OverflowBox(
          minWidth: viewportWidth,
          maxWidth: viewportWidth,
          child: ListView(
            padding: const EdgeInsets.symmetric(
              horizontal: focusRingOuterInset,
            ),
            children: children,
          ),
        );
      },
    );
  }

  void _addCard(
    List<Widget> children,
    LibraryText text, {
    required bool showProgress,
  }) {
    children.add(
      TextCard(
        text: text,
        showProgress: showProgress,
        onTap: () => widget.onOpenText(text),
      ),
    );
    children.add(const SizedBox(height: AppSpacing.betweenCards));
  }

  Widget _sectionHeader(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.betweenCards),
      child: Semantics(
        header: true,
        child: Text(label, style: Theme.of(context).textTheme.titleMedium),
      ),
    );
  }

  Widget _expandLink(String label, VoidCallback onPressed) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.betweenCards),
      child: Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          style: libraryTextButtonStyle(),
          clipBehavior: Clip.none,
          onPressed: onPressed,
          child: Text(label),
        ),
      ),
    );
  }
}

class _EmptyMessage extends StatelessWidget {
  const _EmptyMessage();

  @override
  Widget build(BuildContext context) {
    return Text(
      'Você ainda não tem textos. Que tal começar por um texto pronto?',
      style: Theme.of(context).textTheme.bodyMedium,
    );
  }
}
