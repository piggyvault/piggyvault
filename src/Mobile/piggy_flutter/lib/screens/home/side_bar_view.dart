import 'package:flutter/material.dart';
import 'package:piggy_flutter/screens/home/bottom_bar_view.dart';
import 'package:piggy_flutter/screens/home/home_screen.dart';
import 'package:piggy_flutter/theme/piggy_app_theme.dart';
import 'package:piggy_flutter/utils/adaptive_layout.dart';

class SideBarView extends StatefulWidget {
  const SideBarView({
    super.key,
    required this.side,
    required this.tabIconsList,
    required this.changeIndex,
    required this.addClick,
    this.floating = false,
  });

  static const double width = 64;

  final VerticalControlsSide side;
  final List<TabIconData> tabIconsList;
  final ValueChanged<int> changeIndex;
  final VoidCallback addClick;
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
    final borderRadius = widget.floating
        ? BorderRadius.circular(SideBarView.width / 2)
        : widget.side == VerticalControlsSide.left
        ? const BorderRadius.horizontal(right: Radius.circular(20))
        : const BorderRadius.horizontal(left: Radius.circular(20));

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
              child: Material(
                color: PiggyAppTheme.white,
                elevation: 8,
                shape: RoundedRectangleBorder(borderRadius: borderRadius),
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _tab(0),
                      _tab(1),
                      SizedBox(
                        width: SideBarView.width,
                        height: SideBarView.width,
                        child: Center(
                          child: AddButton(
                            animationController: animationController,
                            onTap: widget.addClick,
                          ),
                        ),
                      ),
                      _tab(2),
                      _tab(3),
                    ],
                  ),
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
