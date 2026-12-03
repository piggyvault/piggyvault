import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:piggy_flutter/app/router.dart';
import 'package:piggy_flutter/app/routes.dart';
import 'package:piggy_flutter/models/models.dart';

/// Registers [onPayload] to receive notification `additionalData` on click.
typedef NotificationListenerRegistrar = void Function(
  void Function(Map<String, dynamic>? payload) onPayload,
);

/// Reads text shared into the app, or null when there is none.
typedef SharedTextReader = Future<String?> Function();

/// Routes OneSignal notification clicks and Android share intents through
/// the app router.
///
/// [attach] is called once the user is authenticated and is idempotent.
class DeepLinks {
  DeepLinks({
    NotificationListenerRegistrar? registerNotificationListener,
    SharedTextReader? readSharedText,
  }) : _registerNotificationListener =
           registerNotificationListener ?? _registerOneSignalClickListener,
       _readSharedText = readSharedText ?? _readPlatformSharedText;

  static const MethodChannel sharedDataChannel = MethodChannel(
    'app.channel.shared.data',
  );

  final NotificationListenerRegistrar _registerNotificationListener;
  final SharedTextReader _readSharedText;

  GoRouter? _router;

  bool get isAttached => _router != null;

  /// Starts listening for notification clicks and consumes any pending share
  /// intent. Subsequent calls are no-ops.
  Future<void> attach(GoRouter router) async {
    if (_router != null) {
      return;
    }
    _router = router;
    _registerNotificationListener(openNotification);

    final String? sharedText;
    try {
      sharedText = await _readSharedText();
    } on MissingPluginException {
      return;
    }
    if (sharedText != null) {
      openSharedText(sharedText);
    }
  }

  /// Opens the transaction referenced by a notification payload at
  /// `/transactions/:id`.
  ///
  /// The route resolves the transaction by id from loaded state; the
  /// payload's fields are only a [TransactionFallback] for when it isn't
  /// loaded locally (there is no fetch-by-id API yet).
  void openNotification(Map<String, dynamic>? payload) {
    final GoRouter? router = _router;
    if (router == null || payload == null) {
      return;
    }

    try {
      final Transaction transaction = transactionFromNotification(payload);
      final String? id = transaction.id;
      if (id == null || id.isEmpty) {
        return;
      }
      unawaited(
        router.push(
          Routes.transactionDetail(id),
          extra: TransactionFallback(transaction),
        ),
      );
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  /// Opens a new transaction form prefilled with [text] as its description.
  void openSharedText(String text) {
    final GoRouter? router = _router;
    if (router == null) {
      return;
    }
    unawaited(router.push(Routes.newTransactionWith(description: text)));
  }

  static Transaction transactionFromNotification(Map<String, dynamic> data) {
    final Object? amount = data['Amount'];
    return Transaction(
      id: data['TransactionId']?.toString(),
      transactionTime: data['TransactionTime'],
      description: data['Description'],
      amount: amount is num ? amount.toDouble() : double.tryParse('$amount'),
      categoryName: data['CategoryName'],
      creatorUserName: data['CreatorUserName'],
      accountName: data['AccountName'],
    );
  }

  static void _registerOneSignalClickListener(
    void Function(Map<String, dynamic>? payload) onPayload,
  ) {
    try {
      OneSignal.Notifications.addClickListener(
        (OSNotificationClickEvent event) =>
            onPayload(event.notification.additionalData),
      );
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  static Future<String?> _readPlatformSharedText() =>
      sharedDataChannel.invokeMethod<String>('getSharedText');
}
