import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:piggy_flutter/screens/home/bottom_bar_view.dart';
import 'package:piggy_flutter/screens/home/home_screen.dart';
import 'package:piggy_flutter/utils/adaptive_layout.dart';

class SideBarView extends StatefulWidget {
  const SideBarView({
    super.key,
    required this.side,
    required this.tabIconsList,
    required this.changeIndex,
    required this.addClick,
    this.addTooltip = 'Add new transaction',
    this.floating = false,
  });

  static const double width = 64;

  final VerticalControlsSide side;
  final List<TabIconData> tabIconsList;
  final ValueChanged<int> changeIndex;
  final VoidCallback addClick;
  final String addTooltip;
  final bool floating;

  @override
  State<SideBarView> createState() => _SideBarViewState();
}

class _SideBarViewState extends State<SideBarView>
    with TickerProviderStateMixin {
  late final AnimationController animationController;

  @override
  void initState() {
    super.initState();
    animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..forward();
  }

  @override
  void dispose() {
    animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: SideBarView.width,
      height: double.infinity,
      child: SafeArea(
        top: true,
        bottom: true,
        child: Padding(
          padding: EdgeInsets.only(top: widget.floating ? 80 : 0),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: SingleChildScrollView(
              child: SizedBox(
                width: SideBarView.width,
                child: Stack(
                  children: [
                    GlassContainer(
                      shape: LiquidRoundedSuperellipse(
                        borderRadius: widget.floating
                            ? SideBarView.width / 2
                            : 20,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Material(
                        color: Colors.transparent,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _tab(0),
                            _tab(1),
                            const SizedBox(
                              width: SideBarView.width,
                              height: SideBarView.width,
                            ),
                            _tab(2),
                            _tab(3),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      top: 8 + 56 * 2,
                      width: SideBarView.width,
                      height: SideBarView.width,
                      child: Center(
                        child: AddButton(
                          animationController: animationController,
                          onTap: widget.addClick,
                          tooltip: widget.addTooltip,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tab(int index) {
    final tabIconData = widget.tabIconsList[index];
    return SizedBox(
      width: SideBarView.width,
      height: 56,
      child: TabIcons(
        tabIconData: tabIconData,
        removeAllSelect: () {
          setRemoveAllSelection(tabIconData);
          widget.changeIndex(tabIconData.index);
        },
      ),
    );
  }

  void setRemoveAllSelection(TabIconData tabIconData) {
    if (!mounted) return;
    setState(() {
      for (final tab in widget.tabIconsList) {
        tab.isSelected = tab.index == tabIconData.index;
      }
    });
  }
}
