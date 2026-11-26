import 'package:myapp/services/app_config_service.dart';
import 'package:myapp/screens/Settings/recharge_payment_success_sheet.dart';
import 'package:myapp/utils/arabic_amount_words.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:myapp/services/auth_service.dart';
import 'package:myapp/services/star_mobile_api.dart';
import 'package:myapp/theme/star_theme.dart';
import 'package:myapp/utils/arabic_text.dart';
import 'package:myapp/utils/app_error_dialog.dart';
import 'package:myapp/utils/app_loading_overlay.dart';
import 'package:myapp/services/sound_service.dart';

enum LocalPaymentService { alwadi, alsafaa, electricity, water }

class _PaymentServiceItem {
  final String title;
  final String description;
  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String? logoAsset;
  final LocalPaymentService? localService;

  const _PaymentServiceItem({
    required this.title,
    required this.description,
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    this.logoAsset,
    this.localService,
  });
}

class _UtilityApiException implements Exception {
  final String message;
  final int? statusCode;

  const _UtilityApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

const _paymentServices = [
  _PaymentServiceItem(
    title: 'سداد منظومة الوادي',
    description: 'استعلام وتجديد الاشتراك',
    icon: Icons.satellite_alt_rounded,
    iconColor: StarTheme.primaryBerry,
    iconBackground: StarTheme.primaryLighter,
    logoAsset: 'assets/images/wadi.jpg',
    localService: LocalPaymentService.alwadi,
  ),
  _PaymentServiceItem(
    title: 'الكهرباء',
    description: 'استعلام وسداد الفاتورة فورياً',
    icon: Icons.bolt_rounded,
    iconColor: Color(0xFFE49A18),
    iconBackground: Color(0xFFFFF4D8),
    logoAsset: 'assets/images/khrba.jpg',
    localService: LocalPaymentService.electricity,
  ),
  _PaymentServiceItem(
    title: 'المياه',
    description: 'اختر المنطقة وسدد الفاتورة فورياً',
    icon: Icons.water_drop_rounded,
    iconColor: Color(0xFF1685A4),
    iconBackground: Color(0xFFE2F5FA),
    logoAsset: 'assets/images/maa.jpg',
    localService: LocalPaymentService.water,
  ),
];

class PaymentServicesScreen extends StatelessWidget {
  const PaymentServicesScreen({super.key});

