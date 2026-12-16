import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/order_model.dart';
import 'local_cache_service.dart';
import 'market_repository.dart';

const String kOrderNotificationChannelId = 'palengkego_orders';
const String kOrderNotificationChannelName = 'Order Updates';
const String kOrderNotificationChannelDescription =
    'Notifications for order packing, pickup readiness, and COD delivery updates.';

/// Handles background FCM messages when the app is terminated or backgrounded.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp();
  }
}

/// Abstraction for rendering device notifications so unit/widget tests do not
/// depend on platform notification channels.
abstract interface class NotificationDisplay {
  Future<void> initialize();

  Future<void> show({
    required int id,
    required String title,
    required String body,
    String? payload,
  });
}

/// Abstraction for FCM permission, token registration, and foreground messages.
abstract interface class PushTokenGateway {
  Future<void> initialize({
    required void Function(String title, String body, String? payload)
    onForegroundMessage,
  });

  Future<void> syncTokenForUser(String uid);
}

class LocalNotificationDisplay implements NotificationDisplay {
  LocalNotificationDisplay({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  @override
  Future<void> initialize() async {
    if (_initialized || kIsWeb) return;

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinSettings = DarwinInitializationSettings();
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
    );

    await _plugin.initialize(settings: initSettings);

    final androidImpl = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidImpl != null) {
      await androidImpl.createNotificationChannel(
        const AndroidNotificationChannel(
          kOrderNotificationChannelId,
          kOrderNotificationChannelName,
          description: kOrderNotificationChannelDescription,
          importance: Importance.high,
        ),
      );
      await androidImpl.requestNotificationsPermission();
    }

    _initialized = true;
  }

  @override
  Future<void> show({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    if (kIsWeb) return;
    if (!_initialized) {
      await initialize();
    }

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        kOrderNotificationChannelId,
        kOrderNotificationChannelName,
        channelDescription: kOrderNotificationChannelDescription,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );

    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: details,
      payload: payload,
    );
  }
}

class FirebasePushTokenGateway implements PushTokenGateway {
  FirebasePushTokenGateway({
    FirebaseMessaging? messaging,
    FirebaseFirestore? firestore,
  }) : _messagingOverride = messaging,
       _firestoreOverride = firestore;

  final FirebaseMessaging? _messagingOverride;
  final FirebaseFirestore? _firestoreOverride;

  StreamSubscription<String>? _registeredSubscription;
  StreamSubscription<RemoteMessage>? _foregroundMessageSubscription;
  String? _currentUid;
  String? _latestToken;
  bool _initialized = false;

  FirebaseMessaging get _messaging =>
      _messagingOverride ?? FirebaseMessaging.instance;
  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  @override
  Future<void> initialize({
    required void Function(String title, String body, String? payload)
    onForegroundMessage,
  }) async {
    if (_initialized || Firebase.apps.isEmpty) return;

    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    await _messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    _foregroundMessageSubscription = FirebaseMessaging.onMessage.listen((
      message,
    ) {
      final title =
          message.notification?.title ??
          (message.data['title'] as String?) ??
          'PalengkeGo Update';
      final body =
          message.notification?.body ?? (message.data['body'] as String?) ?? '';
      if (body.isNotEmpty) {
        onForegroundMessage(title, body, message.data['orderId'] as String?);
      }
    });

    _registeredSubscription = _messaging.onRegistered.listen((token) {
      _latestToken = token;
      final uid = _currentUid;
      if (uid != null && uid.isNotEmpty) {
        unawaited(_persistToken(uid, token));
      }
    });

    await _messaging.register();
    _initialized = true;
  }

  @override
  Future<void> syncTokenForUser(String uid) async {
    if (Firebase.apps.isEmpty || uid.isEmpty) return;
    _currentUid = uid;
    await _messaging.register();
    final token = _latestToken;
    if (token != null && token.isNotEmpty) {
      await _persistToken(uid, token);
    }
  }

