import 'package:flutter/services.dart';

class PickedPhoneContact {
  final String number;
  final String name;

  const PickedPhoneContact({
    required this.number,
    required this.name,
  });
}

class ContactPickerService {
  static const _channel =
      MethodChannel('com.wefaq.app/contact_picker');

  /// Opens the native Android phone-number picker without requiring
  /// READ_CONTACTS permission, and normalizes Yemeni phone numbers.
  static Future<PickedPhoneContact?> pickPhoneContact({
    bool stripLeadingZeroAlways = false,
  }) async {
    try {
      final res =
          await _channel.invokeMapMethod<String, dynamic>('pickPhoneContact');
      if (res == null) return null;

      var raw = (res['number'] ?? '').toString();
      raw = raw.replaceAll(RegExp(r'[\s\-\(\)]'), '');
      raw = raw.replaceAll(RegExp(r'[^\d+]'), '');
      if (raw.startsWith('+967')) {
        raw = raw.substring(4);
      } else if (raw.startsWith('00967')) {
        raw = raw.substring(5);
      } else if (raw.startsWith('0') &&
          (stripLeadingZeroAlways || raw.length > 9)) {
        raw = raw.substring(1);
      }

      if (raw.isEmpty) return null;
      final name = (res['name'] ?? '').toString().trim();
      return PickedPhoneContact(number: raw, name: name);
    } catch (_) {
      return null;
    }
  }
}
