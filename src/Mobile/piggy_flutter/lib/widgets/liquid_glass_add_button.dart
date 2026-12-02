import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

class LiquidGlassAddButton extends StatelessWidget {
  const LiquidGlassAddButton({
    super.key,
    required this.tooltip,
    required this.onPressed,
  });

  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GlassIconButton(
        icon: const Icon(CupertinoIcons.add),
        iconSize: 28,
        onPressed: onPressed,
        semanticLabel: tooltip,
        size: 56,
        useOwnLayer: true,
      ),
    );
  }
}