  Future<void> _persistToken(String uid, String token) async {
    try {
      await _firestore.collection('users').doc(uid).update({
        'fcmToken': token,
        'fcmTokenUpdatedAt': DateTime.now().toIso8601String(),
      });
    } on FirebaseException {
      // Ignore if the user profile is not yet provisioned or offline.
    }
  }

  Future<void> dispose() async {
    await _registeredSubscription?.cancel();
    await _foregroundMessageSubscription?.cancel();
  }
}

class NoopNotificationDisplay implements NotificationDisplay {
  @override
  Future<void> initialize() async {}

  @override
  Future<void> show({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {}
}

/// Coordinates FCM token sync, foreground push messages, and real-time
/// Firestore order status notifications for buyers and vendors.
class OrderNotificationCoordinator {
  OrderNotificationCoordinator({
    required this._repository,
    required this._cacheService,
    NotificationDisplay? display,
    this._pushTokenGateway,
    this.scaffoldMessengerKey,
    this.onBuyerOrderUpdated,
  }) : _display = display ?? NoopNotificationDisplay();

  final MarketRepository _repository;
  final LocalCacheService _cacheService;
  final NotificationDisplay _display;
  final PushTokenGateway? _pushTokenGateway;
  final GlobalKey<ScaffoldMessengerState>? scaffoldMessengerKey;
  final Future<void> Function(OrderModel order)? onBuyerOrderUpdated;

  static OrderNotificationCoordinator? maybeOf(BuildContext context) {
    try {
      return Provider.of<OrderNotificationCoordinator>(
        context,
        listen: false,
      );
    } on ProviderNotFoundException {
      return null;
    }
  }

  StreamSubscription<List<OrderModel>>? _buyerSubscription;
  StreamSubscription<List<OrderModel>>? _vendorSubscription;
  String? _activeBuyerId;
  String? _activeVendorStallId;
  bool _gatewayInitialized = false;

  Future<void> _ensureInitialized() async {
    try {
      await _display.initialize();
    } catch (_) {
      // Platform notification setup may be unavailable in tests/unsupported hosts.
    }
    if (!_gatewayInitialized && _pushTokenGateway != null) {
      _gatewayInitialized = true;
      try {
        await _pushTokenGateway.initialize(
          onForegroundMessage: (title, body, payload) {
            unawaited(
              _deliverNotification(
                id: (payload ?? title).hashCode,
                title: title,
                body: body,
                payload: payload,
              ),
            );
          },
        );
      } catch (_) {
        // Ignore FCM setup errors on unsupported/test environments.
      }
    }
  }

  Future<void> startForBuyer(String buyerId) async {
    if (buyerId.isEmpty) return;
    if (_activeBuyerId == buyerId && _buyerSubscription != null) return;

    await stop();
    _activeBuyerId = buyerId;
    await _ensureInitialized();
    try {
      await _pushTokenGateway?.syncTokenForUser(buyerId);
    } catch (_) {}

    final knownStatuses = await _cacheService.loadKnownOrderStatuses(buyerId);
    var isInitialSnapshot = true;

    _buyerSubscription = _repository.watchOrdersForBuyer(buyerId).listen(
      (orders) async {
        var didChange = false;
        for (final order in orders) {
          final previousStatus = knownStatuses[order.id];
          if (previousStatus == null) {
            knownStatuses[order.id] = order.status.name;
            didChange = true;
            if (!isInitialSnapshot && order.status != OrderStatus.pending) {
              await _notifyBuyerOrderStatus(order);
            }
          } else if (previousStatus != order.status.name) {
            knownStatuses[order.id] = order.status.name;
            didChange = true;
            await onBuyerOrderUpdated?.call(order);
            if (order.status != OrderStatus.pending) {
              await _notifyBuyerOrderStatus(order);
            }
          }
        }
        isInitialSnapshot = false;
        if (didChange) {
          await _cacheService.saveKnownOrderStatuses(buyerId, knownStatuses);
        }
      },
      onError: (_) {},
    );
  }

  Future<void> startForVendor({
    required String userId,
    required String stallId,
  }) async {
    if (stallId.isEmpty) return;
    if (_activeVendorStallId == stallId && _vendorSubscription != null) return;

    await stop();
    _activeVendorStallId = stallId;
    await _ensureInitialized();
    try {
      if (userId.isNotEmpty) {
        await _pushTokenGateway?.syncTokenForUser(userId);
      }
    } catch (_) {}

    final knownOrderIds = <String>{};
    var isInitialSnapshot = true;

    _vendorSubscription = _repository.watchOrdersForStall(stallId).listen(
      (orders) async {
        for (final order in orders) {
          final isNew = knownOrderIds.add(order.id);
          if (isNew && !isInitialSnapshot) {
            final (title, body) = buildVendorNewOrderMessage(order);
            await _deliverNotification(
              id: order.id.hashCode,
              title: title,
              body: body,
              payload: order.id,
            );
          }
        }
        isInitialSnapshot = false;
      },
      onError: (_) {},
    );
  }

  Future<void> stop() async {
    await _buyerSubscription?.cancel();
    _buyerSubscription = null;
    await _vendorSubscription?.cancel();
    _vendorSubscription = null;
    _activeBuyerId = null;
    _activeVendorStallId = null;
  }

  Future<void> _notifyBuyerOrderStatus(OrderModel order) async {
    final (title, body) = buildBuyerStatusMessage(order);
    await _deliverNotification(
      id: '${order.id}:${order.status.name}'.hashCode,
      title: title,
      body: body,
      payload: order.id,
    );
  }

  static (String, String) buildVendorNewOrderMessage(OrderModel order) {
    final itemCount = order.items.length;
    final itemLabel = itemCount == 1 ? '1 item' : '$itemCount items';
    final fulfillment = order.isCashOnDelivery
        ? 'Cash on Delivery'
        : (order.pickupTimeLabel.isNotEmpty ? order.pickupTimeLabel : 'Pickup');
    return (
      order.isCashOnDelivery
          ? 'New COD order from ${order.buyerName}'
          : 'New order from ${order.buyerName}',
      '$itemLabel • ₱${order.totalAmount.toStringAsFixed(2)} • $fulfillment',
    );
  }

  static (String, String) buildBuyerStatusMessage(OrderModel order) {
    switch (order.status) {
      case OrderStatus.pending:
        return (
          'Order received',
          '${order.stallName} received your order.',
        );
      case OrderStatus.packing:
        return (
          'Packing your order',
          '${order.stallName} is preparing your items.',
        );
      case OrderStatus.readyForPickup:
        final slotSuffix = order.pickupTimeLabel.isNotEmpty
            ? ' (${order.pickupTimeLabel})'
            : '';
        return (
          'Ready for pickup!',
          'Your order from ${order.stallName} is ready at the stall$slotSuffix.',
        );
      case OrderStatus.outForDelivery:
        final addressSuffix =
            order.deliveryAddress != null && order.deliveryAddress!.isNotEmpty
            ? ' to ${order.deliveryAddress}'
            : '';
        return (
          'Out for delivery!',
          'Your COD order from ${order.stallName} is on the way$addressSuffix.',
        );
      case OrderStatus.completed:
        return (
          'Order completed',
          order.isCashOnDelivery
              ? 'Your COD order from ${order.stallName} has been delivered.'
              : 'Your order from ${order.stallName} has been picked up.',
        );
    }
  }

  Future<void> _deliverNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    try {
      await _display.show(id: id, title: title, body: body, payload: payload);
    } catch (_) {}

    final messenger = scaffoldMessengerKey?.currentState;
    if (messenger != null) {
      messenger.showSnackBar(
        SnackBar(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(body),
            ],
          ),
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }
}
