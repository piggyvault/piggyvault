import 'dart:ui' show DisplayFeature;

import 'package:material_ui/material_ui.dart';

enum VerticalControlsSide { left, right }

abstract final class AdaptiveLayout {
  static const double compactBreakpoint = 600;
  static const double maxContentWidth = 720;
  static const double minSideStripWidth = 64;

  static bool isExpanded(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= compactBreakpoint;

  static bool hasSideStripInset(BuildContext context) {
    final windowInsets = context
        .dependOnInheritedWidgetOfExactType<_WindowInsetsScope>();
    final mediaQuery = MediaQuery.of(context);
    final safeLeft =
        windowInsets?.safeLeft ??
        (mediaQuery.padding.left > mediaQuery.viewPadding.left
            ? mediaQuery.padding.left
            : mediaQuery.viewPadding.left);
    final safeRight =
        windowInsets?.safeRight ??
        (mediaQuery.padding.right > mediaQuery.viewPadding.right
            ? mediaQuery.padding.right
            : mediaQuery.viewPadding.right);

    return safeLeft >= minSideStripWidth || safeRight >= minSideStripWidth;
  }

  static VerticalControlsSide? verticalControlsSide(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final windowInsets = context
        .dependOnInheritedWidgetOfExactType<_WindowInsetsScope>();
    final mediaQuery = MediaQuery.of(context);
    final safeLeft =
        windowInsets?.safeLeft ??
        (mediaQuery.padding.left > mediaQuery.viewPadding.left
            ? mediaQuery.padding.left
            : mediaQuery.viewPadding.left);
    final safeRight =
        windowInsets?.safeRight ??
        (mediaQuery.padding.right > mediaQuery.viewPadding.right
            ? mediaQuery.padding.right
            : mediaQuery.viewPadding.right);

    if (safeLeft >= AdaptiveLayout.minSideStripWidth ||
        safeRight >= AdaptiveLayout.minSideStripWidth) {
      return safeLeft > safeRight
          ? VerticalControlsSide.left
          : VerticalControlsSide.right;
    }

    if (size.width < 560) return null;

    if (size.width > size.height && size.height < 500) {
      return VerticalControlsSide.right;
    }
    return null;
  }

  static double sideStripWidth(
    BuildContext context,
    VerticalControlsSide side,
  ) {
    final windowInsets = context
        .dependOnInheritedWidgetOfExactType<_WindowInsetsScope>();
    if (windowInsets != null) {
      return side == VerticalControlsSide.left
          ? windowInsets.safeLeft
          : windowInsets.safeRight;
    }

    final mediaQuery = MediaQuery.of(context);
    final padding = mediaQuery.padding;
    final viewPadding = mediaQuery.viewPadding;
    final safeInset = side == VerticalControlsSide.left
        ? (padding.left > viewPadding.left ? padding.left : viewPadding.left)
        : (padding.right > viewPadding.right
              ? padding.right
              : viewPadding.right);
    return safeInset;
  }
}

class BottomBarInset extends InheritedWidget {
  const BottomBarInset({super.key, required this.height, required super.child});

  final double height;

  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<BottomBarInset>()?.height ??
      62;

  @override
  bool updateShouldNotify(BottomBarInset oldWidget) =>
      height != oldWidget.height;
}

class AdaptiveFrame extends StatelessWidget {
  const AdaptiveFrame({super.key, required this.child, this.backgroundColor});

  final Widget child;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final windowMediaQuery = MediaQuery.of(context);
    final windowSize = MediaQuery.sizeOf(context);
    final safeLeft =
        windowMediaQuery.padding.left > windowMediaQuery.viewPadding.left
        ? windowMediaQuery.padding.left
        : windowMediaQuery.viewPadding.left;
    final safeRight =
        windowMediaQuery.padding.right > windowMediaQuery.viewPadding.right
        ? windowMediaQuery.padding.right
        : windowMediaQuery.viewPadding.right;
    final safeTop =
        windowMediaQuery.padding.top > windowMediaQuery.viewPadding.top
        ? windowMediaQuery.padding.top
        : windowMediaQuery.viewPadding.top;
    final safeBottom =
        windowMediaQuery.padding.bottom > windowMediaQuery.viewPadding.bottom
        ? windowMediaQuery.padding.bottom
        : windowMediaQuery.viewPadding.bottom;
    final availableWidth = (windowSize.width - safeLeft - safeRight)
        .clamp(0, double.infinity)
        .toDouble();
    final isExpanded = AdaptiveLayout.isExpanded(context);
    final contentWidth =
        isExpanded && !AdaptiveLayout.hasSideStripInset(context)
        ? availableWidth.clamp(0, AdaptiveLayout.maxContentWidth).toDouble()
        : availableWidth;
    final leftOffset = safeLeft + (availableWidth - contentWidth) / 2;
    final rightOffset = windowSize.width - leftOffset - contentWidth;

