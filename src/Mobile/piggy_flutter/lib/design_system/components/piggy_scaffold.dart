import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/design_system/components/piggy_glass_surface.dart';
import 'package:piggy_flutter/design_system/tokens/piggy_tokens.dart';
import 'package:piggy_flutter/utils/adaptive_layout.dart';

/// Shared page structure for routed screens: canvas background, glass
/// (large-title) app bar, optional search bar, pull-to-refresh and a bottom
/// toolbar.
class PiggyScaffold extends StatelessWidget {
  const PiggyScaffold({
    super.key,
    required this.title,
    this.slivers = const <Widget>[],
    this.actions = const <Widget>[],
    this.leading,
    this.largeTitle = true,
    this.onRefresh,
    this.searchBar,
    this.bottomToolbar,
    this.floatingActionButton,
    this.scrollController,
  });

  final String title;
  final List<Widget> slivers;
  final List<Widget> actions;
  final Widget? leading;
  final bool largeTitle;
  final RefreshCallback? onRefresh;
  final Widget? searchBar;
  final Widget? bottomToolbar;
  final Widget? floatingActionButton;
  final ScrollController? scrollController;

  static const double _largeTitleExpandedHeight = 112;

  @override
  Widget build(BuildContext context) {
    final PiggyTokens tokens = PiggyTokens.of(context);
    final ThemeData theme = Theme.of(context);
    final double maxContentWidth = AdaptiveLayout.hasSideStripInset(context)
        ? double.infinity
        : AdaptiveLayout.maxContentWidth;
    final bool hasLeading =
        leading != null ||
        (ModalRoute.of(context)?.impliesAppBarDismissal ?? false);

    final Widget appBar = largeTitle
        ? SliverAppBar(
            leading: leading,
            actions: actions,
            pinned: true,
            expandedHeight: _largeTitleExpandedHeight,
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            flexibleSpace: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                const PiggyGlassSurface(),
                FlexibleSpaceBar(
                  titlePadding: EdgeInsetsDirectional.only(
                    start: hasLeading ? 56 : tokens.spacing.l,
                    end: tokens.spacing.l,
                    bottom: tokens.spacing.l,
                  ),
                  expandedTitleScale: 1.5,
                  title: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: theme.colorScheme.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          )
        : SliverAppBar(
            title: Text(title),
            leading: leading,
            actions: actions,
            pinned: true,
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            flexibleSpace: const PiggyGlassSurface(showBottomBorder: true),
          );

    Widget scrollView = CustomScrollView(
      controller: scrollController,
      physics: onRefresh == null ? null : const AlwaysScrollableScrollPhysics(),
      slivers: <Widget>[
        appBar,
        if (searchBar != null)
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              tokens.spacing.l,
              tokens.spacing.s,
              tokens.spacing.l,
              tokens.spacing.s,
            ),
            sliver: SliverToBoxAdapter(child: searchBar),
          ),
        ...slivers,
        SliverSafeArea(
          top: false,
          sliver: SliverToBoxAdapter(child: SizedBox(height: tokens.spacing.l)),
        ),
      ],
    );

    if (onRefresh != null) {
      scrollView = RefreshIndicator.adaptive(
        onRefresh: onRefresh!,
        edgeOffset: MediaQuery.paddingOf(context).top + kToolbarHeight,
        child: scrollView,
      );
    }

    return Scaffold(
      backgroundColor: tokens.canvas,
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: bottomToolbar,
      extendBody: bottomToolbar != null,
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxContentWidth),
          child: scrollView,
        ),
      ),
    );
  }
}
