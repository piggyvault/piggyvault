import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/utils/adaptive_layout.dart';

/// Places a screen's primary [action] (e.g. an add button) on the side strip
/// when the window has a wide enough vertical inset, otherwise hands it to
/// [builder] to use as the floating action button.
class AdaptivePrimaryAction extends StatelessWidget {
  const AdaptivePrimaryAction({
    super.key,
    required this.action,
    required this.builder,
  });

  final Widget? action;
  final Widget Function(BuildContext context, Widget? floatingActionButton)
  builder;

  @override
  Widget build(BuildContext context) {
    final VerticalControlsSide? controlsSide =
        AdaptiveLayout.verticalControlsSide(context);
    final bool useSideStrip =
        action != null &&
        controlsSide != null &&
        AdaptiveLayout.sideStripWidth(context, controlsSide) >=
            AdaptiveLayout.minSideStripWidth;

    final Widget body = builder(context, useSideStrip ? null : action);
    if (!useSideStrip) {
      return body;
    }
    return Stack(
      children: <Widget>[
        Positioned.fill(child: body),
        SideStripPortal(
          side: controlsSide,
          child: SizedBox(
            width: AdaptiveLayout.minSideStripWidth,
            height: double.infinity,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.only(top: 80),
                child: Align(alignment: Alignment.bottomCenter, child: action),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
