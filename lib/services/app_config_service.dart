import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppUpdateResult {
  final bool isRequired;
  final String latestVersion;
  final String title;
  final String message;
  final String playStoreUrl;

  const AppUpdateResult({
    required this.isRequired,
    required this.latestVersion,
    required this.title,
    required this.message,
    required this.playStoreUrl,
  });
}

class AppConfigService {
  AppConfigService._();
  static final AppConfigService instance = AppConfigService._();

  static const String currentAppVersion = '1.0.0';

  static final ValueNotifier<AppUpdateResult?> updateNotifier = ValueNotifier<AppUpdateResult?>(null);

  static const String _kLocalConfigKey = 'cached_app_config_json_v1';

  Map<String, dynamic>? _cachedConfig;
  Map<String, dynamic>? get cachedConfig => _cachedConfig;
  DateTime? _lastFetchTime;
  bool _localLoaded = false;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _configSubscription;

  void startRealtimeListener() {
    if (_configSubscription != null) return;

    _loadFromLocal();

    _configSubscription = FirebaseFirestore.instance
        .collection('Lineage')
        .doc('app_config')
        .snapshots()
        .listen(
      (snapshot) {
        if (snapshot.exists && snapshot.data() != null) {
          final decoded = Map<String, dynamic>.from(snapshot.data()!);
          _cachedConfig = decoded;
          _lastFetchTime = DateTime.now();
          _localLoaded = true;
          unawaited(_saveToLocal(decoded));

          final updateCheck = parseUpdateResult(decoded);
          updateNotifier.value = updateCheck;
        }
      },
      onError: (e) {
        debugPrint('AppConfigService realtime stream error: $e');
      },
    );
  }

