import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/design_system/design_system.dart';
import 'package:piggy_flutter/utils/adaptive_layout.dart';

/// Vertical navigation used when the window reserves a vertical control strip.
///
/// Wraps a [PiggyNavRail] in the safe area, aligned to the bottom of the
/// strip. [floating] rails (hosted in a `SideStripPortal`) use pill ends and
/// leave room at the top for the window controls.
class SideBarView extends StatelessWidget {
  const SideBarView({
    super.key,
    required this.side,
    required this.destinations,
    required this.selectedIndex,
    required this.changeIndex,
    required this.addClick,
    this.addTooltip = 'Add new transaction',
    this.floating = false,
  });

  static const double width = PiggyNavRail.width;

  final VerticalControlsSide side;
  final List<PiggyNavDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> changeIndex;
  final VoidCallback addClick;
  final String addTooltip;
  final bool floating;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: double.infinity,
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.only(top: floating ? 80 : 0),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: SingleChildScrollView(
              child: PiggyNavRail(
                destinations: destinations,
                selectedIndex: selectedIndex,
                onDestinationSelected: changeIndex,
                addTooltip: addTooltip,
                onAddPressed: addClick,
                pill: floating,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