  void _openService(BuildContext context, _PaymentServiceItem service) {
    final navigator = Navigator.of(context);
    navigator.pop();
    navigator.push(
      MaterialPageRoute(
        builder: (_) => UtilityPaymentScreen(service: service.localService!),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding:
              EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 46),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 58, 20, 24),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(32)),
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x26000000),
                        blurRadius: 20,
                        offset: Offset(0, -4),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'خدمات المدفوعات',
                        style: StarTheme.font(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: StarTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'سداد الفواتير واشتراكات البث والخدمات المحلية',
                        textAlign: TextAlign.center,
                        style: StarTheme.font(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: StarTheme.textMuted,
                        ),
                      ),
                      const SizedBox(height: 22),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F6FA),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          children: [
                            for (var i = 0; i < _paymentServices.length; i++) ...[
                              _ServiceTile(
                                service: _paymentServices[i],
                                onTap: () =>
                                    _openService(context, _paymentServices[i]),
                              ),
                              if (i < _paymentServices.length - 1)
                                const Divider(
                                  height: 1,
                                  color: Color(0xFFE5EAF0),
                                ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        height: 56,
                        width: double.infinity,
                        child: TextButton(
                          onPressed: () => Navigator.maybePop(context),
                          style: TextButton.styleFrom(
                            backgroundColor: const Color(0xFFF3F6FA),
                            foregroundColor: StarTheme.textMuted,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                          child: Text(
                            'إغلاق',
                            style: StarTheme.font(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: 0,
                child: Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: StarTheme.primaryBerry,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 7),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x18000000),
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.account_balance_wallet_rounded,
                    color: Colors.white,
                    size: 38,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ServiceTile extends StatelessWidget {
  final _PaymentServiceItem service;
  final VoidCallback onTap;

  const _ServiceTile({required this.service, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: service.logoAsset == null
                      ? service.iconBackground
                      : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0A0F172A),
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: service.logoAsset != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.asset(
                          service.logoAsset!,
                          fit: BoxFit.contain,
                          
                        ),
                      )
                    : Icon(service.icon, color: service.iconColor, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      service.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: StarTheme.font(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                        color: StarTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      service.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: StarTheme.font(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: StarTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: StarTheme.primaryBerry,
                  size: 15,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class UtilityPaymentScreen extends StatefulWidget {
  final LocalPaymentService service;

  const UtilityPaymentScreen({super.key, required this.service});

  @override
  State<UtilityPaymentScreen> createState() => _UtilityPaymentScreenState();
}

class _UtilityPaymentScreenState extends State<UtilityPaymentScreen>
    with SingleTickerProviderStateMixin {
  String get _currentServiceKey {
    switch (widget.service) {
      case LocalPaymentService.electricity:
        return 'electricity';
      case LocalPaymentService.water:
        return 'water';
      case LocalPaymentService.alwadi:
      case LocalPaymentService.alsafaa:
        return 'alwadi';
    }
  }
  static const _baseUrl = 'https://star26.vercel.app';
  static const _apiKey = 'star_27cwiz9sw1ehc7t38svv9am';
  static const _waterCities = {
    'سيئون': 'HD41',
    'تريم': 'HD34',
    'شبام': 'HD43',
    'القطن': 'HD53',
    'ساه': 'HD42',
  };
  static const _alwadiPackages = [
    {'id': '1', 'title': 'تجديد شهرين', 'price': 3000},
    {'id': '3', 'title': 'تجديد 4 أشهر', 'price': 6000},
    {'id': '7', 'title': 'تجديد 6 أشهر', 'price': 9000},
    {'id': '9', 'title': 'تجديد سنة كاملة', 'price': 15000},
  ];

  final _numberController = TextEditingController();
  Map<String, dynamic>? _userProfile;
  late final Stream<Map<String, dynamic>> _profileStream;
  late final AnimationController _resultAnimController;
  String? _selectedCity;
  Map<String, dynamic>? _result;
  String? _selectedPackageId;
  bool _isBusy = false;

  String get _title => switch (widget.service) {
        LocalPaymentService.alwadi => 'سداد منظومة الوادي',
        LocalPaymentService.alsafaa => 'شبكة الصفاء الرقمية',
        LocalPaymentService.electricity => 'سداد الكهرباء',
        LocalPaymentService.water => 'سداد المياه',
      };

  String get _numberLabel => switch (widget.service) {
        LocalPaymentService.alwadi ||
        LocalPaymentService.alsafaa =>
          'رقم الكرت',
        LocalPaymentService.electricity =>
          'رقم المشترك',
        LocalPaymentService.water =>
          'رقم الاتفاقية',
      };

  @override
  void initState() {
    super.initState();
    _profileStream = AuthService.instance.watchProfile();
    _loadInitialProfile();
    _resultAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
  }

  void _loadInitialProfile() async {
    final cached = await AuthService.instance.getCachedUserProfile();
    if (cached != null && mounted) {
      setState(() => _userProfile = cached);
    }
    try {
      final fresh = await AuthService.instance.getProfile();
      if (mounted) {
        setState(() => _userProfile = fresh);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _numberController.dispose();
    _resultAnimController.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>> _post(
      String path, Map<String, dynamic> body) async {
    final response = await http
        .post(
          Uri.parse('$_baseUrl$path'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 30));
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const _UtilityApiException('استجابة غير متوقعة من الخادم.');
    }
    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        decoded['success'] != true) {
      final sourceMsg = decoded['message'] ?? decoded['error'] ?? decoded['desc'] ?? decoded['resultDesc'] ?? 'تعذر إكمال الطلب.';
      throw _UtilityApiException(
        repairMojibake('$sourceMsg'),
        statusCode: response.statusCode,
      );
    }
    return decoded;
  }

  Future<void> _lookup() async {
    FocusManager.instance.primaryFocus?.unfocus();
    HapticFeedback.lightImpact();

    final number = _numberController.text.trim();
    if (number.isEmpty ||
        (widget.service == LocalPaymentService.water &&
            _selectedCity == null)) {
      AppErrorDialog.show(context, 'أكمل بيانات الاستعلام أولاً.');
      return;
    }
    setState(() {
      _isBusy = true;
      _selectedPackageId = null;
    });
    AppLoadingOverlay.show(context, message: 'جاري الاستعلام عن البيانات...');
    try {
      final path = switch (widget.service) {
        LocalPaymentService.alwadi => '/api/alwadi/lookup',
        LocalPaymentService.alsafaa => '/api/alsafaa',
        LocalPaymentService.electricity => '/api/electricity/lookup',
        LocalPaymentService.water => '/api/water/lookup',
      };
      final body = switch (widget.service) {
        LocalPaymentService.alwadi => {'number': number},
        LocalPaymentService.alsafaa => {'cardNumber': number},
        LocalPaymentService.electricity => {
            'apiKey': _apiKey,
            'number': number,
          },
        LocalPaymentService.water => {
            'apiKey': _apiKey,
            'city': _waterCities[_selectedCity] ?? 'HD41',
            'number': number,
          },
      };
      final response = widget.service == LocalPaymentService.alwadi
          ? await StarMobileApiService.instance.alwadiAction({
              'action': 'lookup',
              'number': number,
            })
          : await _post(path, body);
      if (!mounted) return;
      final rawData = (response['data'] is Map && (response['data'] as Map).isNotEmpty)
          ? response['data']
          : response;
      if (rawData is! Map || rawData.isEmpty) {
        throw _UtilityApiException(_notFoundMessage(number));
      }
      final resultSaysMissing = rawData['found'] == false ||
          rawData['exists'] == false ||
          rawData['success'] == false;
      if (resultSaysMissing) {
        final reason = rawData['message'] ?? rawData['error'];
        throw _UtilityApiException(
          reason == null ? _notFoundMessage(number) : '$reason',
        );
      }
      final data = Map<String, dynamic>.from(rawData);
      if (widget.service == LocalPaymentService.alwadi) {
        data['name'] = rawData['subscriberName'] ?? rawData['name'];
        data['expiry'] = rawData['expiryDate'] ?? rawData['expiry'];
        data['days_left'] = rawData['daysLeft'] ?? rawData['days_left'];
        data['id'] = rawData['subscriberId'] ?? rawData['id'];
      }
      setState(() {
        _result = data.map((key, value) => MapEntry(
              key,
              value is String ? repairMojibake(value) : value,
            ));
      });
      _resultAnimController.forward(from: 0.0);
    } catch (error) {
      if (mounted) {
        AppLoadingOverlay.hide(context);
        setState(() => _result = null);
        _resultAnimController.reset();
        AppErrorDialog.show(context, _localizedLookupError(error, number));
      }
    } finally {
      AppLoadingOverlay.hide();
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  bool _isNetworkException(Object error) {
    if (error is TimeoutException) return true;
    if (error is http.ClientException) return true;
    final str = error.toString().toLowerCase();
    return str.contains('socketexception') ||
        str.contains('failed host lookup') ||
        str.contains('network is unreachable') ||
        str.contains('connection refused') ||
        str.contains('connection reset') ||
        str.contains('clientexception') ||
        str.contains('handshakeexception') ||
        str.contains('timed out') ||
        str.contains('timeout');
  }

  void _onTimeoutOrNetworkDrop({
    required String opDigits,
    required String serviceName,
    required String categoryName,
    bool hideCategory = false,
    required String phoneLabel,
    required String phone,
    required String amount,
  }) {
    if (!mounted) return;
    setState(() {
      _result = null;
      _selectedPackageId = null;
      _numberController.clear();
    });
    _resultAnimController.reset();
    AppLoadingOverlay.hide(context);
    SoundService.instance.playSuccess();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x99000000),
      builder: (sheetContext) => RechargePaymentSuccessSheet(
        accentColor: StarTheme.primaryBerry,
        transId: opDigits,
        serviceName: serviceName,
        categoryName: categoryName,
        hideCategory: hideCategory,
        phoneLabel: phoneLabel,
        phone: phone,
        amount: amount,
        amountLabel: 'المبلغ الاجمالي',
        onClose: () => Navigator.of(sheetContext).pop(),
      ),
    );
  }

  Future<void> _submit() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || _result == null) {
      AppErrorDialog.show(context, 'يرجى تسجيل الدخول وإجراء الاستعلام أولاً.');
      return;
    }

    setState(() => _isBusy = true);
    AppLoadingOverlay.show(context, message: 'جاري معالجة وتأكيد العملية...');
    try {
      final amount = widget.service == LocalPaymentService.alwadi
          ? _alwadiPackages.firstWhere(
              (package) => package['id'] == _selectedPackageId)['price'] as int
          : (double.tryParse('${_result!['amount']}') ?? 0) + 200;
      final liveRate = AppConfigService.instance.getRateForService(serviceKey: _currentServiceKey);
      final alwadiDiscount = liveRate > 0 ? liveRate : 0.0;
      final double total;
      if (widget.service == LocalPaymentService.alwadi) {
        total = (amount * (1 - alwadiDiscount / 100)).toDouble();
      } else {
        final bill = double.tryParse('${_result!['amount']}') ?? 0.0;
        final calculatedBill = AppConfigService.instance.calculateFinalAmount(
          baseAmount: bill,
          serviceKey: _currentServiceKey,
        );
        total = calculatedBill + 200.0;
      }

      final opDigits = (10000000 + Random().nextInt(90000000)).toString();
      final webhookUrl =
          'https://alqahoum2.vercel.app/api/webhook?userId=${user.uid}&uid=${user.uid}&transid=$opDigits';

      final isAlwadi = widget.service == LocalPaymentService.alwadi;
      final isWater = widget.service == LocalPaymentService.water;

      if (isAlwadi) {
        final package = _alwadiPackages.firstWhere(
          (item) => item['id'] == _selectedPackageId,
        );
        final alwadiSubName = '${_result?['name'] ?? _result?['subscriberName'] ?? ''}'.trim();
        final trxType = 'سداد منظومة الوادي';

        await AuthService.instance.deductBalanceAndRecordTransaction(
          amount: total,
          transactionType: trxType,
          extraData: {
            'operationId': opDigits,
            'transactionId': opDigits,
            'status': 'pending',
            'readiness': 'قيد الانتظار',
            'serviceName': 'منظومة الوادي',
            'packageTitle': package['title'],
            'phone': _numberController.text.trim(),
            'cardNumber': _numberController.text.trim(),
            if (alwadiSubName.isNotEmpty) 'subscriberName': alwadiSubName,
            'notes': 'باقة: ${package['title']} - رقم الكرت: ${_numberController.text.trim()}${alwadiSubName.isNotEmpty ? ' - المشترك: $alwadiSubName' : ''}',
          },
        );

        try {
          await StarMobileApiService.instance.alwadiAction({
            'action': 'renew',
            'number': _numberController.text.trim(),
            'packageId': package['id'],
            'subscriberId': _result!['id'],
            'transid': opDigits,
            'backurl': webhookUrl,
          }).timeout(const Duration(seconds: 30));
        } on TimeoutException {
          _onTimeoutOrNetworkDrop(
            opDigits: opDigits,
            serviceName: trxType,
            categoryName: '${package['title']}',
            phoneLabel: 'رقم الكرت',
            phone: _numberController.text.trim(),
            amount: _formatPaymentAmount(total),
          );
          return;
        } catch (e) {
          if (_isNetworkException(e)) {
            _onTimeoutOrNetworkDrop(
              opDigits: opDigits,
              serviceName: trxType,
              categoryName: '${package['title']}',
              phoneLabel: 'رقم الكرت',
              phone: _numberController.text.trim(),
              amount: _formatPaymentAmount(total),
            );
            return;
          }

          final cleanMsg = repairMojibake(
            e.toString().replaceFirst('Exception: ', '').replaceFirst('StarMobileApiException: ', ''),
          );
          await AuthService.instance.refundAndFailTransaction(
            transId: opDigits,
            amount: total,
            reason: cleanMsg,
          );
          if (!mounted) return;
          AppLoadingOverlay.hide(context);
          AppErrorDialog.show(context, cleanMsg);
          return;
        }

        await AuthService.instance.updateTransactionStatus(
          transId: opDigits,
          status: 'completed',
          readiness: 'جاهز',
        );

        if (!mounted) return;
        setState(() {
          _result = null;
          _selectedPackageId = null;
          _numberController.clear();
        });
        _resultAnimController.reset();
        AppLoadingOverlay.hide(context);
        SoundService.instance.playSuccess();
        showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          backgroundColor: Colors.transparent,
          barrierColor: const Color(0x99000000),
          builder: (sheetContext) => RechargePaymentSuccessSheet(
            accentColor: StarTheme.primaryBerry,
            transId: opDigits,
            serviceName: trxType,
            categoryName: '${package['title']}',
            phoneLabel: 'رقم الكرت',
            phone: _numberController.text.trim(),
            amount: _formatPaymentAmount(total),
            amountLabel: 'المبلغ الاجمالي',
            onClose: () => Navigator.of(sheetContext).pop(),
          ),
        );
      } else {
        final subscriberNumber =
            '${_result!['subscriberNumber'] ?? _numberController.text.trim()}';
        final subName = '${_result!['name'] ?? _result!['subscriberName'] ?? ''}'.trim();
        final trxType = isWater ? 'سداد فاتورة مياه' : 'سداد فاتورة كهرباء';
        final phoneLabel = isWater ? 'رقم الاتفاقية' : 'رقم المشترك';

        await AuthService.instance.deductBalanceAndRecordTransaction(
          amount: total,
          transactionType: trxType,
          extraData: {
            'operationId': opDigits,
            'transactionId': opDigits,
            'status': 'pending',
            'readiness': 'قيد الانتظار',
            'serviceName': isWater ? 'المؤسسة العامة للمياه' : 'المؤسسة العامة للكهرباء',
            'itemType': isWater ? 'مياه' : 'كهرباء',
            'phone': subscriberNumber,
            if (subName.isNotEmpty) 'subscriberName': subName,
            'notes': isWater
                ? 'رقم الاتفاقية: $subscriberNumber${subName.isNotEmpty ? ' - الاسم: $subName' : ''} - المبلغ: ${_formatPaymentAmount(total)} ر.ي'
                : 'رقم المشترك: $subscriberNumber${subName.isNotEmpty ? ' - الاسم: $subName' : ''} - المبلغ: ${_formatPaymentAmount(total)} ر.ي',
          },
        );

        final payPath = isWater ? '/api/water/pay' : '/api/electricity/pay';
        final payBody = isWater
            ? {
                'apiKey': _apiKey,
                'city': _waterCities[_selectedCity] ?? 'HD41',
                'number': subscriberNumber,
                'transid': opDigits,
                'backurl': webhookUrl,
              }
            : {
                'apiKey': _apiKey,
                'number': subscriberNumber,
                'transid': opDigits,
                'backurl': webhookUrl,
              };

        try {
          await _post(payPath, payBody);
        } on TimeoutException {
          _onTimeoutOrNetworkDrop(
            opDigits: opDigits,
            serviceName: trxType,
            categoryName: 'فاتورة رسمية',
            hideCategory: true,
            phoneLabel: phoneLabel,
            phone: subscriberNumber,
            amount: _formatPaymentAmount(total),
          );
          return;
        } catch (e) {
          if (_isNetworkException(e)) {
            _onTimeoutOrNetworkDrop(
              opDigits: opDigits,
              serviceName: trxType,
              categoryName: 'فاتورة رسمية',
              hideCategory: true,
              phoneLabel: phoneLabel,
              phone: subscriberNumber,
              amount: _formatPaymentAmount(total),
            );
            return;
          }

          final cleanMsg = repairMojibake(
            e.toString().replaceFirst('Exception: ', '').replaceFirst('_UtilityApiException: ', ''),
          );
          await AuthService.instance.refundAndFailTransaction(
            transId: opDigits,
            amount: total,
            reason: cleanMsg,
          );
          if (!mounted) return;
          AppLoadingOverlay.hide(context);
          AppErrorDialog.show(context, cleanMsg);
          return;
        }

        await AuthService.instance.updateTransactionStatus(
          transId: opDigits,
          status: 'completed',
          readiness: 'جاهز',
        );

        if (!mounted) return;
        setState(() {
          _result = null;
          _selectedPackageId = null;
          _numberController.clear();
        });
        _resultAnimController.reset();
        AppLoadingOverlay.hide(context);
        SoundService.instance.playSuccess();
        showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          backgroundColor: Colors.transparent,
          barrierColor: const Color(0x99000000),
          builder: (sheetContext) => RechargePaymentSuccessSheet(
            accentColor: StarTheme.primaryBerry,
            transId: opDigits,
            serviceName: trxType,
            categoryName: 'فاتورة رسمية',
            hideCategory: true,
            phoneLabel: phoneLabel,
            phone: subscriberNumber,
            amount: _formatPaymentAmount(total),
            amountLabel: 'المبلغ الاجمالي',
            onClose: () => Navigator.of(sheetContext).pop(),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        AppLoadingOverlay.hide(context);
        AppErrorDialog.show(
          context,
          error.toString().replaceFirst('Exception: ', '').replaceFirst('StateError: ', ''),
        );
      }
    } finally {
      AppLoadingOverlay.hide();
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  String _localizedLookupError(Object error, String number) {
    final message = error.toString().replaceFirst('Exception: ', '').trim();
    final normalized = message.toLowerCase();
    final apiError = error is _UtilityApiException ? error : null;
    final isWadi = widget.service == LocalPaymentService.alwadi;
    final notFound = normalized.contains('not found') ||
        normalized.contains('not-found') ||
        normalized.contains('does not exist') ||
        normalized.contains('no matching') ||
        normalized.contains('no record') ||
        normalized.contains('no data') ||
        message.contains('غير موجود');
    final invalidCard = normalized.contains('invalid card') ||
        normalized.contains('incorrect card') ||
        message.contains('رقم الكرت غير صحيح');
    final genericWadiFailure = isWadi &&
        (message.contains('حدث خطأ غير متوقع') ||
            message.contains('تعذر إكمال الطلب') ||
            normalized.contains('unexpected error') ||
            normalized.contains('internal server error'));
    final isTransportFailure = error is http.ClientException ||
        normalized.contains('socketexception') ||
        normalized.contains('failed host lookup') ||
        normalized.contains('handshakeexception') ||
        normalized.contains('connection refused') ||
        normalized.contains('connection reset') ||
        normalized.contains('network') ||
        normalized.contains('internet') ||
        normalized.contains('timeout') ||
        normalized.contains('timed out') ||
        normalized.contains('xmlhttprequest');

    if (notFound ||
        invalidCard ||
        apiError?.statusCode == 404 ||
        genericWadiFailure ||
        (isWadi && !isTransportFailure)) {
      return _notFoundMessage(number);
    }

    return message;
  }

  String _notFoundMessage(String number) {
    final isCard = widget.service == LocalPaymentService.alwadi ||
        widget.service == LocalPaymentService.alsafaa;
    final label = isCard
        ? 'رقم الكرت'
        : (widget.service == LocalPaymentService.water
            ? 'رقم الاتفاقية'
            : 'رقم المشترك');
    return 'عذراً، $label $number غير موجود.';
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: StarTheme.scaffoldLightBg,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: StarTheme.textDark, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(_title,
              style: StarTheme.font(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: StarTheme.textDark,
              )),
        ),
        body: _buildUtilityBody(),
      ),
    );
  }

  Widget _buildUtilityBody() {
    final isAlwadi = widget.service == LocalPaymentService.alwadi;
    final isAlsafaa = widget.service == LocalPaymentService.alsafaa;
    final isWater = widget.service == LocalPaymentService.water;

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        _buildUtilityHero(),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x140F172A),
                      blurRadius: 14,
                      offset: Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (isWater) ...[
                      const _FieldLabel(label: 'المنطقة'),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedCity,
                        decoration: _inputDecoration('اختر المنطقة'),
                        items: _waterCities.keys
                            .map((city) => DropdownMenuItem(
                                  value: city,
                                  child: Text(city),
                                ))
                            .toList(),
                        onChanged: (value) =>
                            setState(() => _selectedCity = value),
                      ),
                      const SizedBox(height: 14),
                    ],
                    _FieldLabel(label: _numberLabel),
                    Container(
                      height: 52,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: StarTheme.primaryBerry.withValues(alpha: 0.28),
                          width: 1.4,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                              isAlwadi || isAlsafaa
                                  ? Icons.credit_card_outlined
                                  : Icons.receipt_long_outlined,
                              color: StarTheme.primaryBerry,
                              size: 21),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: _numberController,
                              keyboardType: TextInputType.number,
                              textDirection: TextDirection.ltr,
                              textAlign: TextAlign.right,
                              decoration: InputDecoration(
                                border: InputBorder.none,
                                hintText: 'أدخل $_numberLabel',
                                isDense: true,
                              ),
                              onChanged: (_) {
                                if (_result != null) {
                                  setState(() {
                                    _result = null;
                                    _selectedPackageId = null;
                                  });
                                  _resultAnimController.reset();
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 48,
                      child: FilledButton.icon(
                        onPressed: _isBusy ? null : _lookup,
                        style: _primaryButtonStyle,
                        icon: const Icon(Icons.search_rounded, size: 20),
                        label: Text(isAlwadi || isAlsafaa
                            ? 'استعلام عن الكرت'
                            : 'استعلام عن الفاتورة'),
                      ),
                    ),
                  ],
                ),
              ),
              if (_result != null) ...[
                const SizedBox(height: 26),
                _buildAnimatedResultSection(isAlwadi, isAlsafaa),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildUtilityHero() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 26),
      decoration: const BoxDecoration(
        gradient: StarTheme.cardGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Column(
        children: [
          Container(
            width: 188,
            height: 82,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
            ),
            child: _serviceLogo(widget.service) != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.asset(
                      _serviceLogo(widget.service)!,
                      fit: BoxFit.contain,
                    ),
                  )
                : Icon(
                    _serviceIcon(widget.service),
                    color: StarTheme.primaryBerry,
                    size: 42,
                  ),
          ),
          const SizedBox(height: 16),
          Text(
            _heroTitle(widget.service),
            textAlign: TextAlign.center,
            style: StarTheme.font(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 5),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _serviceSubtitle(widget.service),
                style: StarTheme.font(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.circle, color: Color(0xFF28C76F), size: 7),
            ],
          ),
        ],
      ),
    );
  }

  String? _serviceLogo(LocalPaymentService service) => switch (service) {
        LocalPaymentService.alwadi => 'assets/images/wadi.jpg',
        LocalPaymentService.electricity => 'assets/images/khrba.jpg',
        LocalPaymentService.water => 'assets/images/maa.jpg',
        LocalPaymentService.alsafaa => null,
      };

  String _heroTitle(LocalPaymentService service) => switch (service) {
        LocalPaymentService.alwadi => 'سداد منظومة الوادي',
        LocalPaymentService.alsafaa => 'الاستعلام عن اشتراك الصفاء',
        LocalPaymentService.electricity => 'سداد فاتورة الكهرباء',
        LocalPaymentService.water => 'سداد فاتورة المياه',
      };

  Widget _buildAnimatedResultSection(bool isAlwadi, bool isAlsafaa) {
    final infoAnim = CurvedAnimation(
      parent: _resultAnimController,
      curve: const Interval(0.0, 0.60, curve: Curves.easeOutBack),
    );
    final actionAnim = CurvedAnimation(
      parent: _resultAnimController,
      curve: const Interval(0.40, 0.95, curve: Curves.easeOutCubic),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FadeTransition(
          opacity: CurvedAnimation(
            parent: _resultAnimController,
            curve: const Interval(0.0, 0.45, curve: Curves.easeIn),
          ),
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.12),
              end: Offset.zero,
            ).animate(infoAnim),
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.94, end: 1.0).animate(infoAnim),
              child: isAlwadi
                  ? _buildAlwadiSubscriptionInfo()
                  : _buildOtherServiceInfo(),
            ),
          ),
        ),
        if (isAlwadi) ...[
          const SizedBox(height: 24),
          _buildAlwadiPackagePicker(),
        ] else if (isAlsafaa) ...[
          const SizedBox(height: 18),
          FadeTransition(
            opacity: actionAnim,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.25),
                end: Offset.zero,
              ).animate(actionAnim),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: StarTheme.primaryLighter,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  'السداد المباشر لشبكة الصفاء غير متاح حالياً.',
                  textAlign: TextAlign.center,
                  style: StarTheme.font(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: StarTheme.primaryBerry,
                  ),
                ),
              ),
            ),
          ),
        ] else ...[
          const SizedBox(height: 18),
          FadeTransition(
            opacity: actionAnim,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.25),
                end: Offset.zero,
              ).animate(actionAnim),
              child: _buildPrimaryAction(label: 'تأكيد سداد الفاتورة'),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildOtherServiceInfo() {
    final isAlsafaa = widget.service == LocalPaymentService.alsafaa;
    final name =
        '${_result!['name'] ?? _result!['subscriberName'] ?? 'غير متوفر'}';
    final rows = <MapEntry<String, String>>[];

    if (isAlsafaa) {
      rows.add(MapEntry(
        'حالة الاشتراك',
        '${_result!['subscriptionStatus'] ?? 'غير متوفر'}',
      ));
      rows.add(MapEntry('رقم الكرت', _numberController.text.trim()));
    } else {
      final billAmountVal = double.tryParse('${_result!['amount']}') ?? 0.0;
      rows.add(MapEntry('قيمة الفاتورة', '${_formatPaymentAmount(billAmountVal)} ريال'));
      final dateVal = widget.service == LocalPaymentService.water
          ? '${_result!['period'] ?? _result!['date'] ?? 'غير محددة'}'
          : '${_result!['date'] ?? _result!['period'] ?? 'غير محدد'}';
      rows.add(MapEntry('تاريخ الفاتورة', dateVal));
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x140F172A),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 17),
            decoration: const BoxDecoration(
              gradient: StarTheme.cardGradient,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Text(
              isAlsafaa ? 'معلومات الاشتراك' : 'معلومات الفاتورة',
              textAlign: TextAlign.center,
              style: StarTheme.font(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
            child: Column(
              children: [
                Text('الاسم',
                    style: StarTheme.font(
                        fontSize: 11, color: StarTheme.textMuted)),
                const SizedBox(height: 5),
                Text(
                  name,
                  textAlign: TextAlign.center,
                  style: StarTheme.font(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: StarTheme.textDark,
                  ),
                ),
                const SizedBox(height: 18),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: rows.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 2.15,
                  ),
                  itemBuilder: (context, index) {
                    final tileStart = (0.15 + index * 0.08).clamp(0.0, 0.85);
                    final tileAnim = CurvedAnimation(
                      parent: _resultAnimController,
                      curve: Interval(tileStart,
                          (tileStart + 0.35).clamp(0.0, 1.0),
                          curve: Curves.easeOutBack),
                    );

                    final isAmount = rows[index].key == 'قيمة الفاتورة';
                    return FadeTransition(
                      opacity: tileAnim,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.18),
                          end: Offset.zero,
                        ).animate(tileAnim),
                        child: _buildAlwadiInfoTile(
                          label: rows[index].key,
                          value: rows[index].value,
                          color: index.isEven
                              ? const Color(0xFFF4F6F9)
                              : StarTheme.primaryLighter
                                  .withValues(alpha: 0.55),
                          valueColor: isAmount ? StarTheme.primaryBerry : null,
                          valueFontSize: isAmount ? 16 : 14,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrimaryAction({required String label, bool enabled = true}) {
    return SizedBox(
      height: 54,
      child: FilledButton(
        onPressed: _isBusy || !enabled ? null : _confirmPayment,
        style: FilledButton.styleFrom(
          backgroundColor: StarTheme.primaryBerry,
          foregroundColor: Colors.white,
          disabledBackgroundColor:
              StarTheme.primaryBerry.withValues(alpha: 0.45),
          elevation: 4,
          textStyle: StarTheme.font(fontSize: 16, fontWeight: FontWeight.w900),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        child: Text(label),
      ),
    );
  }

  Widget _buildAlwadiSubscriptionInfo() {
    final name =
        '${_result!['name'] ?? _result!['subscriberName'] ?? 'غير متوفر'}';
    final expiry = '${_result!['expiry'] ?? 'غير محدد'}';
    final rawDaysLeft = _result!['days_left'];
    final parsedDaysLeft = rawDaysLeft is num
        ? rawDaysLeft.toInt()
        : int.tryParse('${rawDaysLeft ?? ''}'.trim());
    final isExpired = parsedDaysLeft != null && parsedDaysLeft < 0;
    final normalizedDaysLeft = parsedDaysLeft?.clamp(0, 999999);
    final isNearExpiry = normalizedDaysLeft != null && normalizedDaysLeft <= 9;
    final daysLeft = normalizedDaysLeft?.toString() ?? 'غير محدد';
    final daysTileColor =
        isNearExpiry ? const Color(0xFFFFF1F2) : const Color(0xFFF0FBF4);
    final daysTextColor =
        isNearExpiry ? const Color(0xFFDC2626) : const Color(0xFF16A34A);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x140F172A),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 17),
            decoration: const BoxDecoration(
              gradient: StarTheme.cardGradient,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Text(
              'معلومات الاشتراك',
              textAlign: TextAlign.center,
              style: StarTheme.font(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
            child: Column(
              children: [
                Text('الاسم',
                    style: StarTheme.font(
                        fontSize: 11, color: StarTheme.textMuted)),
                const SizedBox(height: 5),
                Text(
                  name,
                  textAlign: TextAlign.center,
                  style: StarTheme.font(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: StarTheme.textDark,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: FadeTransition(
                        opacity: CurvedAnimation(
                          parent: _resultAnimController,
                          curve:
                              const Interval(0.18, 0.55, curve: Curves.easeIn),
                        ),
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.18),
                            end: Offset.zero,
                          ).animate(CurvedAnimation(
                            parent: _resultAnimController,
                            curve: const Interval(0.18, 0.58,
                                curve: Curves.easeOutBack),
                          )),
                          child: _buildAlwadiInfoTile(
                            label: 'تاريخ الانتهاء',
                            value: expiry,
                            color: const Color(0xFFF4F6F9),
                            valueFontSize: 13,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FadeTransition(
                        opacity: CurvedAnimation(
                          parent: _resultAnimController,
                          curve:
                              const Interval(0.24, 0.65, curve: Curves.easeIn),
                        ),
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.20),
                            end: Offset.zero,
                          ).animate(CurvedAnimation(
                            parent: _resultAnimController,
                            curve: const Interval(0.24, 0.65,
                                curve: Curves.easeOutBack),
                          )),
                          child: _buildAlwadiInfoTile(
                            label:
                                isExpired ? 'الكرت منتهي' : 'الأيام المتبقية',
                            value: daysLeft,
                            color: daysTileColor,
                            valueColor: daysTextColor,
                            isDaysTile: true,
                            isExpired: isExpired,
                            valueFontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlwadiInfoTile({
    required String label,
    required String value,
    required Color color,
    Color? valueColor,
    double valueFontSize = 13,
    bool isDaysTile = false,
    bool isExpired = false,
  }) {
    return Container(
      constraints: const BoxConstraints(minHeight: 74),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDaysTile
              ? (valueColor ?? color).withValues(alpha: 0.3)
              : color.withValues(alpha: 0.8),
          width: 1.0,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: StarTheme.font(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: isDaysTile
                  ? (valueColor ?? StarTheme.textMuted)
                  : StarTheme.textMuted,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: StarTheme.font(
              fontSize: valueFontSize,
              fontWeight: FontWeight.w900,
              color: valueColor ?? StarTheme.textDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlwadiPackagePicker() {
    return StreamBuilder<Map<String, dynamic>>(
      stream: _profileStream,
      initialData: _userProfile,
      builder: (context, snapshot) {
        if (snapshot.hasData && snapshot.data != null) {
          _userProfile = snapshot.data;
        }
        final profile = snapshot.data ?? _userProfile ?? const {};
        final balance = (profile['balance'] as num?)?.toDouble() ?? 0.0;
        final discount = (profile['alwadiDiscount'] as num?)?.toDouble() ?? 0.0;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FadeTransition(
              opacity: CurvedAnimation(
                parent: _resultAnimController,
                curve: const Interval(0.20, 0.55, curve: Curves.easeIn),
              ),
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.15),
                  end: Offset.zero,
                ).animate(CurvedAnimation(
                  parent: _resultAnimController,
                  curve: const Interval(0.20, 0.58, curve: Curves.easeOutCubic),
                )),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'اختر فئة التجديد',
                        style: StarTheme.font(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: StarTheme.textDark,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 11, vertical: 6),
                      decoration: BoxDecoration(
                        color: StarTheme.primaryLighter,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Text(
                        'رصيدي ${balance.toStringAsFixed(0)} ر.ي',
                        style: StarTheme.font(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: StarTheme.primaryBerry,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _alwadiPackages.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.42,
              ),
              itemBuilder: (context, index) {
                final start = (0.24 + index * 0.10).clamp(0.0, 0.85);
                final end = (start + 0.35).clamp(0.0, 1.0);
                final cardAnim = CurvedAnimation(
                  parent: _resultAnimController,
                  curve: Interval(start, end, curve: Curves.easeOutBack),
                );

                return FadeTransition(
                  opacity: CurvedAnimation(
                    parent: _resultAnimController,
                    curve: Interval(start, (start + 0.22).clamp(0.0, 1.0),
                        curve: Curves.easeIn),
                  ),
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.22),
                      end: Offset.zero,
                    ).animate(cardAnim),
                    child: ScaleTransition(
                      scale: Tween<double>(begin: 0.88, end: 1.0)
                          .animate(cardAnim),
                      child: _buildAlwadiPackageCard(
                        _alwadiPackages[index],
                        discount,
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildAlwadiPackageCard(
    Map<String, dynamic> package,
    double discount,
  ) {
    final id = package['id'] as String;
    final title = package['title'] as String;
    final price = package['price'] as int;
    final selected = id == _selectedPackageId;
    final discountedPrice = (price * (1 - discount / 100)).round();

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _isBusy
            ? null
            : () {
                setState(() => _selectedPackageId = id);
                _confirmPayment(package);
              },
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? StarTheme.primaryLighter : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color:
                  selected ? StarTheme.primaryBerry : const Color(0xFFE9E1E4),
              width: selected ? 1.8 : 1,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x100F172A),
                blurRadius: 5,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 36,
                height: 36,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: const Color(0xFFE7EAF0)),
                ),
                child:
                    Image.asset('assets/images/wadi.jpg', fit: BoxFit.contain),
              ),
              const SizedBox(height: 5),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: StarTheme.font(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w900,
                  color: StarTheme.textDark,
                ),
              ),
              const SizedBox(height: 3),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (discount > 0) ...[
                    Text(
                      '$price',
                      style: StarTheme.font(
                        fontSize: 9.5,
                        color: StarTheme.textMuted,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    '$discountedPrice ر.ي',
                    textAlign: TextAlign.center,
                    style: StarTheme.font(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: StarTheme.primaryBerry,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmPayment([Map<String, dynamic>? targetPackage]) async {
    AppLoadingOverlay.show(context);
    try {
      await AppConfigService.instance.fetchLiveConfig(force: true);
    } catch (_) {}
    AppLoadingOverlay.hide();
    if (!mounted) return;

    final isAlwadi = widget.service == LocalPaymentService.alwadi;
    final Map<String, dynamic> profile;
    try {
      profile = await AuthService.instance.getProfile();
    } catch (error) {
      if (mounted) AppErrorDialog.show(context, error.toString());
      return;
    }
    if (!mounted) return;
    final double amount;
    String productName = _title;

    final isWater = widget.service == LocalPaymentService.water;
    final isElec = widget.service == LocalPaymentService.electricity;
    final subName = '${_result?['name'] ?? _result?['subscriberName'] ?? ''}'.trim();
    final billAmount = double.tryParse('${_result?['amount']}') ?? 0.0;

    final List<MapEntry<String, String>> confirmRows = [];

    if (isAlwadi) {
      final package = targetPackage ??
          _alwadiPackages.firstWhere(
            (item) => item['id'] == _selectedPackageId,
            orElse: () => <String, Object>{},
          );
      if (package.isEmpty) {
        AppErrorDialog.show(context, 'يرجى اختيار فئة التجديد أولاً.');
        return;
      }
      productName = '${package['title']}';
      final packagePrice = package['price'] as int;
      final liveRate = AppConfigService.instance.getRateForService(serviceKey: 'alwadi');
      final discount = liveRate > 0 ? liveRate : ((profile['alwadiDiscount'] as num?)?.toDouble() ?? 0.0);
      final rateStr = AppConfigService.instance.formatRateDisplay(discount);
      amount = packagePrice * (1 - discount / 100);
      final formattedAmount = _formatPaymentAmount(amount);

      confirmRows.addAll([
        MapEntry('رقم الكرت', _numberController.text.trim()),
        if (subName.isNotEmpty) MapEntry('اسم المشترك', subName),
        MapEntry('الفئة', productName),
        MapEntry('النسبة', rateStr),
        MapEntry('المبلغ الاجمالي', '$formattedAmount ر.ي'),
      ]);
    } else if (isElec) {
      final liveRate = AppConfigService.instance.getRateForService(serviceKey: 'electricity');
      final rateStr = AppConfigService.instance.formatRateDisplay(liveRate);
      final calculatedBill = AppConfigService.instance.calculateFinalAmount(
        baseAmount: billAmount,
        serviceKey: 'electricity',
      );
      const commission = 200.0;
      amount = calculatedBill + commission;
      final formattedAmount = _formatPaymentAmount(amount);

      confirmRows.addAll([
        MapEntry('رقم المشترك', _numberController.text.trim()),
        if (subName.isNotEmpty) MapEntry('اسم المشترك', subName),
        MapEntry('قيمة الفاتورة', '${_formatPaymentAmount(billAmount)} ر.ي'),
        const MapEntry('العمولة', '200 ر.ي'),
        MapEntry('النسبة', rateStr),
        MapEntry('المبلغ الاجمالي', '$formattedAmount ر.ي'),
      ]);
    } else if (isWater) {
      final liveRate = AppConfigService.instance.getRateForService(serviceKey: 'water');
      final rateStr = AppConfigService.instance.formatRateDisplay(liveRate);
      final calculatedBill = AppConfigService.instance.calculateFinalAmount(
        baseAmount: billAmount,
        serviceKey: 'water',
      );
      const commission = 200.0;
      amount = calculatedBill + commission;
      final formattedAmount = _formatPaymentAmount(amount);

      confirmRows.addAll([
        MapEntry('رقم الاتفاقية', _numberController.text.trim()),
        if (subName.isNotEmpty) MapEntry('اسم المشترك', subName),
        if (_selectedCity != null) MapEntry('المنطقة', _selectedCity!),
        MapEntry('قيمة الفاتورة', '${_formatPaymentAmount(billAmount)} ر.ي'),
        const MapEntry('العمولة', '200 ر.ي'),
        MapEntry('النسبة', rateStr),
        MapEntry('المبلغ الاجمالي', '$formattedAmount ر.ي'),
      ]);
    } else {
      amount = billAmount + 200.0;
      final formattedAmount = _formatPaymentAmount(amount);
      confirmRows.addAll([
        MapEntry('رقم الكرت', _numberController.text.trim()),
        if (subName.isNotEmpty) MapEntry('اسم المشترك', subName),
        MapEntry('قيمة الفاتورة', '${_formatPaymentAmount(billAmount)} ر.ي'),
        const MapEntry('العمولة', '200 ر.ي'),
        MapEntry('المبلغ الاجمالي', '$formattedAmount ر.ي'),
      ]);
    }

    if (!mounted) return;
    final formattedAmount = _formatPaymentAmount(amount);
    final accepted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x99000000),
      builder: (sheetContext) => _PaymentConfirmationSheet(
        accentColor: StarTheme.primaryBerry,
        amount: formattedAmount,
        rows: confirmRows,
        onCancel: () => Navigator.of(sheetContext).pop(false),
        onConfirm: () => Navigator.of(sheetContext).pop(true),
      ),
    );
    if (accepted == true) await _submit();
  }

  String _formatPaymentAmount(num amount) {
    return amount == amount.roundToDouble()
        ? amount.toStringAsFixed(0)
        : amount.toStringAsFixed(2);
  }
}

class _PaymentConfirmationSheet extends StatelessWidget {
  final Color accentColor;
  final String amount;
  final List<MapEntry<String, String>> rows;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  const _PaymentConfirmationSheet({
    required this.accentColor,
    required this.amount,
    required this.rows,
    required this.onCancel,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    final numAmount = double.tryParse(amount) ?? 0.0;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom.clamp(0.0, 20.0),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 42),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 58, 20, 22),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'تأكيد مدفوعات',
                        style: StarTheme.font(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: StarTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                        decoration: BoxDecoration(
                          color: accentColor,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: accentColor.withValues(alpha: 0.2),
                              blurRadius: 12,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Text(
                              'المبلغ الاجمالي',
                              style: StarTheme.font(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Colors.white.withValues(alpha: 0.9),
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              '$amount ر.ي',
                              textAlign: TextAlign.center,
                              style: StarTheme.font(
                                fontSize: 28,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              arabicYemeniRiyalAmountWords(numAmount),
                              textAlign: TextAlign.center,
                              style: StarTheme.font(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Colors.white.withValues(alpha: 0.92),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F6FA),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          children: [
                            for (var index = 0; index < rows.length; index++) ...[
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 8.5),
                                child: Row(
                                  children: [
                                    Text(
                                      rows[index].key,
                                      style: StarTheme.font(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                        color: StarTheme.textDark,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Align(
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          rows[index].value,
                                          textAlign: TextAlign.left,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: StarTheme.font(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w800,
                                            color: rows[index].key == 'المبلغ الاجمالي' ||
                                                    rows[index].key.contains('النسبة')
                                                ? accentColor
                                                : StarTheme.textDark,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (index < rows.length - 1)
                                const Divider(height: 1, color: Color(0xFFE5EAF0)),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 54,
                              child: TextButton(
                                onPressed: onCancel,
                                style: TextButton.styleFrom(
                                  backgroundColor: const Color(0xFFF3F6FA),
                                  foregroundColor: StarTheme.textMuted,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                child: Text(
                                  'إغلاق',
                                  style: StarTheme.font(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: SizedBox(
                              height: 54,
                              child: FilledButton(
                                onPressed: onConfirm,
                                style: FilledButton.styleFrom(
                                  backgroundColor: accentColor,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                child: Text(
                                  'تأكيد',
                                  style: StarTheme.font(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: 0,
                child: Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: accentColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 7),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x18000000),
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: Colors.white,
                    size: 42,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String label;
  const _FieldLabel({required this.label});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 7, right: 2),
        child: Text(label,
            style: StarTheme.font(fontSize: 12, fontWeight: FontWeight.w800)),
      );
}

InputDecoration _inputDecoration(String hint) => InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFFE6DCE0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: StarTheme.primaryBerry, width: 1.5),
      ),
    );

ButtonStyle get _primaryButtonStyle => FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(48),
      backgroundColor: StarTheme.primaryBerry,
      foregroundColor: Colors.white,
      textStyle: StarTheme.font(fontSize: 13, fontWeight: FontWeight.w900),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    );

IconData _serviceIcon(LocalPaymentService service) => switch (service) {
      LocalPaymentService.alwadi => Icons.satellite_alt_rounded,
      LocalPaymentService.alsafaa => Icons.wifi_tethering_rounded,
      LocalPaymentService.electricity => Icons.bolt_rounded,
      LocalPaymentService.water => Icons.water_drop_rounded,
    };

String _serviceSubtitle(LocalPaymentService service) => switch (service) {
      LocalPaymentService.alwadi => 'نظام التجديد المباشر',
      LocalPaymentService.alsafaa => 'استعلام حالة اشتراك الصفاء',
      LocalPaymentService.electricity => 'استعلم عن الفاتورة وأرسل طلب السداد',
      LocalPaymentService.water => 'استعلم عن فاتورة المياه حسب المنطقة',
    };
