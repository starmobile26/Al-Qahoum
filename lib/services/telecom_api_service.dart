import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:myapp/utils/arabic_text.dart';

const String kTelecomEndpoint = 'https://wefaq2.vercel.app/api/star-proxy';

class TelecomApiException implements Exception {
  final String message;
  final String? code;
  final String? transid;

  const TelecomApiException(this.message, {this.code, this.transid});

  @override
  String toString() => message;
}

class TelecomResponse {
  final String resultCode; // '0' = success, '1' = pending, '-1' = error
  final String resultDesc;
  final String? balance;
  final String? mobileType;
  final String? availableCredit;
  final String? solfa;
  final num? remainAmount;
  final String? transid;
  final Map<String, dynamic> raw;

  const TelecomResponse({
    required this.resultCode,
    required this.resultDesc,
    this.balance,
    this.mobileType,
    this.availableCredit,
    this.solfa,
    this.remainAmount,
    this.transid,
    required this.raw,
  });

  bool get isSuccess => resultCode == '0';
  bool get isPending => resultCode == '1';
  bool get isFailed => !isSuccess && !isPending;

  bool get isProviderBalanceError {
    final text = '$resultDesc ${raw['message'] ?? ''} ${raw['error'] ?? ''}'.toLowerCase();
    return text.contains('رصيد الموزع') ||
        text.contains('رصيد الحساب غير كاف') ||
        text.contains('رصيدك غير كاف') ||
        text.contains('المبلغ المتبقي في حسابك غير كاف') ||
        text.contains('لا يوجد رصيد كاف') ||
        text.contains('رصيد غير كاف') ||
        text.contains('insufficient balance') ||
        text.contains('low balance');
  }

  factory TelecomResponse.fromJson(Map<String, dynamic> json) {
    final rawDesc = json['resultDesc'] ?? json['message'] ?? '';
    final code = '${json['resultCode'] ?? (json['status'] == 'success' || json['status'] == 0 || json['status'] == '0' ? '0' : '-1')}';
    final balanceVal = json['balance']?.toString();
    final typeVal = json['mobileType']?.toString() ?? json['type']?.toString();
    final creditVal = json['availableCredit']?.toString();
    final transIdVal = json['transid']?.toString();
    final remain = json['remainAmount'] is num
        ? (json['remainAmount'] as num)
        : num.tryParse('${json['remainAmount']}');

    String? solfaVal;
    final isExplicitlyNotLoan =
        json['isLoan'] == false || json['isLoan'] == 'false';
    final isLoan = json['isLoan'] == true ||
        json['isLoan'] == 'true' ||
        json['status'] == '1';
    final loanAmt = json['loan_amount'] ??
        json['loanAmount'] ??
        json['solfa_amount'] ??
        json['solfa'];

    if (isExplicitlyNotLoan) {
      solfaVal = null;
    } else if (isLoan) {
      final amt = double.tryParse('$loanAmt') ?? 0;
      solfaVal = amt > 0
          ? (amt % 1 == 0 ? amt.toInt().toString() : amt.toString())
          : '1';
    } else if (loanAmt != null &&
        loanAmt.toString().trim() != '0' &&
        loanAmt.toString().trim().toLowerCase() != 'false') {
      final amt = double.tryParse(loanAmt.toString()) ?? 0;
      if (amt > 0) {
        solfaVal = amt % 1 == 0 ? amt.toInt().toString() : amt.toString();
      } else if (loanAmt.toString().trim().isNotEmpty) {
        solfaVal = loanAmt.toString().trim();
      }
    } else {
      final desc = '$rawDesc'.toLowerCase();
      final hasNegation = desc.contains('غير متسلف') ||
          desc.contains('لا توجد سلفة') ||
          desc.contains('ليس متسلف') ||
          desc.contains('غير مشترك بالسلفة');
      if (!hasNegation && (desc.contains('متسلف') || desc.contains('سلفة'))) {
        final match = RegExp(
                r'(?:سلفة|مبلغ)?\s*[:=]?\s*(\d+(?:\.\d+)?)\s*(?:ريال)?')
            .firstMatch(rawDesc);
        if (match != null && match.group(1) != null) {
          solfaVal = match.group(1);
        } else {
          solfaVal = '1';
        }
      }
    }

    return TelecomResponse(
      resultCode: code,
      resultDesc: repairMojibake('$rawDesc'),
      balance: balanceVal,
      mobileType: typeVal,
      availableCredit: creditVal,
      solfa: solfaVal,
      remainAmount: remain,
      transid: transIdVal,
      raw: json,
    );
  }
}

