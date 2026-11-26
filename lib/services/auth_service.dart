import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:myapp/services/biometric_service.dart';
import 'package:myapp/services/device_service.dart';
import 'package:myapp/services/notification_service.dart';
import 'package:myapp/services/telecom_api_service.dart';

class AuthService {
  AuthService._() {
    _init();
  }

  static final instance = AuthService._();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const _cachedProfileKey = 'offline_cached_user_profile';
  bool _isOfflineLoggedIn = false;
  Map<String, dynamic>? _offlineProfile;

  final StreamController<bool> _authStateController =
      StreamController<bool>.broadcast();

  void _init() {
    _notifyAuthState();
  }

  bool _isDeletingAccount = false;
  bool get isDeletingAccount => _isDeletingAccount;

  void markAccountDeleting() {
    _isDeletingAccount = true;
  }

  void _notifyAuthState() {
    _authStateController.add(isLoggedIn);
  }

  Stream<bool> get authStateChanges => _authStateController.stream;

  bool get isLoggedIn => _isOfflineLoggedIn || _auth.currentUser != null;
  bool get isOfflineMode => _isOfflineLoggedIn;
  User? get currentUser => _auth.currentUser;

  Future<void> cacheUserProfile(Map<String, dynamic> profile) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cachedProfileKey, jsonEncode(profile));
    } catch (_) {}
  }

  Future<Map<String, dynamic>?> getCachedUserProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final str = prefs.getString(_cachedProfileKey);
      if (str != null && str.isNotEmpty) {
        final decoded = jsonDecode(str);
        if (decoded is Map) {
          return Map<String, dynamic>.from(decoded);
        }
      }
    } catch (_) {}
    return null;
  }

  Future<void> enterOfflineMode({required String user, String? email}) async {
    _isOfflineLoggedIn = true;
    final cached = await getCachedUserProfile();
    if (cached != null) {
      _offlineProfile = Map<String, dynamic>.from(cached);
      _offlineProfile!['isOffline'] = true;
    } else {
      _offlineProfile = {
        'name': user,
        'fullName': user,
        'phoneNumber': user,
        'email': email ?? (user.contains('@') ? user : '$user@alqahoum.com'),
        'balance': 0.0,
        'clientNumber': user,
        'accountNumber': user,
        'accountType': 'client',
        'isOffline': true,
      };
    }
    _notifyAuthState();
  }

  static String generateAccountNumber() {
    final random = Random();
    final sevenDigits = 1000000 + random.nextInt(9000000);
    return '15$sevenDigits';
  }

  String _formatEmail(String phoneOrEmail) {
    final trimmed = phoneOrEmail.trim();
    if (trimmed.contains('@')) {
      return trimmed;
    }
    return '$trimmed@alqahoum.com';
  }

  Future<void> signIn({
    required String emailOrPhone,
    required String password,
  }) async {
    var email = _formatEmail(emailOrPhone);
    final trimmedInput = emailOrPhone.trim();

    if (RegExp(r'^15\d{7}$').hasMatch(trimmedInput)) {
      try {
        final query = await _firestore
            .collection('users')
            .where('accountNumber', isEqualTo: trimmedInput)
            .limit(1)
            .get();
        if (query.docs.isNotEmpty) {
          final data = query.docs.first.data();
          final userEmail = data['email'] as String?;
          final userPhone = data['phoneNumber'] as String?;
          if (userEmail != null && userEmail.isNotEmpty) {
            email = userEmail;
          } else if (userPhone != null && userPhone.isNotEmpty) {
            email = _formatEmail(userPhone);
          }
        }
      } catch (_) {
      }
    }

    final credential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password.trim(),
    );
    final user = credential.user;
    if (user != null) {
      final authCheck =
          await DeviceService.instance.checkDeviceAuthorization(user.uid);
      if (authCheck['allowed'] != true) {
        await _auth.signOut();
        _notifyAuthState();
        final reason = (authCheck['reason'] as String?) ??
            'جهاز غير مصرح به. تم إرسال طلب اعتماد لجهازك الرئيسي';
        throw StateError(reason);
      }

      await _ensureUserProfile(user);
      unawaited(NotificationService.instance.syncUserFcmToken(user.uid));
    }
    _notifyAuthState();
  }

  Future<Map<String, dynamic>> _ensureUserProfile(User user) async {
    if (_isDeletingAccount) return {};
    final userRef = _firestore.collection('users').doc(user.uid);
    final snapshot = await userRef.get();
    if (!snapshot.exists) {
      if (_isDeletingAccount) return {};
      final email = user.email ?? '';
      final phone = email.endsWith('@alqahoum.com')
          ? email.substring(0, email.length - '@alqahoum.com'.length)
          : user.phoneNumber ?? '';
      final name = user.displayName ?? '';
      final accNum = generateAccountNumber();
      final profile = <String, dynamic>{
        'uid': user.uid,
        'accountNumber': accNum,
        'clientNumber': accNum,
        'name': name,
        'fullName': name,
        'email': email,
        'phoneNumber': phone,
        'city': '',
        'governorate': '',
        'district': '',
        'accountType': 'user',
        'balance': 0.0,
        'createdAt': FieldValue.serverTimestamp(),
      };
      await userRef.set(profile);
      return profile;
    }

    final profile = snapshot.data() ?? <String, dynamic>{};
    final updates = <String, dynamic>{};
    if (!profile.containsKey('balance')) {
      updates['balance'] = 0.0;
      profile['balance'] = 0.0;
    }

    final existingAcc = profile['accountNumber']?.toString() ?? '';
    if (!RegExp(r'^15\d{7}$').hasMatch(existingAcc)) {
      final newAcc = generateAccountNumber();
      updates['accountNumber'] = newAcc;
      updates['clientNumber'] = newAcc;
      profile['accountNumber'] = newAcc;
      profile['clientNumber'] = newAcc;
    }

    if (updates.isNotEmpty) {
      await userRef.set(updates, SetOptions(merge: true));
    }
    return profile;
  }

  Future<void> createAccount({
    required String fullName,
    required String phoneNumber,
    required String password,
    String? city,
    String? governorate,
    String? district,
    String accountType = 'user',
    String? networkName,
    String? networkLocation,
  }) async {
    final email = _formatEmail(phoneNumber);
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password.trim(),
    );
    final user = credential.user;
    if (user == null) {
      throw StateError('لم يتم إنشاء مستخدم في Firebase Authentication.');
    }
    await user.updateDisplayName(fullName.trim());
    final accountNumber = generateAccountNumber();

    await _firestore.collection('users').doc(user.uid).set({
      'uid': user.uid,
      'accountNumber': accountNumber,
      'clientNumber': accountNumber,
      'name': fullName.trim(),
      'fullName': fullName.trim(),
      'email': email,
      'phoneNumber': phoneNumber.trim(),
      'city': city ?? district ?? '',
      'governorate': governorate ?? '',
      'district': district ?? '',
      'accountType': accountType,
      'networkName': networkName ?? '',
      'networkLocation': networkLocation ?? '',
      'balance': 0.0,
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    unawaited(DeviceService.instance.registerCurrentDevice(
      userId: user.uid,
      isPrimary: true,
      status: 'approved',
    ));
    _notifyAuthState();
  }

  Future<Map<String, dynamic>?> findUserByPhoneOrAccount(String phoneOrAccount) async {
    final clean = phoneOrAccount.trim();
    if (clean.isEmpty) return null;

    try {
      var snap = await _firestore
          .collection('users')
          .where('phoneNumber', isEqualTo: clean)
          .limit(1)
          .get();

      if (snap.docs.isNotEmpty) {
        final data = Map<String, dynamic>.from(snap.docs.first.data());
        data['docId'] = snap.docs.first.id;
        return data;
      }

      snap = await _firestore
          .collection('users')
          .where('accountNumber', isEqualTo: clean)
          .limit(1)
          .get();

      if (snap.docs.isNotEmpty) {
        final data = Map<String, dynamic>.from(snap.docs.first.data());
        data['docId'] = snap.docs.first.id;
        return data;
      }

      final email = _formatEmail(clean);
      snap = await _firestore
          .collection('users')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();

      if (snap.docs.isNotEmpty) {
        final data = Map<String, dynamic>.from(snap.docs.first.data());
        data['docId'] = snap.docs.first.id;
        return data;
      }
    } catch (e) {
      debugPrint('findUserByPhoneOrAccount error: $e');
    }
    return null;
  }

  Future<void> resetPasswordAndSignIn({
    required String phoneOrAccount,
    required String newPassword,
    String? uid,
  }) async {
    final cleanPhone = phoneOrAccount.trim();
    final cleanPass = newPassword.trim();
    var email = _formatEmail(cleanPhone);
    String targetUid = uid ?? '';

    if (targetUid.isEmpty) {
      final userDoc = await findUserByPhoneOrAccount(cleanPhone);
      if (userDoc != null) {
        targetUid = (userDoc['uid'] ?? userDoc['docId'] ?? '').toString();
        if (userDoc['email'] != null && userDoc['email'].toString().isNotEmpty) {
          email = userDoc['email'].toString();
        }
      }
    }

    try {
      await http.post(
        Uri.parse('https://alqahoum2.vercel.app/api/webhook'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'action': 'admin_reset_password',
          'uid': targetUid,
          'email': email,
          'phone': cleanPhone,
          'newPassword': cleanPass,
        }),
      ).timeout(const Duration(seconds: 4));
    } catch (_) {}

    if (_auth.currentUser != null && (_auth.currentUser!.uid == targetUid || targetUid.isEmpty)) {
      try {
        await _auth.currentUser!.updatePassword(cleanPass);
      } catch (_) {}
    }

    if (targetUid.isNotEmpty) {
      try {
        await _firestore.collection('users').doc(targetUid).set({
          'passwordLastReset': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (_) {}
    }

    try {
      await signIn(emailOrPhone: cleanPhone, password: cleanPass);
    } catch (e) {
      debugPrint('signIn after reset notice: $e');
      if (targetUid.isNotEmpty) {
        try {
          final userSnap = await _firestore.collection('users').doc(targetUid).get();
          if (userSnap.exists && userSnap.data() != null) {
            final profile = Map<String, dynamic>.from(userSnap.data()!);
            await cacheUserProfile(profile);
            await enterOfflineMode(user: cleanPhone, email: email);
          }
        } catch (_) {}
      }
    }

    try {
      final hasBio = await BiometricService.instance.hasSavedPassword();
      if (hasBio) {
        await BiometricService.instance.saveCredentials(
          cleanPhone,
          cleanPass,
          email: email,
        );
      }
    } catch (_) {}

    _notifyAuthState();
  }

  Stream<Map<String, dynamic>> watchProfile() {
    final user = _auth.currentUser;
    if (user == null) {
      if (_isOfflineLoggedIn && _offlineProfile != null) {
        return Stream.value(_offlineProfile!);
      }
      return Stream.error(StateError('يجب تسجيل الدخول لقراءة الملف الشخصي.'));
    }
    return _firestore
        .collection('users')
        .doc(user.uid)
        .snapshots()
        .asyncMap((snapshot) async {
      if (_isDeletingAccount) return <String, dynamic>{};
      if (!snapshot.exists) {
        if (_isDeletingAccount) return <String, dynamic>{};
        return _ensureUserProfile(user);
      }
      final profile = snapshot.data();
      if (profile == null) {
        if (_isDeletingAccount) return <String, dynamic>{};
        throw StateError('تعذر قراءة بيانات الحساب من Firebase.');
      }
      if (!profile.containsKey('balance') ||
          !RegExp(r'^15\d{7}$').hasMatch(profile['accountNumber']?.toString() ?? '')) {
        if (_isDeletingAccount) return <String, dynamic>{};
        return _ensureUserProfile(user);
      }
      unawaited(cacheUserProfile(profile));
      return profile;
    });
  }

  Future<Map<String, dynamic>> getProfile() async {
    if (_isDeletingAccount) return <String, dynamic>{};
    final user = _auth.currentUser;
    if (user == null) {
      if (_isOfflineLoggedIn && _offlineProfile != null) {
        return _offlineProfile!;
      }
      throw StateError('يجب تسجيل الدخول لقراءة بيانات الحساب.');
    }
    final snapshot = await _firestore.collection('users').doc(user.uid).get();
    if (!snapshot.exists) {
      if (_isDeletingAccount) return <String, dynamic>{};
      return _ensureUserProfile(user);
    }
    final profile = snapshot.data();
    if (profile == null ||
        !profile.containsKey('balance') ||
        !RegExp(r'^15\d{7}$').hasMatch(profile['accountNumber']?.toString() ?? '')) {
      return _ensureUserProfile(user);
    }
    unawaited(cacheUserProfile(profile));
    return profile;
  }

  Map<String, dynamic> _normalizeTransaction(Map raw) {
    final m = Map<String, dynamic>.from(raw);
    final id = (m['id'] ?? m['transactionId'] ?? m['operationId'] ?? m['transid'] ?? '').toString();
    final t = (m['t'] ?? m['transactionType'] ?? m['operationType'] ?? 'عملية').toString();
    final a = m['a'] ?? m['amount'] ?? 0;
    final pb = m['pb'] ?? m['previousBalance'] ?? 0;
    final nb = m['nb'] ?? m['newBalance'] ?? 0;
    final d = (m['d'] ?? m['date'] ?? m['transactionDate'] ?? m['createdAt'] ?? '').toString();
    final s = (m['s'] ?? m['status'] ?? 'completed').toString();
    final net = (m['net'] ?? m['network'] ?? m['networkName'] ?? '').toString();
    final cat = (m['cat'] ?? m['category'] ?? m['className'] ?? '').toString();
    final card = (m['card'] ?? m['cardNumber'] ?? '').toString();
    final ph = (m['ph'] ?? m['phone'] ?? m['targetPhone'] ?? m['targetNumber'] ?? '').toString();
    final note = (m['note'] ?? m['notes'] ?? '').toString();
    final rcpt = (m['rcpt'] ?? m['receiptNumber'] ?? (card.isNotEmpty ? card : id)).toString();
    final readiness = (m['r'] ??
            m['readiness'] ??
            ((s == 'completed' || s == 'جاهز')
                ? 'جاهز'
                : (s == 'pending' ? 'قيد الانتظار' : 'غير جاهز')))
        .toString();
    final failReason = (m['fail_reason'] ?? m['failureReason'] ?? '').toString();
    final transid = (m['transid'] ?? id).toString();

    return <String, dynamic>{
      ...m,
      'id': id,
      'transactionId': id,
      'operationId': id,
      'transid': transid,
      'readiness': readiness,
      'r': readiness,
      'fail_reason': failReason,
      'transactionType': t,
      'operationType': t,
      'amount': a,
      'previousBalance': pb,
      'newBalance': nb,
      'date': d,
      'transactionDate': d,
      'createdAt': d,
      'status': s,
      'network': net,
      'networkName': net,
      'category': cat,
      'className': cat,
      'cardNumber': card,
      'phone': ph,
      'targetPhone': ph,
      'targetNumber': ph,
      'notes': note,
      'receiptNumber': rcpt,
    };
  }

  Stream<List<Map<String, dynamic>>> watchTransactions({int limit = 10}) {
    final user = _auth.currentUser;
    if (user == null) {
      if (_isOfflineLoggedIn) {
        return Stream.value(<Map<String, dynamic>>[]);
      }
      return Stream.error(StateError('يجب تسجيل الدخول لعرض العمليات.'));
    }

    final historyDoc = _firestore
        .collection('users')
        .doc(user.uid)
        .collection('transactions')
        .doc('history');

    return historyDoc.snapshots().map((snapshot) {
      if (snapshot.exists && snapshot.data() != null) {
        final data = snapshot.data()!;
        final rawList = data['list'];
        if (rawList is List && rawList.isNotEmpty) {
          bool hasPending = false;
          final transactions = <Map<String, dynamic>>[];
          for (final item in rawList) {
            if (item is Map) {
              try {
                final norm = _normalizeTransaction(item);
                if (norm.isNotEmpty) {
                  transactions.add(norm);
                  if (norm['status'] == 'pending' || norm['readiness'] == 'قيد الانتظار') {
                    hasPending = true;
                  }
                }
              } catch (_) {}
            }
          }

          if (hasPending) {
            unawaited(reconcilePendingTransactions());
          }

          transactions.sort((left, right) {
            final rightDate = _transactionDate(right);
            final leftDate = _transactionDate(left);
            final cmp = rightDate.compareTo(leftDate);
            if (cmp != 0) return cmp;
            return (right['id']?.toString() ?? '').compareTo(left['id']?.toString() ?? '');
          });

          if (limit > 0 && transactions.length > limit) {
            return transactions.take(limit).toList();
          }
          return transactions;
        }
      }
      return <Map<String, dynamic>>[];
    });
  }

  DateTime? _lastReconcileTime;
  bool _isReconciling = false;

  Future<void> reconcilePendingTransactions() async {
    final user = _auth.currentUser;
    if (user == null || _isReconciling) return;

    final now = DateTime.now();
    if (_lastReconcileTime != null &&
        now.difference(_lastReconcileTime!).inSeconds < 10) {
      return;
    }
    _lastReconcileTime = now;
    _isReconciling = true;

    try {
      final historyRef = _firestore
          .collection('users')
          .doc(user.uid)
          .collection('transactions')
          .doc('history');
      final snap = await historyRef.get();
      if (!snap.exists || snap.data() == null) return;
      final rawList = snap.data()!['list'];
      if (rawList is! List || rawList.isEmpty) return;

      for (final item in rawList) {
        if (item is! Map) continue;
        final status = (item['s'] ?? item['status'] ?? '').toString();
        final readiness = (item['r'] ?? item['readiness'] ?? '').toString();
        final transid = (item['transid'] ?? item['id'] ?? '').toString();
        final cleanTid = transid.replaceAll(RegExp(r'\D'), '');

        if ((status == 'pending' || readiness == 'قيد الانتظار') && cleanTid.length >= 8) {
          final sName = (item['op'] ?? item['t'] ?? 'عملية سداد').toString();
          final itemCat = (item['cat'] ?? item['category'] ?? item['type'] ?? '').toString();
          if (sName.contains('تغذية') ||
              sName.contains('إيداع') ||
              itemCat.contains('إيداع') ||
              itemCat.contains('deposit')) {
            continue;
          }

          final date = _transactionDate(Map<String, dynamic>.from(item));
          if (now.difference(date).inSeconds < 15) continue;

          try {
            final statusRes = await TelecomApiService.instance.queryStatus(cleanTid);
            final amt = (item['a'] ?? item['amount'] ?? 0) is num
                ? ((item['a'] ?? item['amount']) as num).toDouble()
                : double.tryParse((item['a'] ?? item['amount'] ?? 0).toString()) ?? 0.0;
            final opId = (item['id'] ?? item['operationId'] ?? cleanTid).toString();

            if (statusRes.isSuccess) {
              await updateTransactionStatus(
                transId: cleanTid,
                operationId: opId,
                status: 'completed',
                readiness: 'جاهز',
                notes: statusRes.resultDesc.isNotEmpty ? statusRes.resultDesc : 'تم التنفيذ بنجاح',
                preparationDate: DateTime.now(),
                notifyUser: true,
              );
            } else if (statusRes.isFailed) {
              final reason = statusRes.resultDesc.isNotEmpty
                  ? statusRes.resultDesc
                  : (statusRes.raw['message']?.toString() ?? 'فشلت العملية لدى المزود');
              await refundFailedTransaction(
                transId: cleanTid,
                operationId: opId,
                amount: amt,
                reason: reason,
                serviceName: sName,
                notifyUser: true,
              );
            }
          } catch (_) {}
        }
      }
    } catch (_) {
    } finally {
      _isReconciling = false;
    }
  }

  Future<List<Map<String, dynamic>>> fetchAllUserTransactions() async {
    final user = _auth.currentUser;
    if (user == null) {
      return <Map<String, dynamic>>[];
    }

    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('transactions')
          .doc('history')
          .get();

      if (snapshot.exists && snapshot.data() != null) {
        final data = snapshot.data()!;
        final rawList = data['list'];
        if (rawList is List && rawList.isNotEmpty) {
          final transactions = <Map<String, dynamic>>[];
          for (final item in rawList) {
            if (item is Map) {
              try {
                final norm = _normalizeTransaction(item);
                if (norm.isNotEmpty) transactions.add(norm);
              } catch (_) {}
            }
          }

          transactions.sort((left, right) {
            final rightDate = _transactionDate(right);
            final leftDate = _transactionDate(left);
            final cmp = rightDate.compareTo(leftDate);
            if (cmp != 0) return cmp;
            return (right['id']?.toString() ?? '')
                .compareTo(left['id']?.toString() ?? '');
          });

          return transactions;
        }
      }
    } catch (_) {}

    return <Map<String, dynamic>>[];
  }

  Future<void> updateTransactionStatus({
    required String transId,
    String? operationId,
    required String status,
    DateTime? preparationDate,
    String? serviceName,
    num? amount,
    String? readiness,
    String? notes,
    String? note,
    Map<String, dynamic>? extraUpdates,
    bool notifyUser = false,
  }) async {
    final user = _auth.currentUser;
    if (user == null) return;
    final opId = operationId ?? transId;

    final historyRef = _firestore
        .collection('users')
        .doc(user.uid)
        .collection('transactions')
        .doc('history');

    bool wasUpdated = false;
    String detectedService = serviceName ?? 'عملية سداد';
    num detectedAmount = amount ?? 0;

    try {
      final snap = await historyRef.get();
      if (snap.exists && snap.data()?['list'] is List) {
        final list = List<dynamic>.from(snap.data()!['list'] as List);
        for (int i = 0; i < list.length; i++) {
          final item = list[i];
          if (item is Map) {
            final id = item['id']?.toString() ?? '';
            final rcpt = item['rcpt']?.toString() ?? '';
            final tid = item['transid']?.toString() ?? '';
            if (id == opId || id == transId || rcpt == opId || rcpt == transId || (tid.isNotEmpty && tid == transId)) {
              final updatedItem = Map<String, dynamic>.from(item);
              final oldStatus = updatedItem['s']?.toString() ?? '';
              updatedItem['s'] = status;
              updatedItem['r'] = readiness ??
                  ((status == 'completed' || status == 'جاهز')
                      ? 'جاهز'
                      : (status == 'pending' ? 'قيد الانتظار' : 'غير جاهز'));
              final finalNote = note ?? notes;
              if (finalNote != null && finalNote.isNotEmpty) {
                updatedItem['note'] = finalNote;
              }
              if (preparationDate != null) {
                updatedItem['pd'] = preparationDate.toIso8601String();
              }
              if (extraUpdates != null) {
                extraUpdates.forEach((k, v) {
                  if (v != null) updatedItem[k] = v;
                });
              }
              list[i] = updatedItem;
              wasUpdated = true;
              if (serviceName == null && updatedItem['t'] != null) {
                detectedService = updatedItem['t'].toString();
              }
              if (amount == null && updatedItem['a'] is num) {
                detectedAmount = updatedItem['a'] as num;
              }

              final isDeposit = detectedService.contains('تغذية') ||
                  detectedService.contains('إيداع') ||
                  (updatedItem['cat'] ?? '').toString().contains('إيداع') ||
                  (updatedItem['type'] ?? '').toString().contains('deposit');

              if (notifyUser && oldStatus == 'pending' && (status == 'completed' || status == 'جاهز') && !isDeposit) {
                unawaited(NotificationService.instance.notifyOperationCompleted(
                  user.uid,
                  operationId: opId.isNotEmpty ? opId : transId,
                  serviceName: detectedService,
                  amount: detectedAmount > 0 ? detectedAmount : null,
                ));
              }
              break;
            }
          }
        }
        if (wasUpdated) {
          await historyRef.update({
            'list': list,
            'lastUpdated': FieldValue.serverTimestamp(),
          });
        }
      }
    } catch (e) {
      debugPrint('Error updating transaction in history: $e');
    }

    try {
      final txCollection = _firestore
          .collection('users')
          .doc(user.uid)
          .collection('transactions');

      final query = await txCollection
          .where('operationId', isEqualTo: opId)
          .limit(1)
          .get();

      if (query.docs.isNotEmpty) {
        await query.docs.first.reference.update({
          'status': status,
          'readiness': readiness ?? (status == 'completed' ? 'جاهز' : (status == 'pending' ? 'قيد الانتظار' : 'غير جاهز')),
          if (notes != null && notes.isNotEmpty) 'notes': notes,
          if (preparationDate != null)
            'preparationDate': Timestamp.fromDate(preparationDate),
        });
        return;
      }

      final query2 = await txCollection
          .where('transid', isEqualTo: transId)
          .limit(1)
          .get();

      if (query2.docs.isNotEmpty) {
        await query2.docs.first.reference.update({
          'status': status,
          'readiness': readiness ?? (status == 'completed' ? 'جاهز' : (status == 'pending' ? 'قيد الانتظار' : 'غير جاهز')),
          if (notes != null && notes.isNotEmpty) 'notes': notes,
          if (preparationDate != null)
            'preparationDate': Timestamp.fromDate(preparationDate),
        });
      }
    } catch (_) {}
  }

  Future<void> refundFailedTransaction({
    required String transId,
    String? operationId,
    required double amount,
    required String reason,
    String? serviceName,
    bool notifyUser = false,
  }) async {
    final user = _auth.currentUser;
    if (user == null) return;
    final opId = operationId ?? transId;

    final userRef = _firestore.collection('users').doc(user.uid);
    final historyRef = userRef.collection('transactions').doc('history');
    String detectedService = serviceName ?? 'عملية سداد';

    await _firestore.runTransaction((transaction) async {
      final userSnap = await transaction.get(userRef);
      final historySnap = await transaction.get(historyRef);

      if (!userSnap.exists) return;

      final currentBalance =
          (userSnap.data()?['balance'] as num?)?.toDouble() ?? 0.0;
      final newBalance = currentBalance + amount;

      transaction.update(userRef, {'balance': newBalance});

      if (historySnap.exists && historySnap.data()?['list'] is List) {
        final list = List<dynamic>.from(historySnap.data()!['list'] as List);
        bool found = false;
        for (int i = 0; i < list.length; i++) {
          final item = list[i];
          if (item is Map) {
            final id = item['id']?.toString() ?? '';
            final rcpt = item['rcpt']?.toString() ?? '';
            final tid = item['transid']?.toString() ?? '';
            if (id == opId ||
                id == transId ||
                rcpt == opId ||
                rcpt == transId ||
                (tid.isNotEmpty && tid == transId)) {
              final updatedItem = Map<String, dynamic>.from(item);
              updatedItem['s'] = 'failed';
              updatedItem['r'] = 'غير جاهز';
              final oldNote = updatedItem['note']?.toString() ?? '';
              updatedItem['note'] = oldNote.isNotEmpty
                  ? '$oldNote - تعذر التنفيذ: $reason'
                  : 'تعذر التنفيذ: $reason';
              updatedItem['nb'] = newBalance;
              list[i] = updatedItem;
              found = true;
              if (serviceName == null && updatedItem['t'] != null) {
                detectedService = updatedItem['t'].toString();
              }
              break;
            }
          }
        }
        if (found) {
          transaction.update(historyRef, {
            'list': list,
            'lastUpdated': FieldValue.serverTimestamp(),
          });
        }
      }
    });

    try {
      final txCollection = userRef.collection('transactions');
      final query = await txCollection
          .where('operationId', isEqualTo: opId)
          .limit(1)
          .get();

      if (query.docs.isNotEmpty) {
        await query.docs.first.reference.update({
          'status': 'failed',
          'readiness': 'غير جاهز',
          'failureReason': reason,
        });
      } else {
        final query2 = await txCollection
            .where('transid', isEqualTo: transId)
            .limit(1)
            .get();
        if (query2.docs.isNotEmpty) {
          await query2.docs.first.reference.update({
            'status': 'failed',
            'readiness': 'غير جاهز',
            'failureReason': reason,
          });
        }
      }
    } catch (_) {}

    if (notifyUser) {
      try {
        unawaited(NotificationService.instance.notifyOperationFailed(
          user.uid,
          operationId: opId,
          serviceName: detectedService,
          amount: amount,
          reason: reason,
        ));
      } catch (_) {}
    }
  }

  Future<void> refundAndFailTransaction({
    required String transId,
    required double amount,
    required String reason,
    String? serviceName,
  }) => refundFailedTransaction(
    transId: transId,
    amount: amount,
    reason: reason,
    serviceName: serviceName,
  );

  Future<void> deductBalanceAndRecordTransaction({
    required double amount,
    required String transactionType,
    Map<String, dynamic> extraData = const {},
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('يجب تسجيل الدخول لتنفيذ هذه العملية.');
    }
    if (amount <= 0) {
      throw StateError('مبلغ العملية غير صالح.');
    }

    final userRef = _firestore.collection('users').doc(user.uid);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(userRef);
      if (!snapshot.exists) {
        throw StateError('بيانات الحساب غير موجودة.');
      }
      final data = snapshot.data() ?? {};
      final currentBalance = (data['balance'] as num?)?.toDouble() ?? 0.0;

      if (currentBalance < amount || currentBalance <= 0) {
        throw StateError(
          'رصيدك الحالي (${currentBalance.toStringAsFixed(2)} ريال) لا يكفي لتنفيذ العملية بقيمة (${amount.toStringAsFixed(2)} ريال). يرجى شحن الرصيد أولاً.',
        );
      }

      final newBalance = currentBalance - amount;
      transaction.update(userRef, {
        'balance': newBalance,
      });

      final historyRef = userRef.collection('transactions').doc('history');
      final txId = (extraData['transactionId'] ?? extraData['operationId'] ?? (10000000 + Random().nextInt(90000000))).toString();
      final status = (extraData['status'] ?? 'completed').toString();
      final readiness = (extraData['readiness'] ??
              ((status == 'completed' || status == 'جاهز')
                  ? 'جاهز'
                  : (status == 'pending' ? 'قيد الانتظار' : 'غير جاهز')))
          .toString();
      final historyEntry = <String, dynamic>{
        'id': txId,
        't': transactionType,
        'a': amount,
        'pb': currentBalance,
        'nb': newBalance,
        'd': DateTime.now().toIso8601String(),
        's': status,
        'r': readiness,
        if (extraData['recipientName']?.toString().isNotEmpty == true)
          'recipientName': extraData['recipientName'].toString(),
        if (extraData['subscriberName']?.toString().isNotEmpty == true)
          'subscriberName': extraData['subscriberName'].toString(),
        if (extraData['recipientAccount']?.toString().isNotEmpty == true)
          'recipientAccount': extraData['recipientAccount'].toString(),
        if (extraData['senderName']?.toString().isNotEmpty == true)
          'senderName': extraData['senderName'].toString(),
        if ((extraData['operationType'] ?? extraData['operatorName'])?.toString().isNotEmpty == true)
          'op': (extraData['operationType'] ?? extraData['operatorName']).toString(),
        if ((extraData['networkName'] ?? extraData['network'])?.toString().isNotEmpty == true)
          'net': (extraData['networkName'] ?? extraData['network']).toString(),
        if ((extraData['itemType'] ?? extraData['className'] ?? extraData['category'])?.toString().isNotEmpty == true)
          'cat': (extraData['itemType'] ?? extraData['className'] ?? extraData['category']).toString(),
        if ((extraData['cardNumber'] ?? extraData['card'])?.toString().isNotEmpty == true)
          'card': (extraData['cardNumber'] ?? extraData['card']).toString(),
        if ((extraData['cardPassword'] ?? extraData['pwd'] ?? extraData['password'])?.toString().isNotEmpty == true)
          'pwd': (extraData['cardPassword'] ?? extraData['pwd'] ?? extraData['password']).toString(),
        if ((extraData['phone'] ?? extraData['targetPhone'] ?? extraData['targetNumber'] ?? extraData['recipientPhoneNumber'])?.toString().isNotEmpty == true)
          'ph': (extraData['phone'] ?? extraData['targetPhone'] ?? extraData['targetNumber'] ?? extraData['recipientPhoneNumber']).toString(),
        if ((extraData['notes'] ?? extraData['note'])?.toString().isNotEmpty == true)
          'note': (extraData['notes'] ?? extraData['note']).toString(),
        if (extraData['receiptNumber']?.toString().isNotEmpty == true && extraData['receiptNumber'].toString() != txId)
          'rcpt': extraData['receiptNumber'].toString(),
        if (extraData['transid']?.toString().isNotEmpty == true)
          'transid': extraData['transid'].toString(),
      };
      transaction.set(historyRef, {
        'lastUpdated': FieldValue.serverTimestamp(),
        'schema': 'compact_v1',
        'list': FieldValue.arrayUnion([historyEntry]),
      }, SetOptions(merge: true));
    });

    try {
      if (transactionType.contains('تحويل') || transactionType.contains('حوالة')) {
        final recipient = extraData['recipientName'] ??
            extraData['targetAccount'] ??
            extraData['recipient'] ??
            extraData['phone'] ??
            '';
        unawaited(NotificationService.instance.notifyTransfer(
          user.uid,
          amount: amount,
          recipient: recipient.toString(),
        ));
      }
    } catch (_) {}
  }

  DateTime _transactionDate(Map<String, dynamic> transaction) {
    for (final field in ['d', 'transactionDate', 'timestamp', 'createdAt', 'date']) {
      final value = transaction[field];
      if (value == null) continue;
      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
      if (value is num) {
        final n = value.toInt();
        if (n < 10000000000) {
          return DateTime.fromMillisecondsSinceEpoch(n * 1000);
        }
        return DateTime.fromMillisecondsSinceEpoch(n);
      }
      if (value is Map) {
        final secs = value['_seconds'] ?? value['seconds'];
        if (secs is num) {
          return DateTime.fromMillisecondsSinceEpoch((secs * 1000).toInt());
        }
      }
      if (value is String) {
        final parsed = DateTime.tryParse(value);
        if (parsed != null) return parsed;
        final match = RegExp(r'seconds=(\d+)').firstMatch(value);
        if (match != null) {
          final secs = int.tryParse(match.group(1)!);
          if (secs != null) {
            return DateTime.fromMillisecondsSinceEpoch(secs * 1000);
          }
        }
      }
      try {
        if (value.runtimeType.toString().contains('Timestamp')) {
          return (value as dynamic).toDate();
        }
      } catch (_) {}
    }
    return DateTime.now();
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) {
      throw StateError('يجب تسجيل الدخول لتغيير كلمة المرور.');
    }

    final cred = EmailAuthProvider.credential(
      email: user.email!,
      password: currentPassword.trim(),
    );

    await user.reauthenticateWithCredential(cred);

    await user.updatePassword(newPassword.trim());

    final hasBio = await BiometricService.instance.hasSavedPassword();
    if (hasBio) {
      final creds = await BiometricService.instance.getSavedCredentials();
      if (creds != null) {
        await BiometricService.instance.saveCredentials(
          creds['user']!,
          newPassword.trim(),
          email: creds['email'],
        );
      }
    }
  }

  Future<void> unbindCurrentDevice() async {
    final uid = _auth.currentUser?.uid;
    if (uid != null) {
      try {
        final devId = await DeviceService.instance.getDeviceId();
        await DeviceService.instance.removeDevice(uid, devId);
      } catch (_) {}
    }
    await BiometricService.instance.clearSavedCredentials();
    await BiometricService.instance.setBiometricEnabled(false);
    await BiometricService.instance.setTransactionBiometricEnabled(false);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_cachedProfileKey);
    await signOut();
  }

  Future<void> signOut() async {
    _isOfflineLoggedIn = false;
    _offlineProfile = null;
    await _auth.signOut();
    _notifyAuthState();
  }
}

