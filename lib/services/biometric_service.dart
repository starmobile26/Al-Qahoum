import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BiometricService {
  BiometricService._();
  static final instance = BiometricService._();
  final LocalAuthentication _auth = LocalAuthentication();

  Future<bool> canCheckBiometrics() async {
    try {
      final canCheck = await _auth.canCheckBiometrics;
      final isSupported = await _auth.isDeviceSupported();
      return canCheck || isSupported;
    } on PlatformException catch (_) {
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _auth.getAvailableBiometrics();
    } catch (_) {
      return [];
    }
  }

  Future<String> getBiometricTypeDescription() async {
    final list = await getAvailableBiometrics();
    final hasFace = list.contains(BiometricType.face);
    final hasFinger = list.contains(BiometricType.fingerprint) ||
        list.contains(BiometricType.strong);
    if (hasFace && hasFinger) {
      return 'بصمة الإصبع والوجه';
    } else if (hasFace) {
      return 'بصمة الوجه (Face ID)';
    } else if (hasFinger) {
      return 'بصمة الإصبع';
    }
    return 'البصمة الحيوية';
  }

  Future<bool> authenticate({String? reason}) async {
    try {
      final can = await canCheckBiometrics();
      if (!can) return false;

      return await _auth.authenticate(
        localizedReason: reason ??
            'يرجى تأكيد هويتك باستخدام بصمة الإصبع أو الوجه للدخول إلى تطبيق القحوم للسداد الإلكتروني',
        options: const AuthenticationOptions(
          biometricOnly: false,
          stickyAuth: true,
          useErrorDialogs: true,
          sensitiveTransaction: false,
        ),
      );
    } on PlatformException catch (_) {
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> isBiometricEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('biometric_enabled') ?? false;
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('biometric_enabled', enabled);
    if (!enabled) {
      await prefs.setBool('biometric_tx_enabled', false);
    }
  }

  Future<bool> isTransactionBiometricEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    final masterEnabled = prefs.getBool('biometric_enabled') ?? false;
    if (!masterEnabled) return false;
    return prefs.getBool('biometric_tx_enabled') ?? false;
  }

  Future<void> setTransactionBiometricEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('biometric_tx_enabled', enabled);
  }

  Future<bool> authenticateForTransaction({String? reason}) async {
    final txEnabled = await isTransactionBiometricEnabled();
    if (!txEnabled) {
      return true; // Not required, proceed directly
    }
    return await authenticate(
      reason: reason ?? 'يرجى تأكيد هويتك بالبصمة لتأكيد العملية',
    );
  }

  Future<bool> hasSavedPassword() async {
    final prefs = await SharedPreferences.getInstance();
    final pass = prefs.getString('bio_pass');
    return pass != null && pass.trim().isNotEmpty;
  }

  Future<void> saveCredentials(
    String phoneOrEmail,
    String password, {
    String? email,
    bool enableBiometric = true,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final cleanUser = phoneOrEmail.trim();
    final cleanPass = password.trim();
    await prefs.setString('bio_user', cleanUser);
    await prefs.setString('bio_pass', cleanPass);
    if (email != null && email.isNotEmpty) {
      await prefs.setString('bio_email', email.trim());
    }
    if (enableBiometric) {
      await prefs.setBool('biometric_enabled', true);
    }
  }

  Future<Map<String, String>?> getSavedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    final user = prefs.getString('bio_user');
    final pass = prefs.getString('bio_pass');
    final email = prefs.getString('bio_email');
    if (user != null && pass != null && user.isNotEmpty && pass.isNotEmpty) {
      return {
        'user': user,
        'password': pass,
        if (email != null && email.isNotEmpty) 'email': email,
      };
    }
    return null;
  }

  Future<String?> getSavedUsername() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('bio_user');
  }

  Future<bool> canUseBiometricLogin() async {
    final canHardware = await canCheckBiometrics();
    if (!canHardware) return false;
    final enabled = await isBiometricEnabled();
    final creds = await getSavedCredentials();
    return enabled && creds != null;
  }

  Future<void> clearSavedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('bio_user');
    await prefs.remove('bio_pass');
    await prefs.remove('bio_email');
    await prefs.remove('biometric_enabled');
    await prefs.remove('biometric_tx_enabled');
  }
}