class TelecomOffer {
  final String offerId;
  final String offerName;
  final String offerStartDate;
  final String offerEndDate;
  final num? monthlyFee;

  const TelecomOffer({
    required this.offerId,
    required this.offerName,
    required this.offerStartDate,
    required this.offerEndDate,
    this.monthlyFee,
  });

  factory TelecomOffer.fromJson(Map<String, dynamic> json) {
    return TelecomOffer(
      offerId: '${json['offerId'] ?? ''}',
      offerName: repairMojibake('${json['offerName'] ?? ''}'),
      offerStartDate: '${json['offerStartDate'] ?? ''}',
      offerEndDate: '${json['offerEndDate'] ?? ''}',
      monthlyFee:
          json['monthlyFee'] is num ? (json['monthlyFee'] as num) : null,
    );
  }
}

class TelecomApiService {
  TelecomApiService({http.Client? client}) : _client = client ?? http.Client();

  static final instance = TelecomApiService();
  final http.Client _client;

  static String generateTransId() {
    final now = DateTime.now();
    final millis = now.millisecondsSinceEpoch.toString().substring(3);
    final rand = (1000 + (now.microsecond % 9000)).toString();
    return '$millis$rand';
  }

  Future<Map<String, dynamic>> _send(
    Map<String, dynamic> payload,
  ) async {
    final idToken =
        await FirebaseAuth.instance.currentUser?.getIdToken() ?? '';
    final headers = <String, String>{
      'Content-Type': 'application/json; charset=utf-8',
      if (idToken.isNotEmpty) 'Authorization': 'Bearer $idToken',
    };

    final transIdForWebhook = payload['transid']?.toString() ?? '';
    final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final innerBody = <String, dynamic>{
      if (transIdForWebhook.isNotEmpty)
        'backurl':
            'https://wefaq2.vercel.app/api/webhook?userId=$currentUid&uid=$currentUid&transid=$transIdForWebhook',
      ...payload,
    };
    final proxyEnvelope = <String, dynamic>{
      'target': 'telecom',
      'method': 'POST',
      'body': innerBody,
    };

    http.Response response;
    try {
      response = await _client
          .post(
            Uri.parse(kTelecomEndpoint),
            headers: headers,
            body: jsonEncode(proxyEnvelope),
          )
          .timeout(const Duration(seconds: 30));
    } on TimeoutException {
      return {
        'resultCode': '1',
        'resultDesc': 'تم إرسال العملية إلى المزود وهي قيد المعالجة',
        'status': 'pending',
        'readiness': 'قيد الانتظار',
        'transid': payload['transid'] ?? '',
      };
    } catch (e) {
      final str = e.toString().toLowerCase();
      if (str.contains('socketexception') ||
          str.contains('failed host lookup') ||
          str.contains('network is unreachable') ||
          str.contains('connection refused') ||
          str.contains('clientexception') ||
          str.contains('no address associated')) {
        throw const TelecomApiException(
          'لا يوجد اتصال بالإنترنت، يرجى التحقق من اتصالك بالشبكة والمحاولة مجدداً.',
        );
      }
      throw const TelecomApiException(
        'تعذر الاتصال بمزود الخدمة حالياً، يرجى المحاولة لاحقاً.',
      );
    }

    dynamic decoded;
    try {
      decoded = jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      try {
        decoded = jsonDecode(response.body);
      } catch (_) {
        throw const TelecomApiException(
            'استجابة غير صالحة من بوابة الاتصالات.');
      }
    }

    if (decoded is! Map) {
      throw const TelecomApiException(
          'استجابة غير متوقعة من خادم الاتصالات.');
    }

    return Map<String, dynamic>.from(decoded);
  }