    final contentMediaQuery =
        leftOffset == 0 && rightOffset == 0 && contentWidth == windowSize.width
        ? windowMediaQuery
        : windowMediaQuery.copyWith(
            size: Size(contentWidth, windowSize.height),
            padding: _removeHorizontalInsets(
              windowMediaQuery.padding,
              leftOffset,
              rightOffset,
            ),
            viewPadding: _removeHorizontalInsets(
              windowMediaQuery.viewPadding,
              leftOffset,
              rightOffset,
            ),
            viewInsets: _removeHorizontalInsets(
              windowMediaQuery.viewInsets,
              leftOffset,
              rightOffset,
            ),
            displayFeatures: windowMediaQuery.displayFeatures
                .map(
                  (feature) => DisplayFeature(
                    bounds: feature.bounds.translate(-leftOffset, 0),
                    type: feature.type,
                    state: feature.state,
                  ),
                )
                .where(
                  (feature) =>
                      feature.bounds.right > 0 &&
                      feature.bounds.left < contentWidth,
                )
                .toList(),
          );

    return Directionality(
      textDirection: Directionality.maybeOf(context) ?? TextDirection.ltr,
      child: Overlay.wrap(
        child: _WindowInsetsScope(
          safeLeft: safeLeft,
          safeRight: safeRight,
          safeTop: safeTop,
          safeBottom: safeBottom,
          child: ColoredBox(
            color: backgroundColor ?? Theme.of(context).scaffoldBackgroundColor,
            child: SizedBox.expand(
              child: Stack(
                alignment: Alignment.topLeft,
                children: [
                  Positioned(
                    left: leftOffset,
                    top: 0,
                    bottom: 0,
                    width: contentWidth,
                    child: MediaQuery(data: contentMediaQuery, child: child),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  EdgeInsets _removeHorizontalInsets(
    EdgeInsets insets,
    double leftOffset,
    double rightOffset,
  ) {
    return EdgeInsets.fromLTRB(
      (insets.left - leftOffset).clamp(0, double.infinity).toDouble(),
      insets.top,
      (insets.right - rightOffset).clamp(0, double.infinity).toDouble(),
      insets.bottom,
    );
  }
}

class _WindowInsetsScope extends InheritedWidget {
  const _WindowInsetsScope({
    required this.safeLeft,
    required this.safeRight,
    required this.safeTop,
    required this.safeBottom,
    required super.child,
  });

  final double safeLeft;
  final double safeRight;
  final double safeTop;
  final double safeBottom;

  @override
  bool updateShouldNotify(_WindowInsetsScope oldWidget) =>
      safeLeft != oldWidget.safeLeft ||
      safeRight != oldWidget.safeRight ||
      safeTop != oldWidget.safeTop ||
      safeBottom != oldWidget.safeBottom;
}

class SideStripPortal extends StatefulWidget {
  const SideStripPortal({super.key, required this.side, required this.child});

  final VerticalControlsSide side;
  final Widget child;

  @override
  State<SideStripPortal> createState() => _SideStripPortalState();
}

class _SideStripPortalState extends State<SideStripPortal> {
  late final OverlayPortalController _controller;

  @override
  void initState() {
    super.initState();
    _controller = OverlayPortalController()..show();
  }

  @override
  Widget build(BuildContext context) {
    final side = widget.side;
    final child = widget.child;
    final stripWidth = AdaptiveLayout.sideStripWidth(context, side);
    final isCurrentRoute = ModalRoute.of(context)?.isCurrent ?? true;

    return OverlayPortal(
      controller: _controller,
      overlayLocation: OverlayChildLocation.rootOverlay,
      overlayChildBuilder: (context) {
        if (!isCurrentRoute || stripWidth < AdaptiveLayout.minSideStripWidth) {
          return const SizedBox.shrink();
        }

        final windowMediaQuery = MediaQuery.of(context);
        final isLeft = side == VerticalControlsSide.left;
        final stripMediaQuery = windowMediaQuery.copyWith(
          size: Size(stripWidth, windowMediaQuery.size.height),
          padding: EdgeInsets.fromLTRB(
            isLeft ? 0 : windowMediaQuery.padding.left,
            windowMediaQuery.padding.top,
            isLeft ? windowMediaQuery.padding.right : 0,
            windowMediaQuery.padding.bottom,
          ),
          viewPadding: EdgeInsets.fromLTRB(
            isLeft ? 0 : windowMediaQuery.viewPadding.left,
            windowMediaQuery.viewPadding.top,
            isLeft ? windowMediaQuery.viewPadding.right : 0,
            windowMediaQuery.viewPadding.bottom,
          ),
          viewInsets: EdgeInsets.fromLTRB(
            isLeft ? 0 : windowMediaQuery.viewInsets.left,
            windowMediaQuery.viewInsets.top,
            isLeft ? windowMediaQuery.viewInsets.right : 0,
            windowMediaQuery.viewInsets.bottom,
          ),
        );

        return Positioned(
          left: side == VerticalControlsSide.left ? 0 : null,
          right: side == VerticalControlsSide.right ? 0 : null,
          top: 0,
          bottom: 0,
          width: stripWidth,
          child: MediaQuery(
            data: stripMediaQuery,
            child: Align(alignment: Alignment.bottomCenter, child: child),
          ),
        );
      },
      child: const SizedBox.shrink(),
    );
  }
}