  Future<void> _saveToLocal(Map<String, dynamic> config) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kLocalConfigKey, jsonEncode(config));
    } catch (e) {
      debugPrint('Error saving app_config to local storage: $e');
    }
  }

  Future<void> loadFromLocal() async {
    await _loadFromLocal();
  }

  Future<void> _loadFromLocal() async {
    if (_localLoaded && _cachedConfig != null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedStr = prefs.getString(_kLocalConfigKey);
      if (savedStr != null && savedStr.isNotEmpty) {
        final decoded = jsonDecode(savedStr);
        if (decoded is Map<String, dynamic>) {
          _cachedConfig = decoded;
          _localLoaded = true;
        }
      }
    } catch (e) {
      debugPrint('Error loading app_config from local storage: $e');
    }
  }

  Future<Map<String, dynamic>?> fetchLiveConfig({
    bool force = false,
    Duration timeout = const Duration(seconds: 4),
  }) async {
    startRealtimeListener();

    if (_cachedConfig == null) {
      await _loadFromLocal();
    }

    if (!force &&
        _cachedConfig != null &&
        _lastFetchTime != null &&
        DateTime.now().difference(_lastFetchTime!).inSeconds < 2) {
      return _cachedConfig;
    }

    try {
      final doc = await FirebaseFirestore.instance
          .collection('Lineage')
          .doc('app_config')
          .get()
          .timeout(timeout);

      if (doc.exists && doc.data() != null) {
        final decoded = Map<String, dynamic>.from(doc.data()!);
        _cachedConfig = decoded;
        _lastFetchTime = DateTime.now();
        _localLoaded = true;
        unawaited(_saveToLocal(decoded));

        final updateCheck = parseUpdateResult(decoded);
        updateNotifier.value = updateCheck;
        return _cachedConfig;
      }
    } catch (e) {
      debugPrint('AppConfigService fetch from Firebase Lineage error (using fallback): $e');
    }

    return _cachedConfig;
  }

  AppUpdateResult parseUpdateResult(Map<String, dynamic> config) {
    if (config['app_update'] is! Map) {
      return const AppUpdateResult(
        isRequired: false,
        latestVersion: currentAppVersion,
        title: '',
        message: '',
        playStoreUrl: '',
      );
    }

    final updateData = config['app_update'] as Map<String, dynamic>;
    final String latestVersion = (updateData['latest_version'] ?? currentAppVersion).toString().trim();
    final String title = updateData['title'] ?? 'تحديث إلزامي جديد متوفر';
    final String message = updateData['message'] ??
        'يرجى تحديث التطبيق إلى الإصدار الأخير لمتابعة استخدامه والتمتع بأحدث الميزات والأمان.';
    final String playStoreUrl = updateData['play_store_url'] ??
        'https://play.google.com/store/apps/details?id=com.alqahoum.app';

    final isNewer = _isVersionNewer(latestVersion, currentAppVersion);
    final bool forceUpdateFlag = updateData['force_update'] == true;
    final isRequired = isNewer || (forceUpdateFlag && latestVersion != currentAppVersion);

    return AppUpdateResult(
      isRequired: isRequired,
      latestVersion: latestVersion,
      title: title,
      message: message,
      playStoreUrl: playStoreUrl,
    );
  }

  Future<AppUpdateResult> checkAppUpdate() async {
    final config = await fetchLiveConfig(force: true);
    if (config == null) {
      if (_cachedConfig != null) {
        final res = parseUpdateResult(_cachedConfig!);
        updateNotifier.value = res;
        return res;
      }
      const fallback = AppUpdateResult(
        isRequired: false,
        latestVersion: currentAppVersion,
        title: '',
        message: '',
        playStoreUrl: '',
      );
      updateNotifier.value = fallback;
      return fallback;
    }

    final res = parseUpdateResult(config);
    updateNotifier.value = res;
    return res;
  }

  String? get currentUserPhone {
    final user = FirebaseAuth.instance.currentUser;
    final phone = user?.phoneNumber ?? user?.email ?? '';
    final clean = phone.replaceAll(RegExp(r'[^0-9]'), '');
    return clean.isEmpty ? null : clean;
  }

  double getRateForService({
    required String serviceKey,
    String? userPhone,
  }) {
    final config = _cachedConfig;
    if (config == null) return 0.0;

    final phone = userPhone ?? currentUserPhone;

    final candidateKeys = <String>[serviceKey];
    if (serviceKey == 'local_networks' || serviceKey == 'wifi' || serviceKey == 'networks') {
      candidateKeys.addAll(['wifi', 'local_networks', 'networks']);
    } else if (serviceKey == 'alwadi' || serviceKey == 'wadi') {
      candidateKeys.addAll(['alwadi', 'wadi']);
    } else if (serviceKey == 'electricity' || serviceKey == 'khrba' || serviceKey == 'electric') {
      candidateKeys.addAll(['electricity', 'khrba', 'electric']);
    } else if (serviceKey == 'water' || serviceKey == 'maa') {
      candidateKeys.addAll(['water', 'maa']);
    }

    if (phone != null && config['custom_rates'] is Map) {
      final customRates = config['custom_rates'] as Map<String, dynamic>;
      for (final entry in customRates.entries) {
        final keyClean = entry.key.replaceAll(RegExp(r'[^0-9]'), '');
        if (keyClean.isNotEmpty && phone.endsWith(keyClean)) {
          final userRules = entry.value;
          if (userRules is Map) {
            for (final k in candidateKeys) {
              if (userRules.containsKey(k)) {
                final rateVal = (userRules[k] as num?)?.toDouble();
                if (rateVal != null) return rateVal;
              }
            }
          }
        }
      }
    }

    if (phone != null && config['vip_numbers'] is List) {
      final vipList = config['vip_numbers'] as List;
      final isVip = vipList.any((vip) {
        final vipClean = vip.toString().replaceAll(RegExp(r'[^0-9]'), '');
        return vipClean.isNotEmpty && phone.endsWith(vipClean);
      });

      if (isVip && config['vip_rates'] is Map) {
        final vipRates = config['vip_rates'] as Map<String, dynamic>;
        for (final k in candidateKeys) {
          if (vipRates.containsKey(k)) {
            final rateVal = (vipRates[k] as num?)?.toDouble();
            if (rateVal != null) return rateVal;
          }
        }
      }
    }

    if (config['rates'] is Map) {
      final rates = config['rates'] as Map<String, dynamic>;
      for (final k in candidateKeys) {
        if (rates.containsKey(k)) {
          final rateVal = (rates[k] as num?)?.toDouble();
          if (rateVal != null) return rateVal;
        }
      }
    }

    return 0.0;
  }

  double calculateFinalAmount({
    required double baseAmount,
    required String serviceKey,
    String? userPhone,
  }) {
    final rate = getRateForService(
      serviceKey: serviceKey,
      userPhone: userPhone,
    );

    if (rate <= 0) {
      return baseAmount;
    }

    return (baseAmount * rate);
  }

  String formatRateDisplay(double rate) {
    if (rate <= 0) return '0%';
    if (rate == rate.roundToDouble()) {
      return '${rate.toInt()}%';
    }
    return '${rate.toStringAsFixed(1)}%';
  }

  bool _isVersionNewer(String remote, String local) {
    try {
      final rStr = remote.trim().toLowerCase().replaceAll('v', '');
      final lStr = local.trim().toLowerCase().replaceAll('v', '');

      final rBase = rStr.split('+').first.trim();
      final lBase = lStr.split('+').first.trim();

      final remoteParts = rBase.split('.').map((e) => int.tryParse(e) ?? 0).toList();
      final localParts = lBase.split('.').map((e) => int.tryParse(e) ?? 0).toList();

      final maxLen = remoteParts.length > localParts.length ? remoteParts.length : localParts.length;

      for (int i = 0; i < maxLen; i++) {
        final r = i < remoteParts.length ? remoteParts[i] : 0;
        final l = i < localParts.length ? localParts[i] : 0;
        if (r > l) return true;
        if (r < l) return false;
      }

      if (rStr.contains('+') || lStr.contains('+')) {
        final rBuild = int.tryParse(rStr.split('+').last) ?? 0;
        final lBuild = int.tryParse(lStr.split('+').last) ?? 0;
        if (rBuild > lBuild) return true;
      }
    } catch (_) {}
    return false;
  }
}

