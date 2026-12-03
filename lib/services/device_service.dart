import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:myapp/services/auth_service.dart';
import 'package:myapp/services/notification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DeviceService {
  DeviceService._();
  static final DeviceService instance = DeviceService._();

  static const String _prefDeviceIdKey = 'app_unique_device_id';
  static const String _deviceAuthUrl =
      'https://wefaq2.vercel.app/api/device-auth';
  String? _cachedDeviceId;

  Future<String> getDeviceId() async {
    if (_cachedDeviceId != null && !_cachedDeviceId!.startsWith('dev_')) {
      return _cachedDeviceId!;
    }
    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString(_prefDeviceIdKey);
    if (id == null || id.isEmpty || id.startsWith('dev_')) {
      final hw = await getHardwareFingerprint();
      if (hw.isNotEmpty && hw != 'unknown_hardware') {
        id = sha256.convert(utf8.encode(hw)).toString().substring(0, 16);
      } else {
        final rng = Random.secure();
        id = List.generate(16, (_) => rng.nextInt(16).toRadixString(16)).join();
      }
      await prefs.setString(_prefDeviceIdKey, id);
    }
    _cachedDeviceId = id;
    return id;
  }

  Future<Map<String, dynamic>> _callDeviceAuthApi(
      Map<String, dynamic> payload) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError('يجب تسجيل الدخول أولاً.');
    }
    final idToken = await user.getIdToken();
    if (idToken == null || idToken.isEmpty) {
      throw StateError('تعذر التحقق من جلسة الدخول.');
    }

    final res = await http
        .post(
          Uri.parse(_deviceAuthUrl),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $idToken',
          },
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 25));

    Map<String, dynamic> data = {};
    try {
      final decoded = jsonDecode(res.body);
      if (decoded is Map<String, dynamic>) data = decoded;
    } catch (_) {}

    if (res.statusCode >= 400 || data['ok'] != true) {
      throw StateError(
        data['error']?.toString() ?? 'تعذر إتمام عملية التحقق من الجهاز.',
      );
    }
    return data;
  }

  Future<void> notifyPrimaryDeviceOfLogin() async {
    try {
      final details = await getDeviceDetails();
      await _callDeviceAuthApi({
        'action': 'notify_login',
        'model': details['model'] ?? '',
        'os': details['os'] ?? '',
      });
    } catch (e) {
      debugPrint('notifyPrimaryDeviceOfLogin skipped: $e');
    }
  }

  Future<Map<String, dynamic>> sendDeviceVerificationOtp() async {
    return _callDeviceAuthApi({'action': 'send_device_otp'});
  }

  Future<Map<String, dynamic>> verifyDeviceVerificationOtp({
    required String otpToken,
    required String code,
  }) async {
    final deviceId = await getDeviceId();
    final hardwareId = await getHardwareFingerprint();
    final details = await getDeviceDetails();
    return _callDeviceAuthApi({
      'action': 'verify_device_otp',
      'otpToken': otpToken,
      'code': code.trim(),
      'deviceId': deviceId,
      'hardwareId': hardwareId,
      'model': details['model'] ?? 'جهاز جوال',
      'os': details['os'] ?? 'Android',
    });
  }

  Future<Map<String, String>> getDeviceDetails() async {
    final plugin = DeviceInfoPlugin();
    String model = 'جهاز جوال';
    String os = 'نظام التشغيل';

    try {
      if (Platform.isAndroid) {
        final info = await plugin.androidInfo;
        final brand = info.brand.toUpperCase();
        final devModel = info.model;
        model = devModel.toUpperCase().contains(brand) ? devModel : '$brand $devModel';
        os = 'Android ${info.version.release}';
      } else if (Platform.isIOS) {
        final info = await plugin.iosInfo;
        model = info.name.isNotEmpty ? info.name : 'iPhone';
        os = 'iOS ${info.systemVersion}';
      } else if (Platform.isWindows) {
        final info = await plugin.windowsInfo;
        model = 'كمبيوتر (${info.computerName})';
        os = 'Windows';
      }
    } catch (_) {
      if (Platform.isAndroid) {
        model = 'هاتف أندرويد';
        os = 'Android';
      } else if (Platform.isIOS) {
        model = 'iPhone';
        os = 'iOS';
      } else if (Platform.isWindows) {
        model = 'Windows PC';
        os = 'Windows';
      }
    }

    return {'model': model, 'os': os};
  }

  Future<String> getHardwareFingerprint() async {
    final plugin = DeviceInfoPlugin();
    try {
      if (Platform.isAndroid) {
        final info = await plugin.androidInfo;
        final components = [
          info.brand,
          info.model,
          info.board,
          info.hardware,
          info.device,
        ];
        return components.map((c) => c.toLowerCase().trim()).join('_');
      } else if (Platform.isIOS) {
        final info = await plugin.iosInfo;
        return (info.identifierForVendor ?? '${info.model}_${info.systemName}_${info.systemVersion}').toLowerCase().trim();
      } else if (Platform.isWindows) {
        final info = await plugin.windowsInfo;
        return (info.deviceId.isNotEmpty ? info.deviceId : info.computerName).toLowerCase().trim();
      }
    } catch (_) {}
    return 'unknown_hardware';
  }

  Future<Map<String, dynamic>> checkDeviceAuthorization(String uid) async {
    try {
      // السماح بالدخول من أي جهاز إذا فعّلت الإدارة خيار إلغاء تأكيد الأجهزة لهذا الحساب (مثل حساب مراجعة Google Play)
      try {
        final userSnap = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .get();
        if (userSnap.exists &&
            userSnap.data()?['skipDeviceVerification'] == true) {
          return {'allowed': true, 'status': 'approved'};
        }
      } catch (_) {}

      final deviceId = await getDeviceId();
      final hardwareId = await getHardwareFingerprint();
      final details = await getDeviceDetails();
      final currentModel = (details['model'] ?? '').trim().toUpperCase();

      final docRef = FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('user_devices')
          .doc(uid);
      final snap = await docRef.get();

      final List<Map<String, dynamic>> devices = [];
      if (snap.exists && snap.data()?['devices'] is List) {
        final rawList = snap.data()!['devices'] as List;
        for (final item in rawList) {
          if (item is Map) {
            devices.add(Map<String, dynamic>.from(item));
          }
        }
      }

      if (!snap.exists) {
        await registerCurrentDevice(userId: uid, isPrimary: true, status: 'approved');
        unawaited(notifyPrimaryDeviceOfLogin());
        return {'allowed': true, 'status': 'approved'};
      }

      int matchedIndex = -1;

      if (hardwareId.isNotEmpty && hardwareId != 'unknown_hardware') {
        matchedIndex = devices.indexWhere((d) {
          final h = (d['hardwareId'] ?? '').toString().toLowerCase().trim();
          return h.isNotEmpty && h == hardwareId;
        });
      }

      if (matchedIndex == -1 && currentModel.isNotEmpty) {
        matchedIndex = devices.indexWhere((d) {
          final m = (d['model'] ?? '').toString().trim().toUpperCase();
          return m.isNotEmpty && m == currentModel;
        });
      }

      if (matchedIndex == -1) {
        matchedIndex = devices.indexWhere((d) => d['deviceId'] == deviceId);
      }

      if (matchedIndex != -1) {
        final matchedDev = devices[matchedIndex];
        final status = (matchedDev['status'] as String?) ?? 'approved';
        final isBlocked = status == 'blocked';

        if (isBlocked) {
          return {
            'allowed': false,
            'status': 'blocked',
            'reason': 'هذا الجهاز محظور من الدخول إلى الحساب',
          };
        }

        final bool wasApproved = status == 'approved' ||
            devices.any((d) {
              final m = (d['model'] ?? '').toString().trim().toUpperCase();
              return (m == currentModel || d['hardwareId'] == hardwareId) && d['status'] == 'approved';
            }) ||
            matchedDev['isPrimary'] == true ||
            devices.any((d) => d['isPrimary'] == true && (d['model'] ?? '').toString().trim().toUpperCase() == currentModel);

        if (wasApproved) {
          devices.removeWhere((d) {
            final m = (d['model'] ?? '').toString().trim().toUpperCase();
            final h = (d['hardwareId'] ?? '').toString().toLowerCase().trim();
            return (m == currentModel || (h.isNotEmpty && h == hardwareId)) && d['status'] == 'pending';
          });

          await registerCurrentDevice(
            userId: uid,
            isPrimary: true,
            status: 'approved',
          );
          unawaited(notifyPrimaryDeviceOfLogin());
          return {'allowed': true, 'status': 'approved'};
        } else {
          await _recordPendingAttempt(uid, deviceId, devices, matchedIndex, hardwareId: hardwareId);
          unawaited(notifyPrimaryDeviceOfLogin());
          return await _buildPendingResult(uid, deviceId, details);
        }
      }

      await _recordPendingAttempt(uid, deviceId, devices, -1, hardwareId: hardwareId);
      unawaited(notifyPrimaryDeviceOfLogin());
      return await _buildPendingResult(uid, deviceId, details);
    } catch (e) {
      debugPrint('Error in checkDeviceAuthorization: $e');
      return {
        'allowed': false,
        'status': 'error',
        'reason': 'تعذر التحقق من مصادقة الجهاز. يرجى المحاولة مرة أخرى.',
      };
    }
  }

  Future<Map<String, dynamic>> _buildPendingResult(
    String uid,
    String deviceId,
    Map<String, String> details,
  ) async {
    String fullName = '';
    String accountNumber = '';
    String phoneNumber = '';
    try {
      final userSnap =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();
      if (userSnap.exists) {
        final d = userSnap.data() ?? {};
        fullName = (d['fullName'] ?? d['name'] ?? '').toString();
        accountNumber =
            (d['accountNumber'] ?? d['clientNumber'] ?? '').toString();
        phoneNumber = (d['phoneNumber'] ?? d['phone'] ?? '').toString();
      }
    } catch (_) {}

    return {
      'allowed': false,
      'status': 'pending',
      'uid': uid,
      'deviceId': deviceId,
      'model': details['model'] ?? 'جهاز جوال',
      'os': details['os'] ?? 'Android',
      'fullName': fullName,
      'accountNumber': accountNumber,
      'phoneNumber': phoneNumber,
      'reason': 'لا تمتلك ترخيص للجهاز المستخدم، يرجى تأكيد الجهاز للمتابعة.',
    };
  }

  Future<void> _recordPendingAttempt(
    String uid,
    String deviceId,
    List<Map<String, dynamic>> devices,
    int existingIndex, {
    String? hardwareId,
  }) async {
    final details = await getDeviceDetails();
    final hwId = hardwareId ?? await getHardwareFingerprint();
    final now = DateTime.now();
    final timeFormatted =
        '${DateFormat('hh:mm').format(now)} ${DateFormat('d/M/yyyy').format(now)} ${now.hour < 12 ? 'ص' : 'م'}';

    final pendingEntry = {
      'deviceId': deviceId,
      'hardwareId': hwId,
      'model': details['model'] ?? 'جهاز جوال',
      'os': details['os'] ?? 'نظام التشغيل',
      'lastLogin': timeFormatted,
      'requestedAt': timeFormatted,
      'lastActive': now.millisecondsSinceEpoch,
      'isPrimary': false,
      'status': 'pending',
    };

    if (existingIndex != -1) {
      devices[existingIndex] = pendingEntry;
    } else {
      devices.insert(0, pendingEntry);
    }

    final docRef = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('user_devices')
        .doc(uid);

    await docRef.set({
      'devices': devices,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    unawaited(NotificationService.instance.notifyDeviceApprovalRequest(
      uid,
      deviceModel: details['model'] ?? 'جهاز جوال',
      osVersion: details['os'] ?? 'نظام التشغيل',
    ));
  }

  Future<void> updateDeviceStatus(String uid, String deviceId, String newStatus) async {
    try {
      final docRef = FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('user_devices')
          .doc(uid);
      final snap = await docRef.get();
      if (!snap.exists) return;

      final rawList = snap.data()?['devices'];
      if (rawList is List) {
        final updatedList = rawList.map((item) {
          if (item is Map && item['deviceId'] == deviceId) {
            final m = Map<String, dynamic>.from(item);
            m['status'] = newStatus;
            return m;
          }
          return item;
        }).toList();

        await docRef.set({
          'devices': updatedList,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    } catch (e) {
      debugPrint('DeviceService updateDeviceStatus error: $e');
      rethrow;
    }
  }

  Future<void> approveDevice(String uid, String deviceId) async {
    await updateDeviceStatus(uid, deviceId, 'approved');
  }

  Future<void> blockDevice(String uid, String deviceId) async {
    await updateDeviceStatus(uid, deviceId, 'blocked');
  }

  /// يتحقق أثناء فتح الشاشة الرئيسية أن الجهاز ما زال معتمداً ولم يتم حذفه من الإدارة أو من جهاز آخر.
  Future<bool> verifyActiveSessionDevice(String uid) async {
    try {
      final deviceId = await getDeviceId();
      final hardwareId = await getHardwareFingerprint();
      final details = await getDeviceDetails();
      final currentModel = (details['model'] ?? '').trim().toUpperCase();

      final docRef = FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('user_devices')
          .doc(uid);
      final snap = await docRef.get();
      if (!snap.exists) {
        await registerCurrentDevice(
          userId: uid,
          isPrimary: true,
          status: 'approved',
        );
        return true;
      }

      final rawList = snap.data()?['devices'];
      final List<Map<String, dynamic>> devices = [];
      if (rawList is List) {
        for (final item in rawList) {
          if (item is Map) devices.add(Map<String, dynamic>.from(item));
        }
      }

      final matched = devices.where((d) {
        if (d['deviceId'] == deviceId) return true;
        if (hardwareId.isNotEmpty && hardwareId != 'unknown_hardware') {
          final h = (d['hardwareId'] ?? '').toString().toLowerCase().trim();
          if (h.isNotEmpty && h == hardwareId) return true;
        }
        if (currentModel.isNotEmpty) {
          final m = (d['model'] ?? '').toString().trim().toUpperCase();
          if (m.isNotEmpty && m == currentModel) return true;
        }
        return false;
      }).toList();

      if (matched.isEmpty) return false;
      return matched.any((d) => (d['status'] ?? 'approved') == 'approved');
    } catch (_) {
      return true;
    }
  }

  Future<void> registerCurrentDevice({
    String? userId,
    bool? isPrimary,
    String? status,
  }) async {
    final uid = userId ?? AuthService.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty) return;

    try {
      final deviceId = await getDeviceId();
      final prefs = await SharedPreferences.getInstance();
      final lastRegKey = 'last_device_reg_${uid}_$deviceId';
      final lastRegMs = prefs.getInt(lastRegKey) ?? 0;
      final nowMs = DateTime.now().millisecondsSinceEpoch;

      final hardwareId = await getHardwareFingerprint();
      final details = await getDeviceDetails();
      final now = DateTime.now();
      final timeFormatted =
          '${DateFormat('hh:mm').format(now)} ${DateFormat('d/M/yyyy').format(now)} ${now.hour < 12 ? 'ص' : 'م'}';

      final docRef = FirebaseFirestore.instance.collection('users').doc(uid).collection('user_devices').doc(uid);
      final snap = await docRef.get();

      final List<Map<String, dynamic>> devices = [];
      if (snap.exists && snap.data()?['devices'] is List) {
        final rawList = snap.data()!['devices'] as List;
        for (final item in rawList) {
          if (item is Map) {
            devices.add(Map<String, dynamic>.from(item));
          }
        }
      }

      final currentModel = (details['model'] ?? '').trim().toUpperCase();

      Map<String, dynamic>? oldDev;
      final existingIndex = devices.indexWhere((d) {
        if (d['deviceId'] == deviceId) return true;
        if (hardwareId.isNotEmpty && hardwareId != 'unknown_hardware') {
          final h = (d['hardwareId'] ?? '').toString().toLowerCase().trim();
          if (h.isNotEmpty && h == hardwareId) return true;
        }
        if (currentModel.isNotEmpty) {
          final m = (d['model'] ?? '').toString().trim().toUpperCase();
          if (m.isNotEmpty && m == currentModel) return true;
        }
        return false;
      });
      if (existingIndex != -1) {
        oldDev = devices[existingIndex];
      }

      final bool isDocEmpty = !snap.exists;
      if (snap.exists && oldDev == null && status == null) {
        // المستند موجود مسبقاً والجهاز غير موجود فيه (تم حذفه من الإدارة أو الإعدادات) — لا يُعاد تسجيله تلقائياً
        return;
      }
      final bool primaryVal = isPrimary ?? (oldDev?['isPrimary'] == true || isDocEmpty);
      final String statusVal = status ?? (oldDev?['status'] as String?) ?? 'approved';

      if (oldDev != null && (nowMs - lastRegMs < 24 * 60 * 60 * 1000) && isPrimary == null && status == null) {
        return;
      }

      devices.removeWhere((d) {
        if (d['deviceId'] == deviceId) return true;
        if (hardwareId.isNotEmpty && hardwareId != 'unknown_hardware') {
          final h = (d['hardwareId'] ?? '').toString().toLowerCase().trim();
          if (h.isNotEmpty && h == hardwareId) return true;
        }
        if (currentModel.isNotEmpty) {
          final m = (d['model'] ?? '').toString().trim().toUpperCase();
          if (m.isNotEmpty && m == currentModel) return true;
        }
        return false;
      });

      devices.insert(0, {
        'deviceId': deviceId,
        'hardwareId': hardwareId,
        'model': details['model'] ?? 'جهاز جوال',
        'os': details['os'] ?? 'نظام التشغيل',
        'lastLogin': timeFormatted,
        'lastActive': now.millisecondsSinceEpoch,
        'isPrimary': primaryVal,
        'status': statusVal,
      });

      Map<String, dynamic>? profile =
          await AuthService.instance.getCachedUserProfile();
      if (profile == null) {
        try {
          final userSnap = await FirebaseFirestore.instance
              .collection('users')
              .doc(uid)
              .get();
          if (userSnap.exists) {
            profile = userSnap.data();
          }
        } catch (_) {}
      }

      final String fullName = profile?['fullName'] ??
          profile?['name'] ??
          AuthService.instance.currentUser?.displayName ??
          '';
      final String accountNumber = profile?['accountNumber']?.toString() ?? '';
      final String phoneNumber = profile?['phoneNumber']?.toString() ??
          AuthService.instance.currentUser?.phoneNumber ??
          '';
      final String city = profile?['city']?.toString() ?? '';
      final String governorate = profile?['governorate']?.toString() ?? '';
      final String district = profile?['district']?.toString() ?? '';
      final String email = profile?['email']?.toString() ??
          AuthService.instance.currentUser?.email ??
          '';

      final Map<String, dynamic> docData = {
        'userId': uid,
        'fullName': fullName,
        'name': fullName,
        'accountNumber': accountNumber,
        'phoneNumber': phoneNumber,
        'city': city,
        'governorate': governorate,
        'district': district,
        'email': email,
        'devices': devices,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await docRef.set(docData, SetOptions(merge: true));
      await prefs.setInt(lastRegKey, nowMs);
    } catch (e) {
      debugPrint('DeviceService register error: $e');
    }
  }

  Future<void> removeDevice(String uid, String deviceId) async {
    try {
      final docRef = FirebaseFirestore.instance.collection('users').doc(uid).collection('user_devices').doc(uid);
      final snap = await docRef.get();
      if (!snap.exists) return;

      final rawList = snap.data()?['devices'];
      if (rawList is List) {
        final updatedList = rawList
            .where((item) => item is Map && item['deviceId'] != deviceId)
            .toList();

        await docRef.set({
          'devices': updatedList,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    } catch (e) {
      debugPrint('DeviceService remove error: $e');
      rethrow;
    }
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> getDevicesStream(String uid) {
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('user_devices')
        .doc(uid)
        .snapshots();
  }
}

