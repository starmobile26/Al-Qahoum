import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:myapp/utils/arabic_text.dart';

class StarMobileApiException implements Exception {
  final String message;
  final String? code;

  const StarMobileApiException(this.message, {this.code});

  @override
  String toString() => message;
}

class StarMobileNetwork {
  final String id;
  final String name;
  final String location;
  final String type;
  final bool isSalesPaused;
  final List<String> coverageAreas;

  const StarMobileNetwork({
    required this.id,
    required this.name,
    required this.location,
    required this.type,
    this.isSalesPaused = false,
    this.coverageAreas = const [],
  });

  factory StarMobileNetwork.fromJson(Map<String, dynamic> json) {
    final rawAreas = json['coverageAreas'] ?? json['locations'] ?? [];
    final List<String> areas = rawAreas is List
        ? rawAreas.map((e) => repairMojibake(e.toString())).toList()
        : [];

    return StarMobileNetwork(
      id: '${json['id'] ?? ''}',
      name: repairMojibake('${json['name'] ?? 'شبكة'}'),
      location: repairMojibake('${json['location'] ?? ''}'),
      type: '${json['type'] ?? 'local'}',
      isSalesPaused: json['isSalesPaused'] == true,
      coverageAreas: areas,
    );
  }

  factory StarMobileNetwork.fromStorageJson(Map<String, dynamic> json) =>
      StarMobileNetwork.fromJson(json);

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'location': location,
        'type': type,
        'isSalesPaused': isSalesPaused,
        'coverageAreas': coverageAreas,
      };
}

class StarMobileCardClass {
  final String id;
  final String name;
  final num price;
  final String dataLimit;
  final String validity;

  const StarMobileCardClass({
    required this.id,
    required this.name,
    required this.price,
    required this.dataLimit,
    required this.validity,
  });

  factory StarMobileCardClass.fromJson(Map<String, dynamic> json) {
    final rawPrice = json['price'];
    return StarMobileCardClass(
      id: '${json['id'] ?? ''}',
      name: repairMojibake('${json['name'] ?? 'فئة كرت'}'),
      price: rawPrice is num ? rawPrice : num.tryParse('$rawPrice') ?? 0,
      dataLimit: _arabicCategoryLabel('${json['dataLimit'] ?? ''}'),
      validity: _arabicCategoryLabel('${json['validity'] ?? ''}'),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'price': price,
        'dataLimit': dataLimit,
        'validity': validity,
      };
}

String _arabicCategoryLabel(String value) {
  var label = repairMojibake(value);
  label = label.replaceAllMapped(
    RegExp(r'(\d)\s*GB\b', caseSensitive: false),
    (match) => '${match.group(1)} جيجابايت',
  );
  label = label.replaceAllMapped(
    RegExp(r'(\d)\s*MB\b', caseSensitive: false),
    (match) => '${match.group(1)} ميجابايت',
  );
  label = label.replaceAllMapped(
    RegExp(r'\b(days?)\b', caseSensitive: false),
    (match) => match.group(1)!.toLowerCase() == 'day' ? 'يوم' : 'أيام',
  );
  label = label.replaceAllMapped(
    RegExp(r'\b(weeks?)\b', caseSensitive: false),
    (match) => match.group(1)!.toLowerCase() == 'week' ? 'أسبوع' : 'أسابيع',
  );
  label = label.replaceAllMapped(
    RegExp(r'\b(months?)\b', caseSensitive: false),
    (match) => match.group(1)!.toLowerCase() == 'month' ? 'شهر' : 'أشهر',
  );
  return label;
}

class StarMobileCardOrder {
  final String transactionId;
  final String cardNumber;
  final String cardPassword;
  final num price;

  const StarMobileCardOrder({
    required this.transactionId,
    required this.cardNumber,
    required this.cardPassword,
    required this.price,
  });

  factory StarMobileCardOrder.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map
        ? Map<String, dynamic>.from(json['data'] as Map)
        : <String, dynamic>{};
    final rawPrice = data['price'];
    return StarMobileCardOrder(
      transactionId: '${json['transactionId'] ?? ''}',
      cardNumber: '${data['cardNumber'] ?? ''}',
      cardPassword: '${data['cardPassword'] ?? ''}',
      price: rawPrice is num ? rawPrice : num.tryParse('$rawPrice') ?? 0,
    );
  }
}

class StarMobileBalance {
  final num balance;
  final String currency;
  final String? user;

  const StarMobileBalance({
    required this.balance,
    required this.currency,
    this.user,
  });

  factory StarMobileBalance.fromJson(Map<String, dynamic> json) {
    final rawBalance = json['balance'];
    return StarMobileBalance(
      balance: rawBalance is num ? rawBalance : num.tryParse('$rawBalance') ?? 0,
      currency: '${json['currency'] ?? 'YER'}',
      user: json['user'] != null ? repairMojibake('${json['user']}') : null,
    );
  }
}

class StarMobileApiService {
  StarMobileApiService({http.Client? client})
      : _client = client ?? http.Client();

  static final instance = StarMobileApiService();
  static final _proxyUri = Uri.parse('https://wefaq2.vercel.app/api/star-proxy');

  final http.Client _client;

