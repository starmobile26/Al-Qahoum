import 'dart:async';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
    if (message.notification != null) return;

    final title = message.data['title']?.toString() ?? '';
    final body = message.data['body']?.toString() ?? '';

    if (title.trim().isNotEmpty || body.trim().isNotEmpty) {
      final localPlugin = FlutterLocalNotificationsPlugin();
      const androidSettings =
          AndroidInitializationSettings('@drawable/ic_notification');
      await localPlugin
          .initialize(const InitializationSettings(android: androidSettings));

      final tag = message.data['tag']?.toString() ?? 'alqahoum_broadcast';
      final rawTransId = message.data['transid']?.toString() ?? '';
      final id = int.tryParse(rawTransId) ??
          (1000 + (DateTime.now().millisecondsSinceEpoch % 9000));

      final androidDetails = AndroidNotificationDetails(
        'wefaq_notifications_channel',
        'إشعارات وفاق موبايل',
        channelDescription: 'إشعارات العمليات والتنبيهات الأمنية',
        importance: Importance.max,
        priority: Priority.max,
        playSound: true,
        enableVibration: true,
        icon: '@drawable/ic_notification',
        largeIcon: const DrawableResourceAndroidBitmap('@drawable/ghoom'),
        tag: tag,
      );
      await localPlugin.show(
        id,
        title,
        body,
        NotificationDetails(android: androidDetails),
      );
    }
  } catch (_) {}
}

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifPlugin =
      FlutterLocalNotificationsPlugin();

  bool _isLocalNotifInitialized = false;
  bool _isFcmInitialized = false;
  String? _fcmToken;
  String? get fcmToken => _fcmToken;

  String? _lastBroadcastId;
  StreamSubscription? _broadcastSub;

  Future<void> initAll() async {
    await initLocalNotifications();
    await initFCM();
    startBroadcastListener();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null && uid.isNotEmpty) {
      unawaited(migrateLegacyPersonalNotifications(uid));
    }
  }

  Future<void> migrateLegacyPersonalNotifications(String uid) async {
    if (uid.isEmpty) return;

    try {
      final legacyRef =
          _firestore.collection('users').doc(uid).collection('notifications');
      final snapshot = await legacyRef.get();
      final targetRef = legacyRef.doc(uid);
      final targetSnap = await targetRef.get();

      final merged = <Map<String, dynamic>>[];
      final legacyDocs = <DocumentSnapshot<Map<String, dynamic>>>[];

      if (targetSnap.exists) {
        final raw = targetSnap.data()?['notifications'] as List? ?? [];
        for (final item in raw) {
          if (item is Map) {
            merged.add(Map<String, dynamic>.from(item));
          }
        }
      }

      for (final doc in snapshot.docs) {
        if (doc.id == uid) continue;
        legacyDocs.add(doc);
        final data = doc.data();
        String legacyCreatedAt;
        final createdAt = data['createdAt'];
        if (createdAt is Timestamp) {
          legacyCreatedAt = createdAt.toDate().toIso8601String();
        } else if (createdAt is DateTime) {
          legacyCreatedAt = createdAt.toIso8601String();
        } else {
          legacyCreatedAt =
              createdAt?.toString() ?? DateTime.now().toIso8601String();
        }
        merged.add({
          'id': data['id']?.toString() ?? 'n_${doc.id}',
          'title': data['title']?.toString() ?? 'إشعار',
          'body': data['body']?.toString() ?? '',
          'type': data['type']?.toString() ?? 'info',
          'isRead': data['isRead'] == true,
          'createdAt': legacyCreatedAt,
          if (data['data'] is Map)
            'data': Map<String, dynamic>.from(data['data'] as Map),
        });
      }

      if (merged.isEmpty) return;

      merged.sort((a, b) {
        final da = DateTime.tryParse(a['createdAt'].toString()) ??
            DateTime.fromMillisecondsSinceEpoch(0);
        final db = DateTime.tryParse(b['createdAt'].toString()) ??
            DateTime.fromMillisecondsSinceEpoch(0);
        return db.compareTo(da);
      });

      final seen = <String>{};
      final deduplicated = <Map<String, dynamic>>[];
      for (final item in merged) {
        final key = '${item['title']}|${item['body']}|${item['createdAt']}';
        if (seen.add(key)) deduplicated.add(item);
      }
      if (deduplicated.length > 35) {
        deduplicated.removeRange(35, deduplicated.length);
      }

      final unreadCount =
          deduplicated.where((item) => item['isRead'] != true).length;
      await targetRef.set({
        'userId': uid,
        'notifications': deduplicated,
        'unreadCount': unreadCount,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      final batch = _firestore.batch();
      for (final doc in legacyDocs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    } catch (e) {
      debugPrint('Error migrating legacy personal notifications: $e');
    }
  }

  void startBroadcastListener() {
    _broadcastSub?.cancel();
    _broadcastSub = _firestore
        .collection('app_notifications')
        .doc('broadcast')
        .snapshots()
        .listen((snapshot) {
      if (!snapshot.exists) return;
      final data = snapshot.data();
      if (data == null) return;

      final title = data['title']?.toString() ?? '';
      final body = data['body']?.toString() ?? '';
      final id = data['id']?.toString() ??
          data['updatedAt']?.toString() ??
          data['createdAt']?.toString() ??
          '${title}_$body';

      if (title.trim().isEmpty || body.trim().isEmpty) return;

      if (_lastBroadcastId == null) {
        _lastBroadcastId = id;
        return;
      }

      if (_lastBroadcastId != id) {
        _lastBroadcastId = id;
        unawaited(showSystemNotification(
          title: title,
          body: body,
        ));
      }
    }, onError: (e) {
      debugPrint('Error in broadcast listener: $e');
    });
  }

  Future<void> initLocalNotifications() async {
    if (_isLocalNotifInitialized) return;
    try {
      const androidSettings =
          AndroidInitializationSettings('@drawable/ic_notification');
      const initSettings = InitializationSettings(android: androidSettings);
      await _localNotifPlugin.initialize(initSettings);

      if (Platform.isAndroid) {
        final androidPlugin =
            _localNotifPlugin.resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();
        if (androidPlugin != null) {
          const channel = AndroidNotificationChannel(
            'wefaq_notifications_channel',
            'إشعارات وفاق موبايل',
            description: 'إشعارات العمليات والتنبيهات الأمنية',
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
            showBadge: true,
          );
          await androidPlugin.createNotificationChannel(channel);
        }
      }

      _isLocalNotifInitialized = true;
    } catch (e) {
      debugPrint('Error init local notifications: $e');
    }
  }

  Future<void> initFCM() async {
    if (_isFcmInitialized) return;
    try {
      final settings = await _fcm.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );
      debugPrint('FCM authorization status: ${settings.authorizationStatus}');

      await _fcm.subscribeToTopic('all_users');
      await _fcm.subscribeToTopic('broadcast');

      _fcmToken = await _fcm.getToken();
      debugPrint('FCM Token: $_fcmToken');

      _fcm.onTokenRefresh.listen((newToken) {
        _fcmToken = newToken;
      });

      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        final notif = message.notification;
        if (notif != null) {
          final tag = message.data['tag']?.toString() ?? 'alqahoum_broadcast';
          final rawTransId = message.data['transid']?.toString() ?? '';
          final notifId = int.tryParse(rawTransId) ??
              (1000 + (DateTime.now().millisecondsSinceEpoch % 9000));

          unawaited(showSystemNotification(
            title: notif.title ?? 'إشعار جديد',
            body: notif.body ?? '',
            payload: message.data.toString(),
            tag: tag,
            id: notifId,
          ));
        }
      });

      _isFcmInitialized = true;
    } catch (e) {
      debugPrint('Error init FCM: $e');
    }
  }

  Future<void> syncUserFcmToken(String uid) async {
    if (uid.isEmpty) return;
    try {
      if (_fcmToken == null || _fcmToken!.isEmpty) {
        _fcmToken = await _fcm.getToken();
      }
      if (_fcmToken != null && _fcmToken!.isNotEmpty) {
        final prefs = await SharedPreferences.getInstance();
        final lastTokenKey = 'last_synced_fcm_token_$uid';
        if (prefs.getString(lastTokenKey) == _fcmToken) {
          return;
        }
        await _firestore.collection('users').doc(uid).set({
          'fcmToken': _fcmToken,
          'fcmTokenUpdatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        await prefs.setString(lastTokenKey, _fcmToken!);
      }
    } catch (e) {
      debugPrint('Error syncing FCM token: $e');
    }
  }

  Future<void> showSystemNotification({
    required String title,
    required String body,
    String? payload,
    String tag = 'alqahoum_broadcast',
    int? id,
  }) async {
    try {
      await initLocalNotifications();

      final androidDetails = AndroidNotificationDetails(
        'wefaq_notifications_channel',
        'إشعارات وفاق موبايل',
        channelDescription: 'إشعارات العمليات والتنبيهات الأمنية',
        importance: Importance.max,
        priority: Priority.max,
        showWhen: true,
        enableVibration: true,
        playSound: true,
        icon: '@drawable/ic_notification',
        largeIcon: const DrawableResourceAndroidBitmap('@drawable/ghoom'),
        tag: tag,
        styleInformation: const BigTextStyleInformation(''),
      );

      final notifDetails = NotificationDetails(android: androidDetails);
      final notifId =
          id ?? (1000 + (DateTime.now().millisecondsSinceEpoch % 9000));
      await _localNotifPlugin.show(
        notifId,
        title.trim(),
        body.trim(),
        notifDetails,
        payload: payload,
      );
    } catch (e) {
      debugPrint('Error showing system notification: $e');
    }
  }

  Future<void> requestNotificationPermission() async {
    try {
      await initAll();
      if (Platform.isAndroid) {
        final androidPlugin =
            _localNotifPlugin.resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();
        await androidPlugin?.requestNotificationsPermission();

        final status = await Permission.notification.status;
        if (!status.isGranted) {
          await Permission.notification.request();
        }
      } else if (Platform.isIOS) {
        await _fcm.requestPermission();
        await Permission.notification.request();
      }
    } catch (e) {
      debugPrint('Notification permission error: $e');
    }
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>?> watchPersonalNotifications(
      String uid) {
    if (uid.isEmpty) return Stream.value(null);
    return _firestore
        .collection('users')
        .doc(uid)
        .collection('notifications')
        .doc(uid)
        .snapshots();
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>?> watchGeneralNotifications() {
    return _firestore
        .collection('app_notifications')
        .doc('broadcast')
        .snapshots();
  }

  Future<void> sendPersonalNotification(
    String uid, {
    required String title,
    required String body,
    String type = 'info',
    Map<String, dynamic>? data,
  }) async {
    if (uid.isEmpty) return;
    try {
      if (type == 'payment' || type == 'card') {
        return;
      }

      final docRef = _firestore
          .collection('users')
          .doc(uid)
          .collection('notifications')
          .doc(uid);
      final snap = await docRef.get();

      final List<Map<String, dynamic>> list = [];
      if (snap.exists && snap.data()?['notifications'] is List) {
        final raw = snap.data()!['notifications'] as List;
        for (final item in raw) {
          if (item is Map) {
            list.add(Map<String, dynamic>.from(item));
          }
        }
      }

      final notifId = 'n_${DateTime.now().millisecondsSinceEpoch}';
      list.insert(0, {
        'id': notifId,
        'title': title.trim(),
        'body': body.trim(),
        'type': type,
        'isRead': false,
        'createdAt': DateTime.now().toIso8601String(),
        if (data != null) 'data': data,
      });

      if (list.length > 35) {
        list.removeRange(35, list.length);
      }

      final unreadCount = list.where((n) => n['isRead'] != true).length;

      await docRef.set({
        'userId': uid,
        'notifications': list,
        'unreadCount': unreadCount,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      unawaited(showSystemNotification(title: title, body: body));
    } catch (e) {
      debugPrint('Error sending personal notification: $e');
    }
  }

  Future<void> markAllAsRead(String uid) async {
    if (uid.isEmpty) return;
    try {
      final docRef = _firestore
          .collection('users')
          .doc(uid)
          .collection('notifications')
          .doc(uid);
      final snap = await docRef.get();
      if (!snap.exists) return;

      final raw = snap.data()?['notifications'] as List? ?? [];
      final list = raw.map((item) {
        final map = Map<String, dynamic>.from(item as Map);
        map['isRead'] = true;
        return map;
      }).toList();

      await docRef.update({
        'notifications': list,
        'unreadCount': 0,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Error marking notifications read: $e');
    }
  }

  Future<void> notifyDeviceApprovalRequest(
    String uid, {
    required String deviceModel,
    required String osVersion,
  }) async {
    await sendPersonalNotification(
      uid,
      title: 'تنبيه أمني: محاولة دخول من جهاز جديد',
      body:
          'يحاول جهاز جديد ($deviceModel - $osVersion) الدخول إلى حسابك. يرجى مراجعة إدارة الأجهزة لاعتماده أو حظره لحماية حسابك.',
      type: 'security',
    );
  }

  Future<void> notifyTransfer(
    String uid, {
    required num amount,
    required String recipient,
  }) async {
    await sendPersonalNotification(
      uid,
      title: 'حوالة صادرة بنجاح',
      body: 'تم تحويل مبلغ $amount ريال إلى الحساب ($recipient) بنجاح.',
      type: 'transfer',
      data: {'amount': amount, 'recipient': recipient},
    );
  }

  Future<void> notifyNetworkApproved(
    String uid, {
    required String networkName,
  }) async {
    await sendPersonalNotification(
      uid,
      title: 'تم اعتماد وتفعيل شبكتك',
      body:
          'تمت مراجعة واعتماد شبكتك ($networkName) بنجاح، وأصبحت الآن ظاهرة ومتاحة لجميع العملاء في منطقتك.',
      type: 'network',
      data: {'networkName': networkName},
    );
  }

  Future<void> notifyOperationCompleted(
    String uid, {
    required String operationId,
    required String serviceName,
    num? amount,
  }) async {
    final s = serviceName.toLowerCase();
    if (s.contains('وادي') ||
        s.contains('ماء') ||
        s.contains('مياه') ||
        s.contains('كهرباء') ||
        s.contains('لعب') ||
        s.contains('العاب') ||
        s.contains('ألعاب') ||
        s.contains('شبك') ||
        s.contains('تغذية') ||
        s.contains('إيداع')) {
      return;
    }

    final amountText =
        amount != null && amount > 0 ? ' بمبلغ $amount ريال' : '';
    await sendPersonalNotification(
      uid,
      title: 'اكتمال عملية سداد',
      body:
          'تم اكتمال وتنفيذ عمليتك المعلقة بنجاح (الخدمة: $serviceName$amountText - رقم العملية: $operationId).',
      type: 'operation_success',
      data: {
        'operationId': operationId,
        'serviceName': serviceName,
        if (amount != null) 'amount': amount
      },
    );
  }

  Future<void> notifyOperationFailed(
    String uid, {
    required String operationId,
    required String serviceName,
    required num amount,
    required String reason,
  }) async {
    await sendPersonalNotification(
      uid,
      title: 'تعذر تنفيذ العملية واسترجاع الرصيد',
      body:
          'تعذر تنفيذ عمليتك رقم $operationId (الخدمة: $serviceName) - السبب: $reason. تم استرجاع مبلغ $amount ريال وإضافته إلى رصيدك.',
      type: 'operation_failed',
      data: {
        'operationId': operationId,
        'serviceName': serviceName,
        'amount': amount,
        'reason': reason
      },
    );
  }

  Future<void> notifyDepositReceived(
    String uid, {
    required num amount,
    required String bankName,
  }) async {
    await sendPersonalNotification(
      uid,
      title: 'استلام طلب إيداع',
      body:
          'تم استلام طلب تغذية حسابك بمبلغ $amount ريال عبر $bankName وهو قيد المراجعة لدى الإدارة.',
      type: 'deposit_received',
      data: {'amount': amount, 'bank': bankName},
    );
  }
}
