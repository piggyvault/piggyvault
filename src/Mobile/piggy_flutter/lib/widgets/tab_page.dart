import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/utils/adaptive_layout.dart';

/// Completes once [stream] emits a state accepted by [isSettled], or after
/// [timeout]; used to end pull-to-refresh when a bloc finishes reloading.
Future<void> waitForState<S>(
  Stream<S> stream,
  bool Function(S state) isSettled, {
  Duration timeout = const Duration(seconds: 30),
}) async {
  try {
    await stream.firstWhere(isSettled).timeout(timeout);
  } catch (_) {
    // The bloc closed or never settled; stop the refresh indicator anyway.
  }
}

/// Keeps the end of a tab's scroll view clear of the shell's bottom bar.
class TabBottomSpacer extends StatelessWidget {
  const TabBottomSpacer({super.key});

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: SizedBox(height: BottomBarInset.of(context)),
    );
  }
}
