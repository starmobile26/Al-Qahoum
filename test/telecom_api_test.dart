import 'package:flutter_test/flutter_test.dart';
import 'package:myapp/services/telecom_api_service.dart';

void main() {
  group('Telecom API & Prefix Tests', () {
    test('TelecomApiService TransID generation', () {
      final tid1 = TelecomApiService.generateTransId();
      final tid2 = TelecomApiService.generateTransId();
      expect(tid1.isNotEmpty, true);
      expect(tid2.isNotEmpty, true);
      expect(tid1 != tid2, true);
    });

    test('TelecomResponse parsing', () {
      final jsonSuccess = {
        'resultCode': '0',
        'resultDesc': 'تم السداد بنجاح',
        'balance': '1450',
        'mobileType': '0',
        'solfa': '0',
        'transid': 'TX12345678',
      };
      final res = TelecomResponse.fromJson(jsonSuccess);
      expect(res.isSuccess, true);
      expect(res.isPending, false);
      expect(res.balance, '1450');
      expect(res.mobileType, '0');
      expect(res.transid, 'TX12345678');

      final jsonPending = {
        'resultCode': '1',
        'resultDesc': 'العملية قيد المعالجة',
        'transid': 'TX99999999',
      };
      final resPending = TelecomResponse.fromJson(jsonPending);
      expect(resPending.isSuccess, false);
      expect(resPending.isPending, true);

      final jsonFailed = {
        'resultCode': '-1',
        'resultDesc': 'رصيد غير كافٍ',
      };
      final resFailed = TelecomResponse.fromJson(jsonFailed);
      expect(resFailed.isSuccess, false);
      expect(resFailed.isPending, false);
      expect(resFailed.isFailed, true);
    });
  });
}
