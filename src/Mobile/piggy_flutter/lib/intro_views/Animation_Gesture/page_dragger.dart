import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/intro_views/Constants/constants.dart';
import 'package:piggy_flutter/intro_views/Models/slide_update_model.dart';

/// This class is used to get user gesture and work according to it.

class PageDragger extends StatefulWidget {
  //These bool variables are used to check whether user can drag left or right or none.
  final bool? canDragLeftToRight;
  final bool? canDragRightToLeft;
  final double fullTransitionPX;
  //Stream controller
  final StreamController<SlideUpdate>? slideUpdateStream;

  //Constructor
  const PageDragger({
    super.key,
    this.canDragLeftToRight,
    this.canDragRightToLeft,
    this.slideUpdateStream,
    this.fullTransitionPX = FULL_TARNSITION_PX,
  });

  @override
  _PageDraggerState createState() => _PageDraggerState();
}

class _PageDraggerState extends State<PageDragger> {
  //Variables
  Offset? dragStart;
  SlideDirection? slideDirection;
  double slidePercent = 0.0;

  // This methods executes when user starts dragging.
  void onDragStart(DragStartDetails details) {
    dragStart = details.globalPosition;
  }

  // This methods executes while user is dragging.
  void onDragUpdate(DragUpdateDetails details) {
    if (dragStart != null) {
      //Getting new position details
      final newPosition = details.globalPosition;
      //Change in position in x
      final dx = dragStart!.dx - newPosition.dx;

      //predicting slide direction
      if (dx > 0.0 && widget.canDragRightToLeft!) {
        slideDirection = SlideDirection.rightToLeft;
      } else if (dx < 0.0 && widget.canDragLeftToRight!) {
        slideDirection = SlideDirection.leftToRight;
      } else {
        slideDirection = SlideDirection.none;
      }

      //predicting slide percent
      if (slideDirection != SlideDirection.none) {
        //clamp method is used to clamp the value of slidePercent from 0.0 to 1.0, after 1.0 it set to 1.0
        slidePercent = (dx / widget.fullTransitionPX).abs().clamp(0.0, 1.0);
      } else {
        slidePercent = 0.0;
      }

      // Adding to slideUpdateStream
      widget.slideUpdateStream!.add(
        SlideUpdate(slideDirection, slidePercent, UpdateType.dragging),
      );
    }
  }

  // This method executes when user ends dragging.
  void onDragEnd(DragEndDetails details) {
    // Adding to slideUpdateStream
    widget.slideUpdateStream!.add(
      SlideUpdate(SlideDirection.none, slidePercent, UpdateType.doneDragging),
    );

    //Making dragStart to null for the reallocation
    dragStart = null;
  }

  @override
  Widget build(BuildContext context) {
    //Gesture Detector for horizontal drag
    return GestureDetector(
      onHorizontalDragStart: onDragStart,
      onHorizontalDragUpdate: onDragUpdate,
      onHorizontalDragEnd: onDragEnd,
    );
  }
}
