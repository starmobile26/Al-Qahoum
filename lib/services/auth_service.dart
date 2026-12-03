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

class DeviceVerificationRequiredException implements Exception {
  final Map<String, dynamic> details;
  DeviceVerificationRequiredException(this.details);

  @override
  String toString() =>
      (details['reason'] as String?) ??
      'لا تمتلك ترخيص للجهاز المستخدم، يرجى تأكيد الجهاز للمتابعة.';
}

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
  bool _isSigningIn = false;
  bool _pendingDeviceVerification = false;

  void _init() {
    _auth.authStateChanges().listen((_) {
      if (!_isSigningIn) {
        _notifyAuthState();
      }
    });
    _notifyAuthState();
  }

  bool _isDeletingAccount = false;
  bool get isDeletingAccount => _isDeletingAccount;

  void markAccountDeleting() {
    _isDeletingAccount = true;
  }

  void _notifyAuthState() {
    if (!_authStateController.isClosed) {
      _authStateController.add(isLoggedIn);
    }
  }

  Stream<bool> get authStateChanges => _authStateController.stream;

  bool get isLoggedIn =>
      _isOfflineLoggedIn ||
      (!_isSigningIn && !_pendingDeviceVerification && _auth.currentUser != null);

  Future<void> completePendingDeviceVerification() async {
    _pendingDeviceVerification = false;
    final user = _auth.currentUser;
    if (user != null) {
      try {
        await _ensureUserProfile(user);
      } catch (e) {
        if (e.toString().contains('تم حذف الحساب')) {
          rethrow;
        }
        debugPrint('Non-fatal _ensureUserProfile error: $e');
      }
      unawaited(NotificationService.instance.syncUserFcmToken(user.uid));
    }
    _notifyAuthState();
  }

  Future<void> cancelPendingDeviceVerification() async {
    _pendingDeviceVerification = false;
    await _auth.signOut();
    _notifyAuthState();
  }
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
        'email': email ?? (user.contains('@') ? user : '$user@wefaq.com'),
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
    return '$trimmed@wefaq.com';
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
      } catch (_) {}
    }

    _isSigningIn = true;
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password.trim(),
      );
      final user = credential.user;
      if (user != null) {
        final authCheck =
            await DeviceService.instance.checkDeviceAuthorization(user.uid);
        if (authCheck['allowed'] != true) {
          if (authCheck['status'] == 'pending') {
            _pendingDeviceVerification = true;
            throw DeviceVerificationRequiredException(authCheck);
          }
          await _auth.signOut();
          final reason = (authCheck['reason'] as String?) ??
              'جهاز غير مصرح به. تم إرسال طلب اعتماد لجهازك الرئيسي';
          throw StateError(reason);
        }

        try {
          await _ensureUserProfile(user);
        } catch (e) {
          // If the account was deleted by admin, _ensureUserProfile already signed out -> rethrow
          if (e.toString().contains('تم حذف الحساب')) {
            rethrow;
          }
          // Transient Firestore/network error should not leave the user stuck on login screen
          debugPrint('Non-fatal _ensureUserProfile error during signIn: $e');
        }
        unawaited(NotificationService.instance.syncUserFcmToken(user.uid));
      }
    } finally {
      _isSigningIn = false;
      _notifyAuthState();
    }
  }

  Future<Map<String, dynamic>> _ensureUserProfile(User user) async {
    if (_isDeletingAccount) return {};
    final userRef = _firestore.collection('users').doc(user.uid);
    final snapshot = await userRef.get();
    if (!snapshot.exists) {
      if (_isDeletingAccount) return {};
      if (await _hasCompletedDeletion(user.uid)) {
        _isOfflineLoggedIn = false;
        _offlineProfile = null;
        await _auth.signOut();
        _notifyAuthState();
        throw StateError('تم حذف الحساب من الإدارة.');
      }
      final email = user.email ?? '';
      final phone = email.endsWith('@wefaq.com')
          ? email.substring(0, email.length - '@wefaq.com'.length)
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

  Future<bool> _hasCompletedDeletion(String uid) async {
    final snapshot =
        await _firestore.collection('deleted_accounts').doc('archive').get();
    final requests = snapshot.data()?['list'];
    if (requests is! List) return false;

    return requests.any((item) {
      if (item is! Map) return false;
      final status = item['status']?.toString();
      return item['userId']?.toString() == uid &&
          (status == 'deleting' || status == 'deleted');
    });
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
    _isSigningIn = true;
    try {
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
    } finally {
      _isSigningIn = false;
      _notifyAuthState();
    }
  }

  Future<Map<String, dynamic>?> findUserByPhoneOrAccount(
      String phoneOrAccount) async {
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

  /// Checks whether a user with the same phone number or full name already exists.
  /// Returns a friendly Arabic error message if a duplicate is found, or null otherwise.
  Future<String?> checkDuplicateSignup({
    required String fullName,
    required String phoneNumber,
  }) async {
    final cleanPhone = phoneNumber.trim();
    final cleanName = fullName.replaceAll(RegExp(r'\s+'), ' ').trim();
    final email = _formatEmail(cleanPhone);

    try {
      final results = await Future.wait([
        _firestore
            .collection('users')
            .where('phoneNumber', isEqualTo: cleanPhone)
            .limit(1)
            .get(),
        _firestore
            .collection('users')
            .where('email', isEqualTo: email)
            .limit(1)
            .get(),
        _firestore
            .collection('users')
            .where('fullName', isEqualTo: cleanName)
            .limit(1)
            .get(),
        _firestore
            .collection('users')
            .where('name', isEqualTo: cleanName)
            .limit(1)
            .get(),
      ]);

      if (results[0].docs.isNotEmpty || results[1].docs.isNotEmpty) {
        return 'رقم الجوال هذا مسجل لدينا مسبقاً، يمكنك تسجيل الدخول مباشرة أو استخدام خيار استعادة كلمة المرور.';
      }
      if (results[2].docs.isNotEmpty || results[3].docs.isNotEmpty) {
        return 'يوجد حساب مسجل بهذا الاسم مسبقاً، يرجى التأكد من الاسم أو تسجيل الدخول إذا كان الحساب تابعاً لك.';
      }
    } catch (e) {
      debugPrint('checkDuplicateSignup error: $e');
    }
    return null;
  }

  Future<void> resetPasswordAndSignIn({
    required String phoneOrAccount,
    required String newPassword,
    String? uid,
    String? otpCode,
    String? otpToken,
    String? smsPhone,
  }) async {
    final cleanPhone = phoneOrAccount.trim();
    final cleanPass = newPassword.trim();
    var email = _formatEmail(cleanPhone);
    String targetUid = uid ?? '';

    final userDoc = await findUserByPhoneOrAccount(cleanPhone);
    if (userDoc != null) {
      if (targetUid.isEmpty) {
        targetUid = (userDoc['uid'] ?? userDoc['docId'] ?? '').toString();
      }
      if (userDoc['email'] != null &&
          userDoc['email'].toString().trim().isNotEmpty) {
        email = userDoc['email'].toString().trim();
      }
    }

    bool passwordUpdated = false;
    String? serverError;

    try {
      final res = await http
          .post(
            Uri.parse('https://wefaq2.vercel.app/api/webhook'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'action': 'admin_reset_password',
              'uid': targetUid,
              'email': email,
              'phone': (smsPhone != null && smsPhone.trim().isNotEmpty)
                  ? smsPhone.trim()
                  : cleanPhone,
              'newPassword': cleanPass,
              if (otpCode != null && otpCode.isNotEmpty) 'otpCode': otpCode,
              if (otpToken != null && otpToken.isNotEmpty) 'otpToken': otpToken,
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (res.statusCode >= 200 && res.statusCode < 300) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map && decoded['success'] == true) {
          passwordUpdated = true;
          if (decoded['uid'] != null && decoded['uid'].toString().isNotEmpty) {
            targetUid = decoded['uid'].toString();
          }
          if (decoded['email'] != null &&
              decoded['email'].toString().trim().isNotEmpty) {
            email = decoded['email'].toString().trim();
          }
        } else if (decoded is Map && decoded['message'] != null) {
          serverError = decoded['message'].toString();
        }
      } else {
        try {
          final decoded = jsonDecode(res.body);
          if (decoded is Map && decoded['message'] != null) {
            serverError = decoded['message'].toString();
          }
        } catch (_) {}
      }
    } catch (e) {
      serverError = e.toString();
    }

    if (!passwordUpdated &&
        _auth.currentUser != null &&
        (_auth.currentUser!.uid == targetUid || targetUid.isEmpty)) {
      try {
        await _auth.currentUser!.updatePassword(cleanPass);
        passwordUpdated = true;
      } catch (_) {}
    }

    if (!passwordUpdated) {
      throw StateError(
        serverError != null && serverError.isNotEmpty
            ? 'تعذر تحديث كلمة المرور في الخادم ($serverError)'
            : 'تعذر تحديث كلمة المرور في الخادم، يرجى المحاولة مرة أخرى.',
      );
    }

    if (targetUid.isNotEmpty) {
      try {
        await _firestore.collection('users').doc(targetUid).set({
          'passwordLastReset': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (_) {}
    }

    // Sign in directly to the real Firebase Auth account using its resolved email
    _isOfflineLoggedIn = false;
    _offlineProfile = null;
    await signIn(emailOrPhone: email, password: cleanPass);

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
          !RegExp(r'^15\d{7}$')
              .hasMatch(profile['accountNumber']?.toString() ?? '')) {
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
        !RegExp(r'^15\d{7}$')
            .hasMatch(profile['accountNumber']?.toString() ?? '')) {
      return _ensureUserProfile(user);
    }
    unawaited(cacheUserProfile(profile));
    return profile;
  }

  Map<String, dynamic> _normalizeTransaction(Map raw) {
    final m = Map<String, dynamic>.from(raw);
    final id = (m['id'] ??
            m['transactionId'] ??
            m['operationId'] ??
            m['transid'] ??
            '')
        .toString();
    final t = (m['t'] ?? m['transactionType'] ?? m['operationType'] ?? 'عملية')
        .toString();
    final a = m['a'] ?? m['amount'] ?? 0;
    final pb = m['pb'] ?? m['previousBalance'] ?? 0;
    final nb = m['nb'] ?? m['newBalance'] ?? 0;
    final d =
        (m['d'] ?? m['date'] ?? m['transactionDate'] ?? m['createdAt'] ?? '')
            .toString();
    final s = (m['s'] ?? m['status'] ?? 'completed').toString();
    final net = (m['net'] ?? m['network'] ?? m['networkName'] ?? '').toString();
    final cat = (m['cat'] ?? m['category'] ?? m['className'] ?? '').toString();
    final card = (m['card'] ?? m['cardNumber'] ?? '').toString();
    final ph =
        (m['ph'] ?? m['phone'] ?? m['targetPhone'] ?? m['targetNumber'] ?? '')
            .toString();
    final note = (m['note'] ?? m['notes'] ?? '').toString();
    final rcpt =
        (m['rcpt'] ?? m['receiptNumber'] ?? (card.isNotEmpty ? card : id))
            .toString();
    final readiness = (m['r'] ??
            m['readiness'] ??
            ((s == 'completed' || s == 'جاهز')
                ? 'جاهز'
                : (s == 'pending' ? 'قيد الانتظار' : 'غير جاهز')))
        .toString();
    final failReason =
        (m['fail_reason'] ?? m['failureReason'] ?? '').toString();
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

  Stream<List<Map<String, dynamic>>> watchTransactions({int? limit}) {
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
                  if (norm['status'] == 'pending' ||
                      norm['readiness'] == 'قيد الانتظار') {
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
            return (right['id']?.toString() ?? '')
                .compareTo(left['id']?.toString() ?? '');
          });

          if (limit != null && limit > 0 && transactions.length > limit) {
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

        if ((status == 'pending' || readiness == 'قيد الانتظار') &&
            cleanTid.length >= 8) {
          final sName = (item['op'] ?? item['t'] ?? 'عملية سداد').toString();
          final itemCat =
              (item['cat'] ?? item['category'] ?? item['type'] ?? '')
                  .toString();
          if (sName.contains('تغذية') ||
              sName.contains('إيداع') ||
              itemCat.contains('إيداع') ||
              itemCat.contains('deposit')) {
            continue;
          }

          final date = _transactionDate(Map<String, dynamic>.from(item));
          if (now.difference(date).inSeconds < 15) continue;

          try {
            final statusRes =
                await TelecomApiService.instance.queryStatus(cleanTid);
            final amt = (item['a'] ?? item['amount'] ?? 0) is num
                ? ((item['a'] ?? item['amount']) as num).toDouble()
                : double.tryParse(
                        (item['a'] ?? item['amount'] ?? 0).toString()) ??
                    0.0;
            final opId =
                (item['id'] ?? item['operationId'] ?? cleanTid).toString();

            if (statusRes.isSuccess) {
              await updateTransactionStatus(
                transId: cleanTid,
                operationId: opId,
                status: 'completed',
                readiness: 'جاهز',
                notes: statusRes.resultDesc.isNotEmpty
                    ? statusRes.resultDesc
                    : 'تم التنفيذ بنجاح',
                preparationDate: DateTime.now(),
                notifyUser: true,
              );
            } else if (statusRes.isFailed) {
              final reason = statusRes.resultDesc.isNotEmpty
                  ? statusRes.resultDesc
                  : (statusRes.raw['message']?.toString() ??
                      'فشلت العملية لدى المزود');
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

  /// إرجاع آخر عملية منفذة لرقم هاتف أو حساب مستهدف
  Future<Map<String, dynamic>?> getLastTransactionForTarget(
      String target) async {
    final cleanTarget = target.replaceAll(RegExp(r'\D'), '');
    if (cleanTarget.isEmpty) return null;

    final all = await fetchAllUserTransactions();
    for (final tx in all) {
      final category =
          (tx['category'] ?? tx['cat'] ?? '').toString().trim().toLowerCase();
      final type =
          (tx['transactionType'] ?? tx['t'] ?? tx['operationType'] ?? '')
              .toString()
              .toLowerCase();
      final operation = (tx['op'] ?? tx['networkName'] ?? tx['net'] ?? '')
          .toString()
          .toLowerCase();
      final note = (tx['notes'] ?? tx['note'] ?? '').toString().toLowerCase();
      final combined = '$type $operation $category $note';

      final isNotRecharge = combined.contains('تغذية') ||
          combined.contains('إيداع') ||
          combined.contains('ايداع') ||
          combined.contains('تحويل') ||
          combined.contains('استلام') ||
          combined.contains('سحب') ||
          combined.contains('مبلغ تأمين') ||
          combined.contains('نقداً') ||
          combined.contains('كاش') ||
          combined.contains('deposit') ||
          combined.contains('كهرباء') ||
          combined.contains('ماء') ||
          combined.contains('لعبة') ||
          combined.contains('ألعاب');

      final isRecharge = type.contains('شحن') ||
          type.contains('سداد') ||
          type.contains('باقة') ||
          type.contains('فوري') ||
          category.contains('رصيد') ||
          category.contains('باقة') ||
          category.contains('فوري');

      final isSupportedTelecom = const [
        'يمن موبايل',
        'يو',
        'you',
        'سبافون',
        'سبأفون',
        'واي',
        'يمن فورجي',
        'يمن 4g',
        'فورجي',
        'عدن نت',
        'الهاتف الثابت',
        'الانترنت الأرضي',
        'الإنترنت الأرضي',
        'ايمن نت',
        'إيمن نت',
      ].any(operation.contains);

      if (!isRecharge || isNotRecharge || !isSupportedTelecom) {
        continue;
      }

      final phone = (tx['targetPhone'] ??
              tx['recipientPhoneNumber'] ??
              tx['phone'] ??
              tx['ph'] ??
              tx['recipientAccount'] ??
              '')
          .toString()
          .replaceAll(RegExp(r'\D'), '');
      if (phone.isNotEmpty &&
          (phone == cleanTarget ||
              phone.endsWith(cleanTarget) ||
              cleanTarget.endsWith(phone))) {
        return tx;
      }
    }
    return null;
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
            if (id == opId ||
                id == transId ||
                rcpt == opId ||
                rcpt == transId ||
                (tid.isNotEmpty && tid == transId)) {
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

              if (notifyUser &&
                  oldStatus == 'pending' &&
                  (status == 'completed' || status == 'جاهز') &&
                  !isDeposit) {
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
          'readiness': readiness ??
              (status == 'completed'
                  ? 'جاهز'
                  : (status == 'pending' ? 'قيد الانتظار' : 'غير جاهز')),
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
          'readiness': readiness ??
              (status == 'completed'
                  ? 'جاهز'
                  : (status == 'pending' ? 'قيد الانتظار' : 'غير جاهز')),
          if (notes != null && notes.isNotEmpty) 'notes': notes,
          if (preparationDate != null)
            'preparationDate': Timestamp.fromDate(preparationDate),
        });
      }
    } catch (_) {}
  }

  static const _walletApiUrl = 'https://wefaq2.vercel.app/api/wallet';

  Future<Map<String, dynamic>> _callWalletApi(
      Map<String, dynamic> payload) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('يجب تسجيل الدخول لتنفيذ هذه العملية.');
    }
    final idToken = await user.getIdToken();
    if (idToken == null || idToken.isEmpty) {
      throw StateError('تعذر التحقق من جلسة الدخول. يرجى إعادة تسجيل الدخول.');
    }

    final response = await http
        .post(
          Uri.parse(_walletApiUrl),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $idToken',
          },
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 30));

    Map<String, dynamic> data = {};
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        data = decoded;
      }
    } catch (_) {}

    if (response.statusCode >= 400 || data['ok'] != true) {
      final msg = data['error']?.toString();
      throw StateError(
        (msg != null && msg.isNotEmpty)
            ? msg
            : 'تعذر تنفيذ العملية المالية (${response.statusCode}).',
      );
    }
    return data;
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

    String detectedService = serviceName ?? 'عملية سداد';
    final res = await _callWalletApi({
      'action': 'refund',
      'transId': transId,
      'operationId': opId,
      'amount': amount,
      'reason': reason,
      if (serviceName != null) 'serviceName': serviceName,
    });
    if (serviceName == null && res['serviceName'] != null) {
      detectedService = res['serviceName'].toString();
    }
    if (res['alreadyRefunded'] == true) return;

    final userRef = _firestore.collection('users').doc(user.uid);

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
  }) =>
      refundFailedTransaction(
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

    await _callWalletApi({
      'action': 'deduct',
      'amount': amount,
      'transactionType': transactionType,
      'extraData': extraData,
    });

    try {
      if (transactionType.contains('تحويل') ||
          transactionType.contains('حوالة')) {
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

  Future<Map<String, dynamic>> transferToSubscriber({
    required double amount,
    required String recipientUid,
    required String recipientAccount,
    required String recipientName,
    required String recipientPhone,
    required String note,
    required String opId,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('يجب تسجيل الدخول لتنفيذ هذه العملية.');
    }
    if (amount <= 0) {
      throw StateError('مبلغ التحويل غير صالح.');
    }
    if (recipientUid.trim().isEmpty) {
      throw StateError('تعذر تحديد حساب المستلم.');
    }

    final result = await _callWalletApi({
      'action': 'transfer',
      'amount': amount,
      'recipientUid': recipientUid.trim(),
      'recipientAccount': recipientAccount,
      'recipientName': recipientName,
      'recipientPhone': recipientPhone,
      'note': note,
      'opId': opId,
    });

    try {
      unawaited(NotificationService.instance.notifyTransfer(
        user.uid,
        amount: amount,
        recipient: recipientName.isNotEmpty ? recipientName : recipientAccount,
      ));
    } catch (_) {}

    return result;
  }

  DateTime _transactionDate(Map<String, dynamic> transaction) {
    for (final field in [
      'd',
      'transactionDate',
      'timestamp',
      'createdAt',
      'date'
    ]) {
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
