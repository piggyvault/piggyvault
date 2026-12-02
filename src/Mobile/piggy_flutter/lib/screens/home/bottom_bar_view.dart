import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_font_icons/flutter_font_icons.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:piggy_flutter/theme/piggy_app_theme.dart';

import 'home_screen.dart';

class BottomBarView extends StatefulWidget {
  const BottomBarView({
    Key? key,
    this.tabIconsList,
    this.changeIndex,
    this.addClick,
    this.addTooltip = 'Add new transaction',
  }) : super(key: key);

  final Function(int index)? changeIndex;
  final Function? addClick;
  final List<TabIconData>? tabIconsList;
  final String addTooltip;
  @override
  _BottomBarViewState createState() => _BottomBarViewState();
}

class _BottomBarViewState extends State<BottomBarView>
    with TickerProviderStateMixin {
  late AnimationController animationController;

  @override
  void initState() {
    animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    animationController.forward();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);

    return Padding(
      padding: EdgeInsets.only(left: padding.left, right: padding.right),
      child: Stack(
        alignment: AlignmentDirectional.bottomCenter,
        children: <Widget>[
          GlassContainer(
            shape: const LiquidRoundedSuperellipse(borderRadius: 32),
            child: Material(
              color: Colors.transparent,
              child: Column(
                children: <Widget>[
                  SizedBox(
                    height: 62,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 8, right: 8, top: 4),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: TabIcons(
                              tabIconData: widget.tabIconsList![0],
                              removeAllSelect: () {
                                setRemoveAllSelection(widget.tabIconsList![0]);
                                widget.changeIndex!(0);
                              },
                            ),
                          ),
                          Expanded(
                            child: TabIcons(
                              tabIconData: widget.tabIconsList![1],
                              removeAllSelect: () {
                                setRemoveAllSelection(widget.tabIconsList![1]);
                                widget.changeIndex!(1);
                              },
                            ),
                          ),
                          const SizedBox(width: 64),
                          Expanded(
                            child: TabIcons(
                              tabIconData: widget.tabIconsList![2],
                              removeAllSelect: () {
                                setRemoveAllSelection(widget.tabIconsList![2]);
                                widget.changeIndex!(2);
                              },
                            ),
                          ),
                          Expanded(
                            child: TabIcons(
                              tabIconData: widget.tabIconsList![3],
                              removeAllSelect: () {
                                setRemoveAllSelection(widget.tabIconsList![3]);
                                widget.changeIndex!(3);
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: padding.bottom),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.only(bottom: padding.bottom),
            child: SizedBox(
              width: 38 * 2.0,
              height: 38 + 62.0,
              child: Container(
                alignment: Alignment.topCenter,
                color: Colors.transparent,
                child: SizedBox(
                  width: 38 * 2.0,
                  height: 38 * 2.0,
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: AddButton(
                      animationController: animationController,
                      onTap: () => widget.addClick!(),
                      tooltip: widget.addTooltip,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void setRemoveAllSelection(TabIconData tabIconData) {
    if (!mounted) return;
    setState(() {
      widget.tabIconsList!.forEach((TabIconData tab) {
        tab.isSelected = false;
        if (tabIconData.index == tab.index) {
          tab.isSelected = true;
        }
      });
    });
  }
}

class AddButton extends StatelessWidget {
  const AddButton({
    super.key,
    required this.animationController,
    required this.onTap,
    this.tooltip = 'Add new transaction',
  });

  final AnimationController animationController;
  final VoidCallback onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 60,
      child: ScaleTransition(
        alignment: Alignment.center,
        scale: Tween<double>(begin: 0.0, end: 1.0).animate(
          CurvedAnimation(
            parent: animationController,
            curve: Curves.fastOutSlowIn,
          ),
        ),
        child: Tooltip(
          message: tooltip,
          child: GlassIconButton(
            icon: const Icon(CupertinoIcons.add),
            iconSize: 32,
            onPressed: onTap,
            semanticLabel: tooltip,
            size: 60,
            useOwnLayer: true,
          ),
        ),
      ),
    );
  }
}

class TabIcons extends StatefulWidget {
  const TabIcons({Key? key, this.tabIconData, this.removeAllSelect})
    : super(key: key);

  final TabIconData? tabIconData;
  final Function? removeAllSelect;
  @override
  _TabIconsState createState() => _TabIconsState();
}

class _TabIconsState extends State<TabIcons> with TickerProviderStateMixin {
  @override
  void initState() {
    widget.tabIconData!.animationController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 400),
        )..addStatusListener((AnimationStatus status) {
          if (status == AnimationStatus.completed) {
            if (!mounted) {
              return;
            }
            widget.removeAllSelect!();
            widget.tabIconData!.animationController!.reverse();
          }
        });
    super.initState();
  }

  void setAnimation() {
    widget.tabIconData!.animationController!.forward();
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: Center(
        child: Tooltip(
          message: widget.tabIconData!.label,
          child: Semantics(
            label: widget.tabIconData!.label,
            button: true,
            selected: widget.tabIconData!.isSelected,
            child: InkWell(
              splashColor: Colors.transparent,
              focusColor: Colors.transparent,
              highlightColor: Colors.transparent,
              hoverColor: Colors.transparent,
              onTap: () {
                if (!widget.tabIconData!.isSelected) {
                  setAnimation();
                }
              },
              child: IgnorePointer(
                child: Stack(
                  alignment: AlignmentDirectional.center,
                  children: <Widget>[
                    ScaleTransition(
                      alignment: Alignment.center,
                      scale: Tween<double>(begin: 0.88, end: 1.0).animate(
                        CurvedAnimation(
                          parent: widget.tabIconData!.animationController!,
                          curve: const Interval(
                            0.1,
                            1.0,
                            curve: Curves.fastOutSlowIn,
                          ),
                        ),
                      ),
                      child: IconToggle(
                        selectedColor: PiggyAppTheme.nearlyDarkBlue,
                        selectedIcon: widget.tabIconData!.iconData!,
                        unselectedIcon: widget.tabIconData!.iconData!,
                        selected: widget.tabIconData!.isSelected,
                      ),
                    ),
                    Positioned(
                      top: 4,
                      left: 6,
                      right: 0,
                      child: ScaleTransition(
                        alignment: Alignment.center,
                        scale: Tween<double>(begin: 0.0, end: 1.0).animate(
                          CurvedAnimation(
                            parent: widget.tabIconData!.animationController!,
                            curve: const Interval(
                              0.2,
                              1.0,
                              curve: Curves.fastOutSlowIn,
                            ),
                          ),
                        ),
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: PiggyAppTheme.nearlyDarkBlue,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 0,
                      left: 6,
                      bottom: 8,
                      child: ScaleTransition(
                        alignment: Alignment.center,
                        scale: Tween<double>(begin: 0.0, end: 1.0).animate(
                          CurvedAnimation(
                            parent: widget.tabIconData!.animationController!,
                            curve: const Interval(
                              0.5,
                              0.8,
                              curve: Curves.fastOutSlowIn,
                            ),
                          ),
                        ),
                        child: Container(
                          width: 4,
                          height: 4,
                          decoration: const BoxDecoration(
                            color: PiggyAppTheme.nearlyDarkBlue,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 6,
                      right: 8,
                      bottom: 0,
                      child: ScaleTransition(
                        alignment: Alignment.center,
                        scale: Tween<double>(begin: 0.0, end: 1.0).animate(
                          CurvedAnimation(
                            parent: widget.tabIconData!.animationController!,
                            curve: const Interval(
                              0.5,
                              0.6,
                              curve: Curves.fastOutSlowIn,
                            ),
                          ),
                        ),
                        child: Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: PiggyAppTheme.nearlyDarkBlue,
                            shape: BoxShape.circle,
                          ),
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
}