  Future<Map<String, dynamic>> getAuthenticated(String path) async {
    final idToken =
        await FirebaseAuth.instance.currentUser?.getIdToken() ?? '';
    if (idToken.isEmpty) {
      throw const StarMobileApiException(
        'يجب تسجيل الدخول للوصول إلى هذه الخدمة.',
      );
    }

    final response = await _client
        .post(
          _proxyUri,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $idToken',
          },
          body: jsonEncode({
            'target': 'external',
            'method': 'GET',
            'path': path,
          }),
        )
        .timeout(const Duration(seconds: 30));

    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const StarMobileApiException('استجابة غير صالحة من الخادم.');
    }
    if (decoded is! Map) {
      throw const StarMobileApiException('استجابة غير متوقعة من الخادم.');
    }

    final result = Map<String, dynamic>.from(decoded);
    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        result['success'] != true) {
      final code = '${result['code'] ?? ''}';
      final message = switch (code) {
        'SM_UNAUTHORIZED' ||
        'SM_FORBIDDEN' =>
          'تعذر التحقق من مفتاح خدمات الشبكات.',
        'SM_INSUFFICIENT_BALANCE' => 'رصيد الحساب لا يكفي لإتمام العملية.',
        'SM_NOT_FOUND' => 'لم يعد هذا المسار متاحاً.',
        _ => repairMojibake('${result['message'] ?? 'تعذر إكمال الطلب.'}'),
      };
      throw StarMobileApiException(message, code: code);
    }
    return result;
  }

  Future<StarMobileBalance> fetchBalance() async {
    final result = await getAuthenticated('/api/external/v1/balance');
    final data = result['data'];
    if (data is! Map) {
      throw const StarMobileApiException('تعذر قراءة رصيد الحساب.');
    }
    return StarMobileBalance.fromJson(Map<String, dynamic>.from(data));
  }

  Future<Map<String, dynamic>> postAuthenticated(
    String path,
    Map<String, dynamic> body,
  ) async {
    final idToken =
        await FirebaseAuth.instance.currentUser?.getIdToken() ?? '';
    if (idToken.isEmpty) {
      throw const StarMobileApiException(
        'يجب تسجيل الدخول للوصول إلى هذه الخدمة.',
      );
    }

    final response = await _client
        .post(
          _proxyUri,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $idToken',
          },
          body: jsonEncode({
            'target': 'external',
            'method': 'POST',
            'path': path,
            'body': body,
          }),
        )
        .timeout(const Duration(seconds: 30));

    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const StarMobileApiException('استجابة غير صالحة من الخادم.');
    }
    if (decoded is! Map) {
      throw const StarMobileApiException('استجابة غير متوقعة من الخادم.');
    }

    final result = Map<String, dynamic>.from(decoded);
    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        result['success'] != true) {
      final code = '${result['code'] ?? ''}';
      final sourceMsg = result['message'] ?? result['error'] ?? result['desc'];
      final message = sourceMsg != null && sourceMsg.toString().trim().isNotEmpty
          ? repairMojibake(sourceMsg.toString().trim())
          : switch (code) {
              'SM_UNAUTHORIZED' ||
              'SM_FORBIDDEN' =>
                'تعذر التحقق من مفتاح خدمات الشبكات.',
              'SM_INSUFFICIENT_BALANCE' => 'رصيد الحساب لا يكفي لإتمام العملية.',
              'SM_NOT_FOUND' => 'لم تعد هذه الشبكة أو الفئة متاحة.',
              'SM_PROVIDER_ERROR' => 'الفئة غير متوفرة حاليًا، حاول لاحقًا.',
              _ => 'تعذر إكمال الطلب.',
            };
      throw StarMobileApiException(message, code: code);
    }
    return result;
  }

  Future<List<StarMobileNetwork>> fetchNetworks() async {
    final result = await postAuthenticated(
      '/api/external/v1/networks',
      {'action': 'list_networks'},
    );
    final data = result['data'];
    if (data is! List) {
      throw const StarMobileApiException('تعذر قراءة قائمة الشبكات.');
    }
    return data
        .whereType<Map>()
        .map((item) => StarMobileNetwork.fromJson(
              Map<String, dynamic>.from(item),
            ))
        .where((network) => network.id.isNotEmpty)
        .toList();
  }

  Future<List<StarMobileCardClass>> fetchClasses(String networkId) async {
    final result = await postAuthenticated(
      '/api/external/v1/networks',
      {'action': 'list_classes', 'networkId': networkId},
    );
    final data = result['data'];
    if (data is! List) {
      throw const StarMobileApiException('تعذر قراءة فئات الشبكة.');
    }
    return data
        .whereType<Map>()
        .map((item) => StarMobileCardClass.fromJson(
              Map<String, dynamic>.from(item),
            ))
        .where((cardClass) => cardClass.id.isNotEmpty)
        .toList();
  }

  Future<StarMobileCardOrder> orderCard({
    required String networkId,
    required String classId,
    String? transId,
    String? backUrl,
  }) async {
    final body = <String, dynamic>{
      'action': 'order',
      'networkId': networkId,
      'classId': classId,
      if (transId != null) 'transid': transId,
      if (backUrl != null) 'backurl': backUrl,
    };
    final result = await postAuthenticated(
      '/api/external/v1/networks',
      body,
    );
    final order = StarMobileCardOrder.fromJson(result);
    if (order.cardNumber.isEmpty) {
      throw const StarMobileApiException(
        'تم إرسال الطلب لكن بيانات الكرت لم تصل من الخادم.',
      );
    }
    return order;
  }

  Future<Map<String, dynamic>> alwadiAction(
    Map<String, dynamic> body,
  ) =>
      postAuthenticated('/api/external/v1/alwadi', body);
}