  Future<TelecomResponse> queryYemenMobile(String mobile) async {
    final res = await _send({
      'service': 'yemen',
      'action': 'query',
      'mobile': mobile.trim(),
    });
    return TelecomResponse.fromJson(res);
  }

  Future<List<TelecomOffer>> queryYemenMobileOffers(String mobile) async {
    final res = await _send({
      'service': 'yemen',
      'action': 'queryoffer',
      'mobile': mobile.trim(),
    });
    final offers = res['offers'];
    if (offers is List) {
      return offers
          .whereType<Map>()
          .map((m) => TelecomOffer.fromJson(Map<String, dynamic>.from(m)))
          .toList();
    }
    return [];
  }

  Future<TelecomResponse> queryYemen4G(String mobile) async {
    final res = await _send({
      'service': 'yem4g',
      'action': 'query',
      'mobile': mobile.trim(),
    });
    return TelecomResponse.fromJson(res);
  }

  Future<TelecomResponse> queryAdenNet(String mobile) async {
    final res = await _send({
      'service': 'adenet',
      'action': 'query',
      'mobile': mobile.trim(),
    });
    return TelecomResponse.fromJson(res);
  }

  Future<TelecomResponse> queryLandlineAdsl(
    String phone, {
    required String type,
  }) async {
    final res = await _send({
      'service': 'post',
      'action': 'query',
      'mobile': phone.trim(),
      'type': type, // 'adsl' or 'line'
    });
    return TelecomResponse.fromJson(res);
  }

  Future<TelecomResponse> getAgentBalance({String? mobile}) async {
    final payload = <String, dynamic>{'action': 'balance'};
    if (mobile != null && mobile.isNotEmpty) {
      payload['mobile'] = mobile;
    }
    final res = await _send(payload);
    return TelecomResponse.fromJson(res);
  }

  Future<TelecomResponse> queryStatus(String transid) async {
    final res = await _send({
      'action': 'status',
      'transid': transid.trim(),
    });
    return TelecomResponse.fromJson(res);
  }

  Future<TelecomResponse> payBill({
    required String service,
    required String mobile,
    required num amount,
    String? israsid,
    String? transid,
    String? numParam,
    String? type,
  }) async {
    final tid = transid ?? generateTransId();
    final targetService = service == 'aden_net' ? 'adenet' : service;
    final payload = <String, dynamic>{
      'service': targetService,
      'action': 'bill',
      'mobile': mobile.trim(),
      'amount': amount.toString(),
      'transid': tid,
    };
    if (israsid != null) {
      payload['israsid'] = israsid;
    }
    if (numParam != null && numParam.isNotEmpty) {
      payload['num'] = numParam;
    }
    if (type != null && type.isNotEmpty) {
      payload['type'] = type;
    } else if (service == 'you') {
      payload['type'] = 'prepaid';
    } else if (service == 'yem4g') {
      payload['type'] = (israsid == '1') ? '2' : '1';
    }
    if (service == 'you') {
      if (!payload.containsKey('num') || payload['num'] == null) {
        payload['num'] = amount.toString();
      }
      if (israsid == null && (numParam == null || numParam.isEmpty)) {
        payload['israsid'] = '1';
      }
    }
    if (service == 'sabaunits') {
      payload.remove('action');
      payload.remove('amount');
      final unitsNum = int.tryParse(numParam ?? '') ?? amount.toInt();
      payload['num'] = unitsNum;
    } else if (service == 'sabaphone' || service == 'sbay') {
      payload['action'] = 'bill';
      if (numParam != null && numParam.isNotEmpty) {
        payload['num'] = numParam;
      } else {
        payload['num'] = amount.toInt().toString();
      }
      payload['amount'] = amount.toString();
    }
    final res = await _send(payload);
    return TelecomResponse.fromJson(res);
  }

