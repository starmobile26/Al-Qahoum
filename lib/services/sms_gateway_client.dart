import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

class OfflineSmsLauncher {
  static const String adminGatewayPhone = '781032368';
  static const String _tokenSecret = 'wefaq_offline_sec_2026';

  /// يولد توكن مشفر وموقع فريد يتغير في كل جزء من الثانية
  /// الصيغة: ##@{hash}@{timestamp}@{phone}@{amount}@{service}@{isPackage}@{isNorth}
  /// مثال: ##@12394fd2c468d05f297906d5342e547d@1795973880438@770326828@100@YM@N@N
  static String generateSecureToken({
    required String phone,
    required double amount,
    required String service, // YM, 4G, NET
    bool isPackage = false,
    bool isNorth = false,
    bool isFawry = false,
    String offerId = '',
  }) {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final cleanPhone = phone.replaceAll(RegExp(r'\D'), '');
    final cleanAmt = amount == amount.roundToDouble()
        ? amount.toStringAsFixed(0)
        : amount.toStringAsFixed(2);
    final pkgFlag = isPackage ? 'Y' : 'N';
    final northFlag = isNorth ? 'Y' : 'N';
    final fawryFlag = isFawry ? 'Y' : 'N';
    final cleanOffer = offerId.trim();

    // توقيع المشفر عبر MD5 salted
    final rawForSign =
        '$_tokenSecret|$timestamp|$cleanPhone|$cleanAmt|$service|$pkgFlag|$northFlag|$fawryFlag|$cleanOffer';
    final hash = md5.convert(utf8.encode(rawForSign)).toString();

    return '##@$hash@$timestamp@$cleanPhone@$cleanAmt@$service@$pkgFlag@$northFlag@$fawryFlag@$cleanOffer';
  }

  /// يولد توكن مشفر ومؤقت (5 دقائق) لشراء كروت الشبكات المحلية والخارجية
  static String generateCardToken({
    required String networkId,
    required String classId,
    required double price,
    required bool isExternal,
    String targetPhone = '',
  }) {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final cleanTarget = targetPhone.replaceAll(RegExp(r'\D'), '');
    final cleanAmt = price == price.roundToDouble()
        ? price.toStringAsFixed(0)
        : price.toStringAsFixed(2);
    final extFlag = isExternal ? 'Y' : 'N';
    final cleanNet = networkId.trim().replaceFirst(RegExp(r'^local_'), '');
    final cleanClass = classId.trim();

    final rawForSign =
        '$_tokenSecret|$timestamp|$cleanTarget|$cleanAmt|CARD|$extFlag|$cleanNet|$cleanClass';
    final hash = md5.convert(utf8.encode(rawForSign)).toString();

    return '##@$hash@$timestamp@$cleanTarget@$cleanAmt@CARD@$extFlag@$cleanNet@$cleanClass';
  }

  /// Opens the device's SMS app pre-filled with the admin gateway number and offline code.
  static Future<bool> open(String code) async {
    final uri = Uri(
      scheme: 'sms',
      path: adminGatewayPhone,
      queryParameters: {'body': code},
    );
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}

class SmsGatewayClient {
  static const String _endpoint =
      'https://wefaq2.vercel.app/api/sms-gateway';

  static Future<Map<String, dynamic>?> sendAndReturnData({
    required String templateKey,
    required String phone,
    Map<String, dynamic> vars = const {},
  }) async {
    final cleaned = phone.trim();
    if (cleaned.length < 8) return null;
    try {
      final idToken =
          await FirebaseAuth.instance.currentUser?.getIdToken() ?? '';
      final res = await http
          .post(
            Uri.parse(_endpoint),
            headers: {
              'Content-Type': 'application/json',
              if (idToken.isNotEmpty) 'Authorization': 'Bearer $idToken',
            },
            body: jsonEncode({
              'templateKey': templateKey,
              'phone': cleaned,
              'vars': vars,
            }),
          )
          .timeout(const Duration(seconds: 10));
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map) {
          return Map<String, dynamic>.from(decoded);
        }
        return {'success': true};
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  static Future<bool> send({
    required String templateKey,
    required String phone,
    Map<String, dynamic> vars = const {},
  }) async {
    final data = await sendAndReturnData(
      templateKey: templateKey,
      phone: phone,
      vars: vars,
    );
    return data != null && data['success'] != false;
  }
}