  Future<TelecomResponse> payOffer({
    required String service,
    required String mobile,
    String? offerid,
    String? packageid,
    String? numParam,
    String? transid,
    String? solfa,
    num? amount,
    String? type,
  }) async {
    final tid = transid ?? generateTransId();
    final cleanTid = tid.replaceAll(RegExp(r'\D'), '');
    final finalTid = cleanTid.isNotEmpty ? cleanTid : generateTransId();

    final targetService = (service == 'aden_net' || service == 'adenet') ? 'adenet' : service;
    final payload = <String, dynamic>{
      'service': targetService,
      'mobile': mobile.trim(),
      'transid': finalTid,
    };
    if (service == 'yemen' || service == 'yemen_north') {
      payload['action'] = 'billoffer';
      final offCode = (packageid != null && packageid.isNotEmpty)
          ? packageid
          : (offerid ?? '');
      if (offCode.isNotEmpty) {
        payload['packageid'] = offCode;
        payload['offerid'] = offCode;
        payload['offertype'] = offCode;
      }
      final isSolfaYes = solfa != null &&
          solfa.isNotEmpty &&
          solfa != 'N' &&
          solfa != 'n' &&
          solfa != 'false' &&
          solfa != '0';
      payload['solfa'] = isSolfaYes ? 'Y' : 'N';
    } else if (service == 'you') {
      payload['action'] = 'billoffer';
      final offCode = (packageid ?? offerid ?? numParam ?? '').trim();
      payload['packageid'] = offCode;
    } else if (service == 'sabaoffer') {
      final code = (numParam ?? packageid ?? offerid ?? '').trim();
      payload['num'] = code;
    } else if (service == 'sabaphone' || service == 'sbay') {
      payload['action'] = 'bill';
      final n = (numParam != null && numParam.isNotEmpty)
          ? numParam
          : (amount != null && amount > 0 ? amount.toInt().toString() : '');
      if (n.isNotEmpty) {
        payload['num'] = n;
      }
      if (amount != null && amount > 0) {
        payload['amount'] = amount.toString();
      }
    } else if (service == 'why') {
      payload['action'] = 'billoffer';
      final offCode = (numParam != null && numParam.isNotEmpty)
          ? numParam
          : (packageid != null && packageid.isNotEmpty
              ? packageid
              : (amount != null && amount > 0 ? amount.toInt().toString() : ''));
      payload['num'] = offCode;
      if (packageid != null && packageid.isNotEmpty) {
        payload['packageid'] = packageid;
      }
      if (amount != null && amount > 0) {
        payload['amount'] = amount.toString();
      }
    } else if (service == 'yem4g') {
      payload['action'] = 'bill';
      payload['type'] = (type != null && type.isNotEmpty) ? type : '1';
      if (amount != null && amount > 0) {
        payload['amount'] = amount.toString();
      }
    } else if (targetService == 'adenet' || service == 'aden_net') {
      payload['service'] = 'adenet';
      payload['action'] = 'billoffer';
      final offCode = (packageid ?? offerid ?? numParam ?? '').trim();
      if (offCode.isNotEmpty) {
        payload['packageid'] = offCode;
        payload['num'] = offCode;
      }
      if (amount != null && amount > 0) {
        payload['amount'] = amount.toString();
      }
    }

    final res = await _send(payload);
    return TelecomResponse.fromJson(res);
  }

  Future<TelecomResponse> requestSolfa(String mobile) async {
    final res = await _send({
      'service': 'yemen',
      'action': 'solfa',
      'mobile': mobile.trim(),
    });
    return TelecomResponse.fromJson(res);
  }
}
