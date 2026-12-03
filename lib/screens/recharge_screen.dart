import 'package:myapp/services/app_config_service.dart';
import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:myapp/services/auth_service.dart';
import 'package:myapp/services/biometric_service.dart';
import 'package:myapp/services/contact_picker_service.dart';
import 'package:myapp/services/sms_gateway_client.dart';
import 'package:myapp/services/telecom_api_service.dart';
import 'package:myapp/services/cabinet_local_storage_service.dart';
import 'package:myapp/theme/star_theme.dart';
import 'package:myapp/utils/app_error_dialog.dart';
import 'package:myapp/utils/app_loading_overlay.dart';
import 'package:myapp/utils/arabic_text.dart';
import 'package:myapp/services/sound_service.dart';
import 'package:myapp/screens/Settings/fouri_popup_card.dart';
import 'package:myapp/screens/Settings/recharge_payment_success_sheet.dart';
import 'package:myapp/screens/Settings/order_review_dialog.dart';
import 'package:myapp/screens/Settings/yemen_mobile_confirm_dialogs.dart';
import 'package:myapp/screens/Settings/solfa_floating_alert.dart';
import 'package:myapp/screens/Settings/telecom_cabinet_settings_dialog.dart';
import 'package:myapp/screens/Settings/telecom_favorites_sheet.dart';
import 'package:myapp/screens/Yemeni Telecomm/spafone.dart';
import 'package:myapp/screens/Yemeni Telecomm/aden_net.dart';
import 'package:myapp/screens/Yemeni Telecomm/yemen_g4.dart';
import 'package:myapp/screens/Yemeni Telecomm/internet_and_telephone.dart';
import 'package:myapp/screens/Yemeni Telecomm/wy.dart';
import 'package:myapp/screens/Yemeni Telecomm/you.dart';
import 'package:myapp/screens/Yemeni Telecomm/yemen_mobile.dart';

enum NetworkType {
  unknown,
  yemenMobile, // 77 / 78  → Crimson #B20443
  you, // 73        → Yellow/Gold #F57F17 / #FBC02D
  sabafon, // 71 / 72  → Blue #1976D2
  wai, // 70        → Purple #7C4DFF / #6A1B9A
  adenNet, // 79        → Teal #00897B
  yemen4G, // 10        → Steel Blue #0277BD
  emenNet, // 05 / 08   → Dark Indigo #283593
  hatif, // 01 / 02 / 03 / 04 / 06 / 07 → Deep Orange #EF6C00
}

class NetworkConfig {
  final NetworkType type;
  final String title;
  final String serviceKey;
  final Color primaryColor;
  final Color darkColor;
  final List<String> tabs;

  const NetworkConfig({
    required this.type,
    required this.title,
    required this.serviceKey,
    required this.primaryColor,
    required this.darkColor,
    required this.tabs,
  });
}

const Map<NetworkType, NetworkConfig> _networkConfigs = {
  NetworkType.unknown: NetworkConfig(
    type: NetworkType.unknown,
    title: 'تسديد شبكات الاتصالات اليمنية',
    serviceKey: '',
    primaryColor: Color(0xFFA91919),
    darkColor: Color(0xFF7D1111),
    tabs: [],
  ),
  NetworkType.yemenMobile: NetworkConfig(
    type: NetworkType.yemenMobile,
    title: 'يمن موبايل',
    serviceKey: 'yemen',
    primaryColor: Color(0xFFB20443),
    darkColor: Color(0xFF7A002C),
    tabs: ['رصيد', 'باقات', 'فوري'],
  ),
  NetworkType.you: NetworkConfig(
    type: NetworkType.you,
    title: 'يو YOU',
    serviceKey: 'you',
    primaryColor: Color(0xFFFDCB2C),
    darkColor: Color(0xFFE5B01B),
    tabs: ['رصيد', 'باقات', 'فوري'],
  ),
  NetworkType.sabafon: NetworkConfig(
    type: NetworkType.sabafon,
    title: 'سبأفون',
    serviceKey: 'sabaphone',
    primaryColor: Color(0xFF379CF8),
    darkColor: Color(0xFF1E88E5),
    tabs: ['رصيد', 'باقات', 'فوري'],
  ),
  NetworkType.wai: NetworkConfig(
    type: NetworkType.wai,
    title: 'واي Y',
    serviceKey: 'why',
    primaryColor: Color(0xFF8161F2),
    darkColor: Color(0xFF5E3FD6),
    tabs: ['رصيد', 'باقات', 'فوري'],
  ),
  NetworkType.adenNet: NetworkConfig(
    type: NetworkType.adenNet,
    title: 'عدن نت',
    serviceKey: 'adenet',
    primaryColor: Color(0xFF00BAC6),
    darkColor: Color(0xFF008D96),
    tabs: ['الباقات'],
  ),
  NetworkType.yemen4G: NetworkConfig(
    type: NetworkType.yemen4G,
    title: 'يمن 4G',
    serviceKey: 'yem4g',
    primaryColor: Color(0xFF0E6CA0),
    darkColor: Color(0xFF07486B),
    tabs: ['باقات', 'رصيد'],
  ),
  NetworkType.emenNet: NetworkConfig(
    type: NetworkType.emenNet,
    title: 'الانترنت الأرضي والهاتف الثابت',
    serviceKey: 'post',
    primaryColor: Color(0xFF302C81),
    darkColor: Color(0xFF1E1A5A),
    tabs: ['الإنترنت الأرضي', 'الهاتف الثابت'],
  ),
  NetworkType.hatif: NetworkConfig(
    type: NetworkType.hatif,
    title: 'الهاتف الثابت',
    serviceKey: 'post',
    primaryColor: Color(0xFFF18312),
    darkColor: Color(0xFFC56400),
    tabs: ['الإنترنت الأرضي', 'الهاتف الثابت'],
  ),
};

class VoucherItem {
  final int denomination;
  final int price;
  final String duration;
  const VoucherItem({
    required this.denomination,
    required this.price,
    required this.duration,
  });
}

const List<VoucherItem> _ymVouchers = [
  VoucherItem(denomination: 200, price: 242, duration: '8 أيام'),
  VoucherItem(denomination: 400, price: 484, duration: '16 يوم'),
  VoucherItem(denomination: 600, price: 726, duration: '24 يوم'),
  VoucherItem(denomination: 800, price: 968, duration: '32 يوم'),
  VoucherItem(denomination: 1000, price: 1210, duration: '40 يوم'),
  VoucherItem(denomination: 1200, price: 1452, duration: '48 يوم'),
  VoucherItem(denomination: 2200, price: 2662, duration: '88 يوم'),
];

const List<VoucherItem> _youVouchers = [
  VoucherItem(denomination: 410, price: 496, duration: '7 ايام'),
  VoucherItem(denomination: 830, price: 1004, duration: '30 يوم'),
  VoucherItem(denomination: 1000, price: 1210, duration: '30 يوم'),
  VoucherItem(denomination: 1250, price: 1513, duration: '40 يوم'),
  VoucherItem(denomination: 2500, price: 3025, duration: '60 يوم'),
  VoucherItem(denomination: 5000, price: 6050, duration: '90 يوم'),
];

const List<VoucherItem> _whyVouchers = [
  VoucherItem(denomination: 180, price: 218, duration: 'صلاحية 3 أيام'),
  VoucherItem(denomination: 500, price: 605, duration: 'صلاحية 14 يوم'),
  VoucherItem(denomination: 900, price: 1089, duration: 'صلاحية 30 يوم'),
  VoucherItem(denomination: 2000, price: 2420, duration: 'صلاحية 4 أشهر'),
  VoucherItem(denomination: 6000, price: 7260, duration: 'غير محدد'),
  VoucherItem(denomination: 10000, price: 12100, duration: 'غير محدد'),
  VoucherItem(denomination: 12000, price: 14520, duration: 'غير محدد'),
];

class RechargeScreen extends StatefulWidget {
  final NetworkType initialType;

  const RechargeScreen({super.key, this.initialType = NetworkType.unknown});

  @override
  State<RechargeScreen> createState() => _RechargeScreenState();
}

class _RechargeScreenState extends State<RechargeScreen> {
  String _getNetworkTitle(NetworkType type) {
    return switch (type) {
      NetworkType.yemenMobile => 'يمن موبايل',
      NetworkType.you => 'يو (YOU)',
      NetworkType.sabafon => 'سبأفون',
      NetworkType.wai => 'واي (Y)',
      NetworkType.yemen4G => 'يمن فورجي',
      NetworkType.adenNet => 'عدن نت',
      NetworkType.hatif => 'الهاتف الثابت',
      NetworkType.emenNet => 'الانترنت المنزلي',
      NetworkType.unknown => 'رقم هاتف',
    };
  }

  Color get _tabBarBgColor {
    switch (_currentType) {
      case NetworkType.sabafon:
        return const Color(0xFFC5EDF9);
      case NetworkType.you:
        return const Color(0xFFFCE7B8);
      case NetworkType.wai:
        return const Color(0xFFDED8FE);
      case NetworkType.yemen4G:
        return const Color(0xFFA9DAF8);
      case NetworkType.adenNet:
        return const Color(0xFFE0F7F8);
      case NetworkType.emenNet:
      case NetworkType.hatif:
        return _selectedTabIndex == 1
            ? const Color(0xFFFBDCAD)
            : const Color(0xFFC6CCE6);
      case NetworkType.yemenMobile:
      default:
        return const Color(0xFFFFE0BA);
    }
  }

  final GlobalKey _phoneCardKey = GlobalKey();

  int _requiredPhoneLength(NetworkType type) {
    if (type == NetworkType.hatif || type == NetworkType.emenNet) {
      return 8;
    }
    return 9;
  }

  List<TextInputFormatter> get _phoneInputFormatters => [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(_requiredPhoneLength(_currentType)),
      ];

  final TextEditingController _phoneCtrl = TextEditingController();
  final TextEditingController _amountCtrl = TextEditingController();
  final TextEditingController _taxAmountCtrl = TextEditingController();
  final FocusNode _phoneFocus = FocusNode();
  final FocusNode _amountFocus = FocusNode();

  final ScrollController _contentScrollController = ScrollController();

  NetworkType _currentType = NetworkType.unknown;
  int _selectedTabIndex = 0;
  bool _isInitialTabTransition = false;
  int _fouriAnimKey = 0;
  bool _hasVibratedForCompletedDigits = false;
  // ignore: unused_field
  String? _phoneContactName;
  bool _hasShownInvalidPhoneDialog = false;
  CabinetSettings _cabinetSettings = const CabinetSettings();
  List<CabinetFavoriteItem> _localFavorites = [];

  double _userWalletBalance = 0.0;
  bool _isBalanceRevealed = false;
  bool _isLoadingWallet = false;
  bool _isPaymentProcessing = false;

  List<TelecomOffer> _liveOffers = [];
  bool _isLoadingOffers = false;
  String? _lastOffersPhone;
  String? _queryYmBalance;
  String? _queryYmMobileType;
  String? _queryYmSolfa;
  bool _hasQueriedYm = false;
  bool _isQueryingYm = false;

  bool _showSolfaAlertPopup = false;
  bool _solfaPopupHasSolfa = false;
  int _solfaAlertPopupKey = 0;
  bool _isNorthGate = false;
  String _northGatePhone = '';

  void _triggerSolfaAlertPopup({required bool hasSolfa}) {
    if (!mounted) return;
    setState(() {
      _showSolfaAlertPopup = true;
      _solfaPopupHasSolfa = hasSolfa;
      _solfaAlertPopupKey++;
    });
  }

  bool _hasQueried4G = false;
  String? _query4GBalance;
  String? _query4GPackagePrice;
  String? _query4GExpiry;

  bool _hasQueriedInternet = false;
  String? _queryInternetBalance;
  String? _queryInternetPackagePrice;
  String? _queryInternetExpiry;

  bool _hasQueriedLandline = false;
  String? _queryLandlineAmount;
  String? _queryLandlineDesc;

  @override
  void initState() {
    super.initState();
    _currentType = widget.initialType;
    _phoneCtrl.addListener(_onPhoneChanged);
    _phoneFocus.addListener(_onPhoneFocusChanged);
    _amountCtrl.addListener(_onAmountChanged);
    _loadUserWalletBalance();
    _loadCabinetSettings();
    _loadLocalFavorites();
    AppConfigService.instance.startRealtimeListener();
  }

  void _onPhoneFocusChanged() {
    if (_phoneFocus.hasFocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            _contentScrollController.hasClients &&
            _contentScrollController.offset > 0) {
          _contentScrollController.jumpTo(0);
        }
      });
    }
  }

  Future<void> _loadCabinetSettings() async {
    final s = await CabinetLocalStorageService.getSettings();
    if (mounted) {
      setState(() => _cabinetSettings = s);
    }
  }

  Future<void> _loadLocalFavorites() async {
    final list = await CabinetLocalStorageService.getFavorites();
    if (mounted) {
      setState(() => _localFavorites = list);
    }
  }

  @override
  void dispose() {
    _contentScrollController.dispose();
    _phoneFocus.removeListener(_onPhoneFocusChanged);
    _phoneCtrl.dispose();
    _amountCtrl.dispose();
    _taxAmountCtrl.dispose();
    _phoneFocus.dispose();
    _amountFocus.dispose();
    super.dispose();
  }

  Future<void> _loadUserWalletBalance() async {
    if (_isLoadingWallet) return;
    _isLoadingWallet = true;
    try {
      final profile = await AuthService.instance.getProfile();
      if (mounted) {
        setState(() {
          _userWalletBalance = (profile['balance'] as num?)?.toDouble() ?? 0.0;
        });
      }
    } catch (_) {
    } finally {
      _isLoadingWallet = false;
    }
  }

  void _onPhoneChanged() {
    final text = _phoneCtrl.text.replaceAll(RegExp(r'\D'), '');
    final detected = _detectNetwork(text);
    final targetLength = _requiredPhoneLength(
        detected != NetworkType.unknown ? detected : _currentType);

    if (text.length == targetLength) {
      _phoneFocus.unfocus();
      _amountFocus.unfocus();
      FocusScope.of(context).unfocus();
      SystemChannels.textInput.invokeMethod('TextInput.hide');
    } else {
      _phoneContactName = null;
    }

    if (text.length == targetLength && !_hasVibratedForCompletedDigits) {
      _hasVibratedForCompletedDigits = true;
      HapticFeedback.lightImpact();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _contentScrollController.hasClients) {
          _contentScrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
          );
        }
      });
    } else if (text.length < targetLength) {
      _hasVibratedForCompletedDigits = false;
    }

    if (text.length < 8) {
      if (_hasQueriedInternet || _queryInternetBalance != null) {
        setState(() {
          _hasQueriedInternet = false;
          _queryInternetBalance = null;
          _queryInternetPackagePrice = null;
          _queryInternetExpiry = null;
        });
      }
      if (_hasQueriedLandline || _queryLandlineAmount != null) {
        setState(() {
          _hasQueriedLandline = false;
          _queryLandlineAmount = null;
          _queryLandlineDesc = null;
        });
      }
    }

    if (text.length < 9) {
      if (_hasQueried4G || _query4GBalance != null) {
        setState(() {
          _hasQueried4G = false;
          _query4GBalance = null;
          _query4GPackagePrice = null;
          _query4GExpiry = null;
        });
      }
      if (_hasQueriedYm || _queryYmBalance != null || _liveOffers.isNotEmpty) {
        setState(() {
          _hasQueriedYm = false;
          _queryYmBalance = null;
          _queryYmMobileType = null;
          _queryYmSolfa = null;
          _liveOffers = [];
          _lastOffersPhone = null;
        });
      }
    }

    if (detected == NetworkType.yemenMobile &&
        text.length == 9 &&
        _lastOffersPhone != text) {
      if (_selectedTabIndex == 1) {
        _fetchLiveOffers(text, fromPackagesTab: true);
      }
    }

    if (text.length >= 2 && detected == NetworkType.unknown) {
      if (!_hasShownInvalidPhoneDialog) {
        _hasShownInvalidPhoneDialog = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            AppErrorDialog.show(
              context,
              'الرقم غير صحيح ! هذا الرقم لا يتبع أي شركة من شركات الاتصالات اليمنية',
            );
          }
        });
      }
    } else {
      _hasShownInvalidPhoneDialog = false;
    }

    final clean = _phoneCtrl.text.replaceAll(RegExp(r'\D'), '');
    final isYmNorthEligible = detected == NetworkType.yemenMobile &&
        clean.length == 9 &&
        (clean.startsWith('77') || clean.startsWith('78'));
    if (!isYmNorthEligible || clean != _northGatePhone) {
      if (_isNorthGate || _northGatePhone.isNotEmpty) {
        _isNorthGate = false;
        _northGatePhone = '';
      }
    }

    if (detected != _currentType) {
      _amountCtrl.clear();
      setState(() {
        _currentType = detected;
        _selectedTabIndex = 0;
        _isInitialTabTransition = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          final reqLen = _requiredPhoneLength(_currentType);
          if (text.length < reqLen) {
            if (!_phoneFocus.hasFocus) {
              _phoneFocus.requestFocus();
            }
            SystemChannels.textInput.invokeMethod('TextInput.show');
          }
          if (_contentScrollController.hasClients &&
              _contentScrollController.offset > 0) {
            _contentScrollController.jumpTo(0);
          }
        }
      });
    } else {
      setState(() {});
    }
  }

  String _formatTelecomErrorMessage(String? rawError, {String? defaultMsg}) {
    if (rawError == null || rawError.trim().isEmpty) {
      return defaultMsg ??
          'الرقم غير موجود أو حدث خطأ أثناء الاستعلام من المزود.';
    }
    final clean = repairMojibake(rawError.trim());
    final lower = clean.toLowerCase();

    if (lower.contains('socketexception') ||
        lower.contains('failed host lookup') ||
        lower.contains('network is unreachable') ||
        lower.contains('no address associated') ||
        lower.contains('connection refused') ||
        lower.contains('clientexception') ||
        lower.contains('لا يوجد اتصال بالإنترنت')) {
      return 'لا يوجد اتصال بالإنترنت، يرجى التحقق من اتصالك بالشبكة والمحاولة مجدداً.';
    }

    if (lower.contains('subscriber does not exist') ||
        lower.contains('not exist') ||
        lower.contains('غير موجود') ||
        lower.contains('غير مسجل') ||
        lower.contains('not found') ||
        lower.contains('invalid subscriber')) {
      return 'الرقم غير موجود أو غير مسجل في شبكة ${_cfg.title}.';
    }

    if (lower.contains('mobile number incorrect') ||
        lower.contains('unkown request') ||
        lower.contains('unknown request') ||
        lower.contains('incorrect') ||
        lower.contains('غير صحيح')) {
      return 'رقم الهاتف غير صحيح أو غير مسجل لدى مزود الخدمة.';
    }

    if (lower.contains('timeout') ||
        lower.contains('time out') ||
        lower.contains('انتهت المهلة')) {
      return 'انتهت مهلة الانتظار، مزود الخدمة يستغرق وقتاً طويلاً للاستجابة. يرجى المحاولة لاحقاً.';
    }

    if (lower.contains('internal server error') ||
        lower.contains('500') ||
        lower.contains('502') ||
        lower.contains('503') ||
        lower.contains('504') ||
        lower.contains('بوابة الاتصالات') ||
        lower.contains('تعذر الاتصال بمزود الخدمة') ||
        lower.contains('بوابة')) {
      return 'يوجد مشكلة أو انقطاع لدى مزود الخدمة حالياً، يرجى المحاولة لاحقاً.';
    }

    if (lower == 'cannot' || lower.contains('cannot')) {
      return 'تعذر الاستعلام عن هذا الرقم؛ تأكد من صحة الرقم أو أنه مسجل في شبكة يمن موبايل.';
    }

    final noAt = clean.split('@').first.trim();
    if (noAt.isNotEmpty && !noAt.startsWith('{') && !noAt.startsWith('[')) {
      return noAt;
    }

    return defaultMsg ??
        'تعذر الاستعلام من المزود. يرجى التأكد من الرقم والمحاولة لاحقاً.';
  }

  bool _isInvalidYmBalance(String? bal) {
    if (bal == null) return true;
    final clean = bal.trim();
    if (clean.isEmpty) return true;
    final upper = clean.toUpperCase();
    if (upper == 'CANNOT' ||
        upper == 'ERROR' ||
        upper == 'NULL' ||
        upper == 'N/A' ||
        upper == 'NAN') {
      return true;
    }
    return double.tryParse(clean.replaceAll(RegExp(r'[^0-9.-]'), '')) == null;
  }

  Future<void> _fetchLiveOffers(String phone,
      {bool showDialogOnError = true, bool fromPackagesTab = false}) async {
    if (_isLoadingOffers) return;
    setState(() => _isLoadingOffers = true);
    _lastOffersPhone = phone;
    try {
      final results = await Future.wait([
        TelecomApiService.instance.queryYemenMobileOffers(phone),
        TelecomApiService.instance.queryYemenMobile(phone),
        TelecomApiService.instance.requestSolfa(phone).catchError((_) =>
            const TelecomResponse(resultCode: '-1', resultDesc: '', raw: {})),
      ]);
      final offers = results[0] as List<TelecomOffer>;
      final qRes = results[1] as TelecomResponse;
      final sRes = results[2] as TelecomResponse;

      if (!mounted) return;

      if (!qRes.isSuccess || _isInvalidYmBalance(qRes.balance)) {
        setState(() {
          _liveOffers = [];
          _queryYmBalance = null;
          _queryYmMobileType = null;
          _queryYmSolfa = null;
          _hasQueriedYm = false;
          _isLoadingOffers = false;
        });
        if (showDialogOnError) {
          final errorMsg = _formatTelecomErrorMessage(
            qRes.resultDesc,
            defaultMsg:
                'الرقم غير مسجل في شبكة يمن موبايل أو حدث خطأ أثناء الاستعلام.',
          );
          AppErrorDialog.show(context, errorMsg);
        }
        return;
      }

      final solfa = (sRes.solfa != null &&
              sRes.solfa != '0' &&
              sRes.solfa != 'false')
          ? sRes.solfa
          : (qRes.solfa != null && qRes.solfa != '0' && qRes.solfa != 'false'
              ? qRes.solfa
              : null);

      setState(() {
        _liveOffers = offers;
        _queryYmBalance = qRes.balance;
        _queryYmMobileType = qRes.mobileType == '1' ? 'فوترة' : 'دفع مسبق';
        _queryYmSolfa = solfa;
        _hasQueriedYm = true;
        _isLoadingOffers = false;
      });

      if (_cabinetSettings.loanSounds) {
        if (solfa != null && solfa != '0' && solfa != 'false') {
          SoundService.instance.playSulfa();
        } else {
          SoundService.instance.playNoSulfa();
        }
      }

      if (fromPackagesTab) {
        _triggerSolfaAlertPopup(
            hasSolfa: solfa != null && solfa != '0' && solfa != 'false');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _liveOffers = [];
          _queryYmBalance = null;
          _queryYmMobileType = null;
          _queryYmSolfa = null;
          _hasQueriedYm = false;
          _isLoadingOffers = false;
        });
        if (showDialogOnError) {
          final errorMsg = _formatTelecomErrorMessage(
            e.toString(),
            defaultMsg:
                'حدث خطأ في الاتصال بمزود الخدمة، يرجى المحاولة لاحقاً.',
          );
          AppErrorDialog.show(context, errorMsg);
        }
      }
    }
  }

  Future<void> _onYemenMobileQueryPressed() async {
    final phone = _phoneCtrl.text.replaceAll(RegExp(r'\D'), '').trim();
    if (phone.isEmpty) {
      AppErrorDialog.show(context, 'يرجى إدخال رقم الهاتف أولاً للاستعلام.');
      return;
    }

    if (phone.length < 9) {
      AppErrorDialog.show(
        context,
        'رقم الهاتف غير مكتمل! يرجى إدخال 9 أرقام للاستعلام.',
      );
      return;
    }

    setState(() => _isQueryingYm = true);

    try {
      final results = await Future.wait([
        TelecomApiService.instance.queryYemenMobile(phone),
        TelecomApiService.instance.requestSolfa(phone).catchError((_) =>
            const TelecomResponse(resultCode: '-1', resultDesc: '', raw: {})),
      ]);
      final res = results[0];
      final solfaRes = results[1];

      if (!mounted) return;

      if (!res.isSuccess) {
        setState(() {
          _isQueryingYm = false;
          _hasQueriedYm = false;
          _queryYmBalance = null;
          _queryYmMobileType = null;
          _queryYmSolfa = null;
          _liveOffers = [];
        });
        final errorMsg = _formatTelecomErrorMessage(
          res.resultDesc,
          defaultMsg: 'الرقم غير موجود أو غير مسجل في شبكة يمن موبايل.',
        );
        AppErrorDialog.show(context, errorMsg);
        return;
      }

      final balance = res.balance;
      if (_isInvalidYmBalance(balance)) {
        setState(() {
          _isQueryingYm = false;
          _hasQueriedYm = false;
          _queryYmBalance = null;
          _queryYmMobileType = null;
          _queryYmSolfa = null;
          _liveOffers = [];
        });
        final errorMsg = _formatTelecomErrorMessage(
          res.resultDesc,
          defaultMsg: 'تعذر جلب رصيد الرقم من المزود.',
        );
        AppErrorDialog.show(context, errorMsg);
        return;
      }

      final solfa = (solfaRes.solfa != null &&
              solfaRes.solfa != '0' &&
              solfaRes.solfa != 'false')
          ? solfaRes.solfa
          : (res.solfa != null && res.solfa != '0' && res.solfa != 'false'
              ? res.solfa
              : null);

      setState(() {
        _queryYmBalance = balance;
        _queryYmMobileType = res.mobileType == '1' ? 'فوترة' : 'دفع مسبق';
        _queryYmSolfa = solfa;
        _hasQueriedYm = true;
        _isQueryingYm = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _isQueryingYm = false;
          _hasQueriedYm = false;
          _queryYmBalance = null;
          _queryYmMobileType = null;
          _queryYmSolfa = null;
          _liveOffers = [];
        });
        final errorMsg = _formatTelecomErrorMessage(
          e.toString(),
          defaultMsg:
              'حدث خطأ في الاتصال، يرجى التحقق من اتصالك بالإنترنت والمحاولة لاحقاً.',
        );
        AppErrorDialog.show(context, errorMsg);
      }
    } finally {
      if (mounted && _isQueryingYm) {
        setState(() => _isQueryingYm = false);
      }
    }
  }

  void _onAmountChanged() {
    final val = double.tryParse(_amountCtrl.text.trim()) ?? 0;
    if (val > 0) {
      if (_currentType == NetworkType.yemenMobile) {
        final net = val * (1.0 - 0.174);
        _taxAmountCtrl.text = net.toStringAsFixed(2);
      } else if (_currentType == NetworkType.you) {
        // نسبة صافي يو: 82.98755% (100 -> 82.99 و 1000 -> 829.88)
        final net = val / 1.205;
        _taxAmountCtrl.text = net.toStringAsFixed(2);
      } else {
        final net = (val / 1.05).round();
        _taxAmountCtrl.text = '$net';
      }
    } else {
      _taxAmountCtrl.text = '';
    }
  }

  NetworkType _detectNetwork(String digits) {
    if (digits.isEmpty || digits == '7') {
      return NetworkType.unknown;
    }
    if (digits.startsWith('77') || digits.startsWith('78')) {
      return NetworkType.yemenMobile;
    }
    if (digits.startsWith('73')) {
      return NetworkType.you;
    }
    if (digits.startsWith('71') || digits.startsWith('72')) {
      return NetworkType.sabafon;
    }
    if (digits.startsWith('70')) {
      return NetworkType.wai;
    }
    if (digits.startsWith('79')) {
      return NetworkType.adenNet;
    }
    if (digits.startsWith('10')) {
      return NetworkType.yemen4G;
    }
    if (RegExp(r'^0[0-9]').hasMatch(digits)) {
      return NetworkType.emenNet;
    }
    return NetworkType.unknown;
  }

  NetworkConfig get _cfg => _networkConfigs[_currentType]!;
  Color get _c {
    if (_currentType == NetworkType.emenNet ||
        _currentType == NetworkType.hatif) {
      if (_selectedTabIndex == 1) {
        return const Color(0xFFF18312); // الهاتف الثابت
      }
      return const Color(0xFF302C81); // الإنترنت الأرضي
    }
    if (_currentType == NetworkType.adenNet) {
      return const Color(0xFF00BAC6); // عدن نت الأساسي
    }
    return _cfg.primaryColor;
  }

  Color get _tabIndicatorColor {
    if (_currentType == NetworkType.adenNet) {
      return const Color(0xFF9DDDE1); // لون تبويب عدن نت المحدد
    }
    if (_currentType == NetworkType.emenNet ||
        _currentType == NetworkType.hatif) {
      if (_selectedTabIndex == 1) {
        return const Color(0xFFF18312); // لون شريط الهاتف الثابت
      }
      return const Color(0xFF302C81); // لون شريط الإنترنت الأرضي
    }
    return _c;
  }

  Color get _tabSelectedTextColor {
    if (_currentType == NetworkType.adenNet) {
      return const Color(0xFF00494E);
    }
    if (_currentType == NetworkType.emenNet ||
        _currentType == NetworkType.hatif) {
      return Colors.white; // ولون النص ابيض
    }
    if (_currentType == NetworkType.you) {
      return const Color(0xFF29251B);
    }
    return Colors.white;
  }

  Future<void> _pickContact() async {
    final picked = await ContactPickerService.pickPhoneContact();
    if (picked == null || !mounted) return;
    setState(() {
      _phoneCtrl.text = picked.number;
      _phoneCtrl.selection = TextSelection.fromPosition(
          TextPosition(offset: picked.number.length));
      _phoneContactName = picked.name.isNotEmpty ? picked.name : null;
    });
  }

  Future<void> _onQueryPressed(
      {String? customPhone, String? customType}) async {
    final phone = (customPhone ?? _phoneCtrl.text).trim();
    if (phone.isEmpty) {
      AppErrorDialog.show(context, 'يرجى إدخال رقم الهاتف أولاً للاستعلام.');
      return;
    }

    final reqLen = _requiredPhoneLength(_currentType);
    if (phone.length < reqLen) {
      AppErrorDialog.show(
        context,
        'رقم الهاتف غير مكتمل! يرجى إدخال $reqLen أرقام للاستعلام.',
      );
      return;
    }

    AppLoadingOverlay.show(
      context,
      message: 'جاري الاستعلام عن بيانات الرقم عبر مزود الخدمة...',
    );

    try {
      TelecomResponse res;
      final postType = customType ?? (_selectedTabIndex == 1 ? 'line' : 'adsl');
      switch (_currentType) {
        case NetworkType.yemenMobile:
          res = await TelecomApiService.instance.queryYemenMobile(phone);
          break;
        case NetworkType.yemen4G:
          res = await TelecomApiService.instance.queryYemen4G(phone);
          break;
        case NetworkType.adenNet:
          res = await TelecomApiService.instance.queryAdenNet(phone);
          break;
        case NetworkType.emenNet:
        case NetworkType.hatif:
          res = await TelecomApiService.instance
              .queryLandlineAdsl(phone, type: postType);
          break;
        default:
          res = await TelecomApiService.instance.queryYemenMobile(phone);
          break;
      }

      AppLoadingOverlay.hide();
      if (!mounted) return;

      if (!res.isSuccess) {
        final errorMsg = _formatTelecomErrorMessage(
          res.resultDesc,
          defaultMsg:
              'الرقم غير موجود أو حدث خطأ أثناء الاستعلام من مزود الخدمة.',
        );
        AppErrorDialog.show(context, errorMsg);
        return;
      }

      if (_currentType == NetworkType.yemen4G) {
        _parseAndSetYemen4GQuery(res);
        HapticFeedback.mediumImpact();
        return;
      }

      if (_currentType == NetworkType.emenNet ||
          _currentType == NetworkType.hatif) {
        final isLine = postType == 'line';
        if (isLine) {
          _parseAndSetLandlineQuery(res);
        } else {
          _parseAndSetInternetQuery(res);
        }
        HapticFeedback.mediumImpact();
        return;
      }

      _showQueryResultModal(res, phone);
    } catch (e) {
      AppLoadingOverlay.hide();
      if (mounted) {
        final errorMsg = _formatTelecomErrorMessage(
          e.toString(),
          defaultMsg: 'حدث خطأ في الاتصال بمزود الخدمة، يرجى المحاولة لاحقاً.',
        );
        AppErrorDialog.show(context, errorMsg);
      }
    } finally {
      AppLoadingOverlay.hide();
    }
  }

  void _parseAndSetYemen4GQuery(TelecomResponse res) {
    String balanceText = 'GB 0.0';
    String priceText = '2400 ر.ي';
    String expiryText = '--';

    String normalizeDigits(String input) {
      const ar = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
      const en = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
      var r = input;
      for (var i = 0; i < 10; i++) {
        r = r.replaceAll(ar[i], en[i]);
      }
      return r;
    }

    final textSources = <String>[
      res.resultDesc,
      res.balance ?? '',
      '${res.raw['resultDesc'] ?? ''}',
      '${res.raw['message'] ?? ''}',
      '${res.raw['msg'] ?? ''}',
      '${res.raw['note'] ?? ''}',
      '${res.raw['details'] ?? ''}',
      '${res.raw['info'] ?? ''}',
      '${res.raw['data'] ?? ''}',
    ];
    final rawDesc = normalizeDigits(
        textSources.where((s) => s.trim().isNotEmpty).join(' '));
    final rawMap = res.raw;

    dynamic rawBal = rawMap['avblnce'] ??
        rawMap['balance'] ??
        rawMap['remain'] ??
        rawMap['remain_balance'] ??
        rawMap['remainAmount'] ??
        res.balance;
    if (rawBal != null &&
        rawBal.toString().trim().isNotEmpty &&
        rawBal.toString().trim() != '0') {
      final s = normalizeDigits(rawBal.toString().trim());
      final numMatch = RegExp(r'([0-9.]+\s*(?:GB|جيجا|ميجا|MB|KB|كيلوبايت)?)',
              caseSensitive: false)
          .firstMatch(s);
      if (numMatch != null && !s.contains('تأريخ') && !s.contains('قيمة')) {
        balanceText = numMatch.group(1)!.trim();
      } else {
        final balMatch = RegExp(
          r'(?:رصيد الباقة|الرصيد المتبقي|الرصيد|المتبقي)[:\s]*([0-9.]+\s*(?:GB|جيجا|ميجا|MB|KB|كيلوبايت)?)',
          caseSensitive: false,
        ).firstMatch(s);
        if (balMatch != null && balMatch.group(1) != null) {
          balanceText = balMatch.group(1)!.trim();
        } else {
          balanceText = s;
        }
      }
    } else {
      final balMatch = RegExp(
        r'(?:رصيد الباقة|الرصيد المتبقي|الرصيد|المتبقي)[:\s]*([0-9.]+\s*(?:GB|جيجا|ميجا|MB|KB|كيلوبايت)?)',
        caseSensitive: false,
      ).firstMatch(rawDesc);
      if (balMatch != null && balMatch.group(1) != null) {
        balanceText = balMatch.group(1)!.trim();
      } else {
        final numGbMatch =
            RegExp(r'([0-9.]+\s*(?:GB|جيجا|MB|KB))', caseSensitive: false)
                .firstMatch(rawDesc);
        if (numGbMatch != null) {
          balanceText = numGbMatch.group(1)!.trim();
        } else if (res.balance != null && res.balance!.isNotEmpty) {
          balanceText = res.balance!;
        }
      }
    }

    double? detectedPackagePrice;

    final directKeys = [
      'baga_amount',
      'bagaAmount',
      'baqa_amount',
      'baqaAmount',
      'minamtobill',
      'package_price',
      'packagePrice',
      'pkg_price',
      'pkgPrice',
      'package_cost',
      'plan_price',
      'planPrice',
      'package_amount',
      'packageAmount',
      'monthly_fee',
      'monthlyFee',
    ];

    for (final k in directKeys) {
      if (rawMap[k] != null && rawMap[k].toString().trim().isNotEmpty) {
        final clean = normalizeDigits(rawMap[k].toString())
            .replaceAll(RegExp(r'[^0-9.]'), '');
        final v = double.tryParse(clean);
        if (v != null && v > 0) {
          detectedPackagePrice = v;
          break;
        }
      }
    }

    if (detectedPackagePrice == null && rawMap['size'] != null) {
      final s = rawMap['size'].toString();
      if (s.contains('60')) {
        detectedPackagePrice = 8000;
      } else if (s.contains('25')) {
        detectedPackagePrice = 4000;
      } else if (s.contains('15')) {
        detectedPackagePrice = 2400;
      } else if (s.contains('130')) {
        detectedPackagePrice = 16000;
      } else if (s.contains('250')) {
        detectedPackagePrice = 26000;
      } else if (s.contains('500')) {
        detectedPackagePrice = 46000;
      }
    }

    final allTextSources = <String>[
      '${rawMap['balance'] ?? ''}',
      res.balance ?? '',
      res.resultDesc,
      '${rawMap['resultDesc'] ?? ''}',
      '${rawMap['message'] ?? ''}',
      '${rawMap['msg'] ?? ''}',
      '${rawMap['note'] ?? ''}',
      '${rawMap['details'] ?? ''}',
      '${rawMap['info'] ?? ''}',
      '${rawMap['data'] ?? ''}',
      '${rawMap['package_name'] ?? ''}',
      '${rawMap['packageName'] ?? ''}',
      '${rawMap['package'] ?? ''}',
      '${rawMap['plan_name'] ?? ''}',
      '${rawMap['planName'] ?? ''}',
      '${rawMap['plan'] ?? ''}',
      '${rawMap['offer_name'] ?? ''}',
      '${rawMap['offerName'] ?? ''}',
      '${rawMap['offer'] ?? ''}',
      '${rawMap['offertype'] ?? ''}',
      '${rawMap['profile'] ?? ''}',
      '${rawMap['profile_name'] ?? ''}',
      '${rawMap['service_name'] ?? ''}',
    ];
    final queryText = repairMojibake(
      normalizeDigits(
          allTextSources.where((s) => s.trim().isNotEmpty).join(' ')),
    ).replaceAll(',', '').replaceAll('،', '');

    if (detectedPackagePrice == null) {
      final priceMatch = RegExp(
        r'(?:قيمة الباقة|سعر الباقة|مبلغ الباقة|اقل مبلغ سداد|أقل مبلغ سداد|الباقة|باقة)[:\s=]*([0-9]+)',
        caseSensitive: false,
      ).firstMatch(queryText);

      if (priceMatch != null && priceMatch.group(1) != null) {
        final p = double.tryParse(priceMatch.group(1)!);
        if (p != null && p > 0) {
          if (p == 60) {
            detectedPackagePrice = 8000;
          } else if (p == 25) {
            detectedPackagePrice = 4000;
          } else if (p == 15) {
            detectedPackagePrice = 2400;
          } else if (p == 130) {
            detectedPackagePrice = 16000;
          } else if (p == 250) {
            detectedPackagePrice = 26000;
          } else if (p == 500) {
            detectedPackagePrice = 46000;
          } else {
            detectedPackagePrice = p;
          }
        }
      }
    }

    if (detectedPackagePrice == null) {
      final officialPrices = [46000, 26000, 16000, 8000, 4000, 2400];
      for (final p in officialPrices) {
        final pRegex = RegExp('(?:^|[^0-9])$p(?:[^0-9]|\$)');
        if (pRegex.hasMatch(queryText)) {
          detectedPackagePrice = p.toDouble();
          break;
        }
      }
    }

    if (detectedPackagePrice == null) {
      final tierPatterns = [
        RegExp(
            r'(?:باقة|الباقة|سعة|حجم|خطة|الخطة|نوع|اشتراك|الاشتراك|profile|plan|pkg|offer)\s*(?:ال|الـ)?\s*(500|250|130|60|25|15)\b',
            caseSensitive: false),
        RegExp(r'4G[_\-\s]*(500|250|130|60|25|15)\b', caseSensitive: false),
        RegExp(r'\b(500|250|130|60|25|15)\s*(?:جيجا|جيجابايت|GB|G|gig|قيقا)\b',
            caseSensitive: false),
        RegExp(r'(?:من|من أصل|إجمالي|سعة|\/)\s*(500|250|130|60|25|15)\b',
            caseSensitive: false),
        RegExp(r'\b(500|250|130|60|25|15)\s*(?:جيجا|GB)?\s*(?:باقة|الباقة)',
            caseSensitive: false),
      ];

      for (final pat in tierPatterns) {
        final m = pat.firstMatch(queryText);
        if (m != null && m.group(1) != null) {
          final size = int.tryParse(m.group(1)!);
          if (size == 500) {
            detectedPackagePrice = 46000;
          } else if (size == 250) {
            detectedPackagePrice = 26000;
          } else if (size == 130) {
            detectedPackagePrice = 16000;
          } else if (size == 60) {
            detectedPackagePrice = 8000;
          } else if (size == 25) {
            detectedPackagePrice = 4000;
          } else if (size == 15) {
            detectedPackagePrice = 2400;
          }
          if (detectedPackagePrice != null) break;
        }
      }
    }

    if (detectedPackagePrice == null) {
      final genericMatch = RegExp(
        r'(?:قيمة الباقة|سعر الباقة|مبلغ الباقة|الباقة|باقة|سعر|قيمة|مبلغ)[:\s=]*([0-9]+)',
        caseSensitive: false,
      ).firstMatch(queryText);
      if (genericMatch != null && genericMatch.group(1) != null) {
        final v = double.tryParse(genericMatch.group(1)!);
        if (v != null && v > 0) {
          if (v == 60) {
            detectedPackagePrice = 8000;
          } else if (v == 25) {
            detectedPackagePrice = 4000;
          } else if (v == 15) {
            detectedPackagePrice = 2400;
          } else if (v == 130) {
            detectedPackagePrice = 16000;
          } else if (v == 250) {
            detectedPackagePrice = 26000;
          } else if (v == 500) {
            detectedPackagePrice = 46000;
          } else if (v >= 1000) {
            detectedPackagePrice = v;
          }
        }
      }
    }

    if (detectedPackagePrice != null && detectedPackagePrice > 0) {
      priceText = '${detectedPackagePrice.toInt()} ر.ي';
    } else {
      priceText = '--';
    }

    String? realDateStr;

    final possibleKeys = [
      'expire_date',
      'expiry_date',
      'expiry',
      'expireDate',
      'expiryDate',
      'exp_date',
      'expDate',
      'end_date',
      'endDate',
      'date',
      'expire',
      'expiration',
      'expiration_date',
      'validity',
      'validity_date',
      'valid_to',
      'validTo',
      'stop_date',
      'stopDate',
      'due_date',
    ];

    for (final k in possibleKeys) {
      if (rawMap[k] != null && rawMap[k].toString().trim().isNotEmpty) {
        final val = normalizeDigits(rawMap[k].toString().trim());
        if (val != '--' && val != '0' && val != 'false') {
          realDateStr = val;
          break;
        }
      }
    }

    if (realDateStr == null) {
      for (final subKey in ['data', 'result', 'details', 'info']) {
        if (rawMap[subKey] is Map) {
          final subMap = rawMap[subKey] as Map;
          for (final k in possibleKeys) {
            if (subMap[k] != null && subMap[k].toString().trim().isNotEmpty) {
              final val = normalizeDigits(subMap[k].toString().trim());
              if (val != '--' && val != '0' && val != 'false') {
                realDateStr = val;
                break;
              }
            }
          }
          if (realDateStr != null) break;
        }
      }
    }

    if (realDateStr == null) {
      final labeledMatch = RegExp(
        r'(?:تاريخ|تأريخ|انتهاء|الانتهاء|الصلاحية|صلاحية|ينتهي|تنتهي|نهاية|exp(?:ire|iry)?)\s*(?:الاشتراك|الباقة|الخدمة)?[:\s=]*(\d{4}[-/.]\d{1,2}[-/.]\d{1,2}|\d{1,2}[-/.]\d{1,2}[-/.]\d{4})',
        caseSensitive: false,
      ).firstMatch(rawDesc);
      if (labeledMatch != null && labeledMatch.group(1) != null) {
        realDateStr = labeledMatch.group(1)!.trim();
      } else {
        final dateMatch = RegExp(
          r'(\d{4}[-/.]\d{1,2}[-/.]\d{1,2}|\d{1,2}[-/.]\d{1,2}[-/.]\d{4})',
        ).firstMatch(rawDesc);
        if (dateMatch != null && dateMatch.group(1) != null) {
          realDateStr = dateMatch.group(1)!.trim();
        }
      }
    }

    if (realDateStr != null && realDateStr.isNotEmpty) {
      final formatted = _formatYemen4GDate(realDateStr);
      if (formatted.isNotEmpty &&
          !formatted.contains('..') &&
          !formatted.contains('--')) {
        expiryText = formatted;
      } else {
        expiryText = realDateStr;
      }
    } else {
      expiryText = '- -';
    }

    setState(() {
      _hasQueried4G = true;
      _query4GBalance = balanceText;
      _query4GPackagePrice = priceText;
      _query4GExpiry = expiryText;
    });
  }

  String _formatYemen4GDate(String input) {
    try {
      final dateOnly = input.trim().split(' ').first.split('T').first;
      final clean = dateOnly.replaceAll('/', '-').replaceAll('.', '-');
      final parts = clean.split('-');
      if (parts.length == 3) {
        if (parts[0].length == 4) {
          return '${parts[2].padLeft(2, '0')}/${parts[1].padLeft(2, '0')}/${parts[0]}';
        } else if (parts[2].length == 4) {
          return '${parts[0].padLeft(2, '0')}/${parts[1].padLeft(2, '0')}/${parts[2]}';
        }
      }
      return dateOnly.replaceAll('-', '/');
    } catch (_) {
      return input;
    }
  }

  void _parseAndSetInternetQuery(TelecomResponse res) {
    String balanceText = '--';
    String priceText = '--';
    String expiryText = '--';

    String normalizeDigits(String input) {
      const ar = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
      const en = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
      var r = input;
      for (var i = 0; i < 10; i++) {
        r = r.replaceAll(ar[i], en[i]);
      }
      return r;
    }

    final textSources = <String>[
      res.resultDesc,
      res.balance ?? '',
      '${res.raw['resultDesc'] ?? ''}',
      '${res.raw['message'] ?? ''}',
      '${res.raw['balance'] ?? ''}',
      '${res.raw['remain'] ?? ''}',
      '${res.raw['details'] ?? ''}',
    ];
    final combinedText = normalizeDigits(
        textSources.where((s) => s.trim().isNotEmpty).join(' '));
    final rawMap = res.raw;

    dynamic rawBal = rawMap['balance'] ?? rawMap['remain'] ?? res.balance;
    if (rawBal != null &&
        rawBal.toString().trim().isNotEmpty &&
        rawBal.toString().trim() != '0') {
      final s = normalizeDigits(rawBal.toString().trim());
      final numMatch = RegExp(r'([0-9.]+)').firstMatch(s);
      balanceText = numMatch != null ? 'GB ${numMatch.group(1)}' : s;
    } else {
      final balMatch = RegExp(
        r'(?:الرصيد المتبقي|الرصيد|المتبقي)[:\s]*([0-9.]+\s*(?:GB|جيجا|ميجا|MB)?)',
        caseSensitive: false,
      ).firstMatch(combinedText);
      if (balMatch != null && balMatch.group(1) != null) {
        final b = balMatch.group(1)!.trim();
        final numMatch = RegExp(r'([0-9.]+)').firstMatch(b);
        balanceText = numMatch != null ? 'GB ${numMatch.group(1)}' : b;
      } else {
        final gbMatch =
            RegExp(r'([0-9.]+\s*GB|GB\s*[0-9.]+)', caseSensitive: false)
                .firstMatch(combinedText);
        if (gbMatch != null) {
          final clean =
              gbMatch.group(1)!.replaceAll(RegExp(r'[^0-9.]'), '').trim();
          balanceText = 'GB $clean';
        }
      }
    }

    double? detectedPrice;

    final explicitPriceKeys = [
      'package_price',
      'packagePrice',
      'plan_price',
      'pkg_price',
      'sub_amount',
      'package_amount',
      'subscription_price',
      'monthly_fee',
      'price',
      'amount',
    ];
    for (final k in explicitPriceKeys) {
      if (rawMap[k] != null) {
        final clean = normalizeDigits(rawMap[k].toString())
            .replaceAll(RegExp(r'[^0-9.]'), '');
        final val = double.tryParse(clean);
        if (val != null && val > 0) {
          detectedPrice = val;
          break;
        }
      }
    }

    if (detectedPrice == null || detectedPrice <= 0) {
      final patterns = [
        RegExp(
            r'(?:قيمة|سعر|مبلغ|تكلفة)\s*(?:الباقة|الاشتراك|التجديد|الخدمة)[:\s=]*([0-9]+)'),
        RegExp(r'(?:الباقة|الاشتراك|التجديد)[:\s=]*([0-9]+)\s*(?:ر\.?ي|ريال)'),
        RegExp(
            r'([0-9]+)\s*(?:ر\.?ي|ريال)\s*(?:قيمة|سعر)?\s*(?:الباقة|التجديد|الاشتراك)'),
      ];
      for (final pat in patterns) {
        final m = pat.firstMatch(combinedText);
        if (m != null && m.group(1) != null) {
          final v = double.tryParse(m.group(1)!);
          if (v != null && v > 0) {
            detectedPrice = v;
            break;
          }
        }
      }
    }

    const knownAdslPrices = [
      59850,
      39900,
      39375,
      26250,
      15750,
      12600,
      10500,
      6930,
      4725,
      3150,
      2520,
      1575
    ];
    if (detectedPrice == null || detectedPrice <= 0) {
      for (final p in knownAdslPrices) {
        final pat = RegExp('(?:^|[^0-9])$p(?:[^0-9]|\$)');
        if (pat.hasMatch(combinedText)) {
          detectedPrice = p.toDouble();
          break;
        }
      }
    }

    if (detectedPrice == null || detectedPrice <= 0) {
      if (RegExp(r'(?:720\s*GB|720\s*جيجا)', caseSensitive: false)
          .hasMatch(combinedText)) {
        detectedPrice = 59850;
      } else if (RegExp(r'(?:480\s*GB|480\s*جيجا)', caseSensitive: false)
          .hasMatch(combinedText)) {
        detectedPrice = 39900;
      } else if (RegExp(r'(?:420\s*GB|420\s*جيجا)', caseSensitive: false)
          .hasMatch(combinedText)) {
        detectedPrice = 39375;
      } else if (RegExp(r'(?:280\s*GB|280\s*جيجا)', caseSensitive: false)
          .hasMatch(combinedText)) {
        detectedPrice = 26250;
      } else if (RegExp(r'(?:188\s*GB|188\s*جيجا)', caseSensitive: false)
          .hasMatch(combinedText)) {
        detectedPrice = 15750;
      } else if (RegExp(r'(?:120\s*GB|120\s*جيجا)', caseSensitive: false)
          .hasMatch(combinedText)) {
        detectedPrice = 12600;
      } else if (RegExp(r'(?:100\s*GB|100\s*جيجا)', caseSensitive: false)
          .hasMatch(combinedText)) {
        detectedPrice = 10500;
      } else if (RegExp(r'(?:66\s*GB|66\s*جيجا)', caseSensitive: false)
          .hasMatch(combinedText)) {
        detectedPrice = 6930;
      } else if (RegExp(r'(?:50\s*GB|50\s*جيجا)', caseSensitive: false)
          .hasMatch(combinedText)) {
        detectedPrice = 4725;
      } else if (RegExp(r'(?:24\s*GB|24\s*جيجا)', caseSensitive: false)
          .hasMatch(combinedText)) {
        detectedPrice = combinedText.contains('2') ? 2520 : 3150;
      } else if (RegExp(r'(?:10\s*GB|10\s*جيجا)', caseSensitive: false)
          .hasMatch(combinedText)) {
        detectedPrice = 1575;
      }
    }

    if (detectedPrice != null && detectedPrice > 0) {
      priceText = '${detectedPrice.toInt()} ر.ي';
    } else {
      priceText = '--';
    }

    String? realDateStr;
    final possibleKeys = [
      'expire_date',
      'expiry_date',
      'expiry',
      'expireDate',
      'expiryDate',
      'exp_date',
      'expDate',
      'end_date',
      'endDate',
      'date',
      'expire',
      'validity',
      'valid_to',
      'stop_date',
    ];
    for (final k in possibleKeys) {
      if (rawMap[k] != null && rawMap[k].toString().trim().isNotEmpty) {
        final val = normalizeDigits(rawMap[k].toString().trim());
        if (val != '--' && val != '0' && val != 'false') {
          realDateStr = val;
          break;
        }
      }
    }
    if (realDateStr == null) {
      final labeledMatch = RegExp(
        r'(?:تاريخ|تأريخ|انتهاء|الانتهاء|الصلاحية|صلاحية|ينتهي|تنتهي)\s*(?:الاشتراك|الباقة|الخدمة)?[:\s=]*(\d{4}[-/.]\d{1,2}[-/.]\d{1,2}|\d{1,2}[-/.]\d{1,2}[-/.]\d{4})',
        caseSensitive: false,
      ).firstMatch(combinedText);
      if (labeledMatch != null && labeledMatch.group(1) != null) {
        realDateStr = labeledMatch.group(1)!.trim();
      } else {
        final dateMatch = RegExp(
                r'(\d{4}[-/.]\d{1,2}[-/.]\d{1,2}|\d{1,2}[-/.]\d{1,2}[-/.]\d{4})')
            .firstMatch(combinedText);
        if (dateMatch != null && dateMatch.group(1) != null) {
          realDateStr = dateMatch.group(1)!.trim();
        }
      }
    }

    if (realDateStr != null && realDateStr.isNotEmpty) {
      expiryText = _formatYemen4GDate(realDateStr);
    }

    setState(() {
      _hasQueriedInternet = true;
      _queryInternetBalance = balanceText;
      _queryInternetPackagePrice = priceText;
      _queryInternetExpiry = expiryText;
    });
  }

  void _parseAndSetLandlineQuery(TelecomResponse res) {
    String normalizeDigits(String input) {
      const ar = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
      const en = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
      var r = input;
      for (var i = 0; i < 10; i++) {
        r = r.replaceAll(ar[i], en[i]);
      }
      return r;
    }

    final rawMap = res.raw;

    double? currentBillVal;

    final explicitCurrentBillKeys = [
      'current_bill',
      'currentBill',
      'cur_bill',
      'curBill',
      'current_amount',
      'currentAmount',
      'bill_amount',
      'billAmount',
      'invoice_amount',
      'invoiceAmount',
      'bill',
    ];

    for (final k in explicitCurrentBillKeys) {
      if (rawMap[k] != null) {
        final clean = normalizeDigits(rawMap[k].toString())
            .replaceAll(RegExp(r'[^0-9.]'), '');
        final v = double.tryParse(clean);
        if (v != null && v > 0) {
          currentBillVal = v;
          break;
        }
      }
    }

    if (currentBillVal == null) {
      for (final subKey in ['data', 'result', 'details', 'info']) {
        if (rawMap[subKey] is Map) {
          final subMap = rawMap[subKey] as Map;
          for (final k in explicitCurrentBillKeys) {
            if (subMap[k] != null) {
              final clean = normalizeDigits(subMap[k].toString())
                  .replaceAll(RegExp(r'[^0-9.]'), '');
              final v = double.tryParse(clean);
              if (v != null && v > 0) {
                currentBillVal = v;
                break;
              }
            }
          }
          if (currentBillVal != null) break;
        }
      }
    }

    if (currentBillVal == null) {
      final desc = normalizeDigits(res.resultDesc);
      final match = RegExp(
        r'(?:الفاتورة الحالية|فاتورة الشهر|مبلغ الفاتورة الحالية|قيمة الفاتورة الحالية|الفاتورة)[:\s]*([0-9.]+)',
      ).firstMatch(desc);
      if (match != null && match.group(1) != null) {
        final v = double.tryParse(match.group(1)!);
        if (v != null && v > 0) {
          currentBillVal = v;
        }
      }
    }

    final descText = res.resultDesc.isNotEmpty
        ? repairMojibake(res.resultDesc)
        : 'تم الاستعلام بنجاح';

    setState(() {
      _hasQueriedLandline = true;
      if (currentBillVal != null && currentBillVal > 0) {
        _queryLandlineAmount = '${currentBillVal.toStringAsFixed(0)} ر.ي';
        _amountCtrl.text = currentBillVal.toStringAsFixed(0);
      } else {
        _queryLandlineAmount = '';
        _amountCtrl.text = '';
      }
      _queryLandlineDesc = descText;
    });
  }

  void _showQueryResultModal(TelecomResponse res, String phone) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 48,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _c.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child:
                        Icon(Icons.info_outline_rounded, color: _c, size: 28),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'نتيجة استعلام ${_cfg.title}',
                          style: StarTheme.font(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        Text(
                          'الرقم: $phone',
                          style: StarTheme.font(
                            fontSize: 13,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              if (res.balance != null) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _c.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _c.withValues(alpha: 0.25)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'الرصيد المتوفر:',
                        style: StarTheme.font(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.black87,
                        ),
                      ),
                      Text(
                        '${res.balance} ريال',
                        style: StarTheme.font(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: _c,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (res.mobileType != null) ...[
                _buildInfoRow(
                  'نوع الخط:',
                  res.mobileType == '0'
                      ? 'دفع مسبق (Prepaid)'
                      : res.mobileType == '1'
                          ? 'فوترة (Postpaid)'
                          : res.mobileType!,
                  Icons.sim_card_rounded,
                ),
                const SizedBox(height: 8),
              ],
              if (res.solfa != null) ...[
                Builder(builder: (context) {
                  final isLoaned = res.solfa != null &&
                      res.solfa != '0' &&
                      res.solfa != 'false';
                  return _buildInfoRow(
                    'حالة السلفة:',
                    isLoaned ? 'متسلف' : 'غير متسلف',
                    Icons.credit_score_rounded,
                    valueColor: isLoaned
                        ? const Color(0xFFDC2626)
                        : const Color(0xFF16A34A),
                  );
                }),
                const SizedBox(height: 8),
              ],
              if (res.resultDesc.isNotEmpty && res.resultDesc != 'success') ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.amber[50],
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.amber[300]!),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_rounded,
                          color: Colors.amber[900], size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _formatTelecomErrorMessage(res.resultDesc),
                          style: StarTheme.font(
                            fontSize: 13,
                            color: Colors.amber[900],
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              const SizedBox(height: 10),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: _c,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  if (res.balance != null && _amountCtrl.text.isEmpty) {
                    final numBal = double.tryParse(res.balance!) ?? 0;
                    if (numBal < 0) {
                      _amountCtrl.text = (-numBal).toStringAsFixed(0);
                    }
                  }
                },
                child: Text(
                  'موافق',
                  style: StarTheme.font(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, IconData icon,
      {Color? valueColor}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: _c),
          const SizedBox(width: 8),
          Text(
            label,
            style: StarTheme.font(fontSize: 13, color: Colors.grey[700]),
          ),
          const Spacer(),
          Text(
            value,
            style: StarTheme.font(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: valueColor ?? Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  String _determineRateServiceKey({
    required String serviceName,
    required String categoryName,
    bool useNorthGate = false,
  }) {
    switch (_currentType) {
      case NetworkType.yemenMobile:
        return useNorthGate ? 'yemen_mobile_north' : 'yemen_mobile';

      case NetworkType.you:
        if (categoryName.contains('الموحد') ||
            categoryName.contains('unified') ||
            serviceName.contains('الموحد')) {
          return 'you_unified';
        }
        return 'you_general';

      case NetworkType.sabafon:
        if (_selectedTabIndex == 0 || categoryName.contains('وحدات')) {
          return 'sabafon_units';
        }
        final catLower = categoryName.toLowerCase();
        if (catLower.contains('جنوب') ||
            catLower.contains('امان') ||
            catLower.contains('تواصل') ||
            catLower.contains('انترنت جنوب')) {
          return 'sabafon_south';
        }
        return 'sabafon_general';

      case NetworkType.wai:
        if (_selectedTabIndex == 0 || categoryName.contains('رصيد')) {
          return 'y_credit';
        }
        return 'y_packages';

      case NetworkType.adenNet:
        return 'aden_net';

      case NetworkType.yemen4G:
        return 'yemen_4g';

      case NetworkType.emenNet:
      case NetworkType.hatif:
        return 'internet_telephone';

      default:
        return 'yemen_mobile';
    }
  }

  Future<void> _showYemenMobileConfirmSheet({
    required String serviceName,
    required String categoryName,
    required String phone,
    required double amount,
    String? serviceOverride,
    String? israsid,
    String? offerid,
    String? packageid,
    String? numParam,
    String? lineType,
    bool isPackage = false,
  }) async {
    FocusScope.of(context).unfocus();
    _phoneFocus.unfocus();
    _amountFocus.unfocus();
    SystemChannels.textInput.invokeMethod('TextInput.hide');

    AppLoadingOverlay.show(context);
    try {
      await AppConfigService.instance.fetchLiveConfig(force: true);
    } catch (_) {}
    AppLoadingOverlay.hide();
    if (!mounted) return;

    final controlKey = switch (_currentType) {
      NetworkType.yemenMobile => 'yemen_mobile',
      NetworkType.you => 'you',
      NetworkType.sabafon => 'sabafon',
      NetworkType.wai => 'wy',
      NetworkType.yemen4G => 'yemen_4g',
      NetworkType.adenNet => 'aden_net',
      NetworkType.emenNet || NetworkType.hatif => 'internet_and_telephone',
      _ => 'yemen_mobile',
    };
    if (!AppConfigService.instance.ensureServiceAvailable(context, controlKey)) {
      return;
    }

    final isYmDirectCredit = (_currentType == NetworkType.yemenMobile ||
            serviceName.contains('يمن موبايل')) &&
        !isPackage &&
        offerid == null &&
        packageid == null;
    if (isYmDirectCredit && amount < 21) {
      AppErrorDialog.show(
        context,
        'أقل مبلغ سداد مباشر ليمن موبايل هو 21 ريال.',
      );
      return;
    }

    final isYm = _currentType == NetworkType.yemenMobile ||
        serviceName.contains('يمن موبايل');
    // في سداد الرصيد المباشر ليمن موبايل لا يتم إضافة السلفة؛ تُضاف السلفة فقط عند تفعيل باقة
    final hasSulfa = isYm &&
        isPackage &&
        _queryYmSolfa != null &&
        _queryYmSolfa != '0' &&
        _queryYmSolfa != 'false';
    final solfaNum = hasSulfa
        ? (double.tryParse(_queryYmSolfa!.replaceAll(RegExp(r'[^0-9.]'), '')) ??
            0.0)
        : 0.0;

    final cleanPhoneDigits = phone.replaceAll(RegExp(r'\D'), '');
    final bool useNorthGate = _currentType == NetworkType.yemenMobile &&
        _isNorthGate &&
        cleanPhoneDigits.length == 9 &&
        (cleanPhoneDigits.startsWith('77') ||
            cleanPhoneDigits.startsWith('78')) &&
        cleanPhoneDigits == _northGatePhone;
    final effectiveServiceName =
        useNorthGate ? 'يمن موبايل (بوابة الشمال)' : serviceName;
    final effectiveServiceOverride =
        useNorthGate ? 'yemen_north' : serviceOverride;

    final serviceKey = _determineRateServiceKey(
      serviceName: serviceName,
      categoryName: categoryName,
      useNorthGate: useNorthGate,
    );
    final rate =
        AppConfigService.instance.getRateForService(serviceKey: serviceKey);
    final rateDisplay = AppConfigService.instance.formatRateDisplay(rate);
    final calculatedBase = AppConfigService.instance.calculateFinalAmount(
      baseAmount: amount,
      serviceKey: serviceKey,
    );

    // إذا كانت بوابة الشمال، السلفة تضرب بنفس النسبة كما طلب المستخدم تماماً
    final effectiveSolfaNum =
        useNorthGate && rate > 0 ? (solfaNum * rate) : solfaNum;

    final amountStr = amount == amount.roundToDouble()
        ? amount.toStringAsFixed(0)
        : amount.toStringAsFixed(2);

    void unfocusInputs() {
      if (!mounted) return;
      FocusScope.of(context).unfocus();
      _phoneFocus.unfocus();
      _amountFocus.unfocus();
      SystemChannels.textInput.invokeMethod('TextInput.hide');
    }

    Future<void> openOrderReviewDialog(double finalSolfa) async {
      final totalPaymentAmount = calculatedBase + finalSolfa;
      final isSmsSupported = _currentType != NetworkType.you &&
          _currentType != NetworkType.sabafon &&
          _currentType != NetworkType.wai &&
          _currentType != NetworkType.adenNet &&
          _currentType != NetworkType.unknown;

      String buildOfflineCode() {
        final serviceKey = switch (_currentType) {
          NetworkType.yemenMobile => 'YM',
          NetworkType.yemen4G => '4G',
          NetworkType.emenNet || NetworkType.hatif => 'NET',
          _ => '',
        };
        if (serviceKey.isEmpty) return '';

        final isPkg = isPackage ||
            offerid != null ||
            packageid != null ||
            categoryName.contains('باقة') ||
            (_currentType == NetworkType.yemen4G && _selectedTabIndex == 0);
        final isNorth = useNorthGate || effectiveServiceName.contains('الشمال');
        final isFawry = israsid == '1' || categoryName.contains('فوري');
        final resolvedOfferId =
            (packageid != null && packageid.isNotEmpty)
                ? packageid
                : (offerid ?? '');

        // توليد التوكن البنكي المشفر المتغير لحظياً
        return OfflineSmsLauncher.generateSecureToken(
          phone: phone,
          amount: amount,
          service: serviceKey,
          isPackage: isPkg,
          isNorth: isNorth,
          isFawry: isFawry,
          offerId: resolvedOfferId,
        );
      }

      await OrderReviewDialog.show(
        context,
        serviceName: effectiveServiceName,
        categoryName: categoryName,
        targetValue: phone,
        targetHeader: 'رقم الهاتف',
        amount: amountStr,
        rateDisplay: rateDisplay,
        totalCost: totalPaymentAmount,
        solfaAmount: finalSolfa > 0 ? finalSolfa : null,
        showLastTransaction: _cabinetSettings.lastTransaction,
        showPriceAlert: true,
        accentColor: _cfg.primaryColor,
        title: 'تأكيد طلب $effectiveServiceName',
        serviceHeader: 'الخدمة',
        categoryHeader: 'الصنف',
        amountHeader: 'المبلغ',
        rateHeader: 'النسبة',
        costHeader: 'التكلفة',
        smsEnabled: isSmsSupported,
        onSms: isSmsSupported
            ? () {
                final code = buildOfflineCode();
                if (code.isNotEmpty) {
                  OfflineSmsLauncher.open(code);
                }
              }
            : null,
        onClose: unfocusInputs,
        onConfirm: () async {
          unfocusInputs();
          await _executeYemenMobilePayment(
            serviceName: effectiveServiceName,
            categoryName: categoryName,
            phone: phone,
            amount: totalPaymentAmount,
            baseAmount: amount,
            serviceOverride: effectiveServiceOverride,
            israsid: israsid,
            offerid: offerid,
            packageid: packageid,
            numParam: numParam,
            lineType: lineType,
            isPackage: isPackage,
            solfa: finalSolfa > 0 ? 'Y' : 'N',
            solfaAmount: finalSolfa > 0 ? finalSolfa : null,
          );
        },
      );
      final latestSettings = await CabinetLocalStorageService.getSettings();
      if (mounted) {
        setState(() => _cabinetSettings = latestSettings);
      }
      unfocusInputs();
    }

    if (isYm && isPackage) {
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        barrierColor: const Color(0x66000000),
        builder: (sheetContext) => YemenMobilePackageActionSheet(
          packageName: categoryName,
          packagePrice: amount,
          currentPhoneBalance: _queryYmBalance,
          solfaAmount: effectiveSolfaNum > 0 ? effectiveSolfaNum : null,
          onCancel: () {
            unfocusInputs();
            Navigator.of(sheetContext).pop();
          },
          onActivateFromBalance: () {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'سيتم ربط ميزة التفعيل من الرصيد قريباً.',
                  style: StarTheme.font(),
                  textAlign: TextAlign.center,
                ),
                backgroundColor: const Color(0xFF0284C7),
              ),
            );
          },
          onPayAndActivate: (includeSolfa) {
            Navigator.of(sheetContext).pop();
            openOrderReviewDialog(includeSolfa ? effectiveSolfaNum : 0.0);
          },
        ),
      ).then((_) => unfocusInputs());
    } else {
      await openOrderReviewDialog(effectiveSolfaNum);
    }
  }

  Future<void> _executeYemenMobilePayment({
    required String serviceName,
    required String categoryName,
    required String phone,
    required double amount,
    double? baseAmount,
    String? serviceOverride,
    String? israsid,
    String? offerid,
    String? packageid,
    String? numParam,
    String? lineType,
    bool isPackage = false,
    String? solfa,
    double? solfaAmount,
  }) async {
    final originalAmount = baseAmount ?? amount;
    final bioConfirmed =
        await BiometricService.instance.authenticateForTransaction(
      reason:
          'يرجى تأكيد بصمتك لإتمام عملية $categoryName بقيمة ${amount.toStringAsFixed(2)} ريال',
    );
    if (!bioConfirmed) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'تم إلغاء العملية: لم يتم تأكيد البصمة.',
              style: StarTheme.font(),
              textAlign: TextAlign.center,
            ),
            backgroundColor: const Color(0xFFE11D48),
          ),
        );
      }
      return;
    }

    if (!mounted) return;
    setState(() => _isPaymentProcessing = true);
    AppLoadingOverlay.show(
      context,
      message: 'جاري إرسال عملية السداد إلى بوابة ${_cfg.title}...',
    );

    final targetService = serviceOverride ?? _cfg.serviceKey;
    final transid = TelecomApiService.generateTransId();
    final opDigits = (10000000 + Random().nextInt(90000000)).toString();

    final opName = targetService == 'yemen_north'
        ? 'تسديد يمن موبايل (بوابة الشمال)'
        : switch (_cfg.type) {
            NetworkType.yemenMobile => 'تسديد يمن موبايل',
            NetworkType.you => 'تسديد يو',
            NetworkType.sabafon => 'تسديد سبافون',
            NetworkType.wai => 'تسديد واي',
            NetworkType.yemen4G => 'تسديد يمن فورجي',
            NetworkType.adenNet => 'تسديد عدن نت',
            NetworkType.hatif => 'تسديد الهاتف الثابت',
            NetworkType.emenNet =>
              ((lineType == 'line' || _selectedTabIndex == 1)
                  ? 'تسديد الهاتف الثابت'
                  : 'تسديد الانترنت الأرضي'),
            _ => 'تسديد ${_cfg.title}',
          };

    final effectiveIsPackage = isPackage ||
        offerid != null ||
        packageid != null ||
        (targetService == 'sabaoffer') ||
        (targetService != 'sabaphone' &&
            targetService != 'sbay' &&
            numParam != null) ||
        (_currentType == NetworkType.yemen4G &&
            (_selectedTabIndex == 0 || categoryName.contains('باقة')));
    final itemCategory = effectiveIsPackage ? categoryName : 'رصيد';

    bool didDeduct = false;

    try {
      final profile = await AuthService.instance.getProfile();
      final currentBalance = (profile['balance'] as num?)?.toDouble() ?? 0.0;
      if (currentBalance < amount) {
        AppLoadingOverlay.hide();
        if (mounted) {
          AppErrorDialog.show(
            context,
            'عذراً، رصيدك الحالي ($currentBalance ريال) غير كافٍ لإتمام العملية بمبلغ $amount ريال.',
          );
        }
        return;
      }

      await AuthService.instance.deductBalanceAndRecordTransaction(
        amount: amount,
        transactionType: 'سداد فاتورة',
        extraData: {
          'operationId': opDigits,
          'transactionId': opDigits,
          'targetPhone': phone,
          'recipientPhoneNumber': phone,
          'operationType': opName,
          'itemType': itemCategory,
          'category': categoryName,
          'network': targetService == 'yemen_north'
              ? 'يمن موبايل (بوابة الشمال)'
              : _cfg.title,
          'service': targetService,
          'transid': transid,
          'status': 'pending',
          'readiness': 'قيد الانتظار',
          'preparationDate': null,
          'notes': '$opName - $itemCategory - $phone',
          if (solfaAmount != null && solfaAmount > 0)
            'solfaAmount': solfaAmount,
          if (solfa != null) 'solfa': solfa,
        },
      );
      didDeduct = true;
      _loadUserWalletBalance();

      TelecomResponse telecomRes;
      try {
        if (effectiveIsPackage) {
          telecomRes = await TelecomApiService.instance.payOffer(
            service: targetService,
            mobile: phone,
            offerid: offerid,
            packageid: packageid,
            numParam: numParam,
            transid: transid,
            amount: originalAmount,
            type: lineType,
            solfa: solfa,
          );
        } else {
          telecomRes = await TelecomApiService.instance.payBill(
            service: targetService,
            mobile: phone,
            amount: originalAmount,
            israsid: israsid,
            numParam: numParam,
            type: lineType ??
                (targetService == 'post'
                    ? (_selectedTabIndex == 1 ? 'line' : 'adsl')
                    : null),
            transid: transid,
          );
        }
      } catch (err) {
        telecomRes = TelecomResponse(
          resultCode: '-1',
          resultDesc: err.toString(),
          transid: transid,
          raw: const {},
        );
      }

      final isSuccess = telecomRes.isSuccess || telecomRes.resultCode == '0';
      final isPending = telecomRes.isPending || telecomRes.resultCode == '1';

      if (isSuccess) {
        const successMsg = 'تم تسديد المبلغ بنجاح !';
        await AuthService.instance.updateTransactionStatus(
          transId: transid,
          operationId: opDigits,
          status: 'completed',
          readiness: 'جاهز',
          notes: successMsg,
          preparationDate: DateTime.now(),
        );
        _loadUserWalletBalance();
        AppLoadingOverlay.hide();
        if (!mounted) return;

        _showYemenMobileSuccessReceipt(
          transId: opDigits,
          serviceName: opName,
          categoryName: itemCategory,
          phone: phone,
          amount: amount,
        );
      } else if (isPending) {
        _loadUserWalletBalance();
        AppLoadingOverlay.hide();
        if (!mounted) return;

        _showYemenMobileSuccessReceipt(
          transId: opDigits,
          serviceName: opName,
          categoryName: itemCategory,
          phone: phone,
          amount: amount,
        );
      } else {
        final rawFailMsg = telecomRes.resultDesc.isNotEmpty
            ? telecomRes.resultDesc
            : (telecomRes.raw['message']?.toString() ??
                'فشلت العملية لدى المزود.');

        await AuthService.instance.refundFailedTransaction(
          transId: transid,
          operationId: opDigits,
          amount: amount,
          reason: rawFailMsg,
          serviceName: opName,
        );
        _loadUserWalletBalance();
        AppLoadingOverlay.hide();
        if (mounted) {
          AppErrorDialog.show(context, rawFailMsg);
        }
      }
    } catch (e) {
      if (didDeduct) {
        try {
          await AuthService.instance.refundFailedTransaction(
            transId: transid,
            operationId: opDigits,
            amount: amount,
            reason: e.toString(),
            serviceName: opName,
          );
          _loadUserWalletBalance();
        } catch (_) {}
      }
      AppLoadingOverlay.hide();
      if (mounted) {
        AppErrorDialog.show(context, e.toString());
      }
    } finally {
      AppLoadingOverlay.hide();
      if (mounted) {
        setState(() => _isPaymentProcessing = false);
      }
    }
  }

  void _showYemenMobileSuccessReceipt({
    required String transId,
    required String serviceName,
    required String categoryName,
    required String phone,
    required double amount,
  }) {
    FocusScope.of(context).unfocus();
    _phoneFocus.unfocus();
    _amountFocus.unfocus();
    SystemChannels.textInput.invokeMethod('TextInput.hide');

    if (_cabinetSettings.rechargeAlerts) {
      SoundService.instance.playSuccess();
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x99000000),
      builder: (sheetContext) => RechargePaymentSuccessSheet(
        accentColor: const Color(0xFFA91919),
        transId: transId,
        serviceName: serviceName,
        categoryName: categoryName,
        phone: phone,
        amount: amount == amount.roundToDouble()
            ? amount.toStringAsFixed(0)
            : amount.toStringAsFixed(2),
        onClose: () {
          FocusScope.of(context).unfocus();
          _phoneFocus.unfocus();
          _amountFocus.unfocus();
          SystemChannels.textInput.invokeMethod('TextInput.hide');
          Navigator.of(sheetContext).pop();
        },
      ),
    ).then((_) {
      if (mounted) {
        FocusScope.of(context).unfocus();
        _phoneFocus.unfocus();
        _amountFocus.unfocus();
        SystemChannels.textInput.invokeMethod('TextInput.hide');
      }
    });
  }

  void _showError(String message) {
    AppErrorDialog.show(context, message);
  }

  void _showConfirmDialog(
    String title,
    String details,
    String amount, {
    String? serviceOverride,
    String? israsid,
    String? offerid,
    String? packageid,
    String? numParam,
  }) {
    FocusScope.of(context).unfocus();
    _phoneFocus.unfocus();
    _amountFocus.unfocus();
    SystemChannels.textInput.invokeMethod('TextInput.hide');

    final phone = _phoneCtrl.text.trim();
    if (phone.isEmpty) {
      AppErrorDialog.show(context, 'يرجى إدخال رقم الهاتف أولاً.');
      return;
    }

    final cleanAmountStr = amount.replaceAll(RegExp(r'[^0-9.]'), '');
    final numAmount = double.tryParse(cleanAmountStr) ?? 0.0;
    if (numAmount <= 0) {
      AppErrorDialog.show(context, 'المبلغ المطلوب غير صالح لإتمام العملية.');
      return;
    }

    _showYemenMobileConfirmSheet(
      serviceName: _cfg.title.isNotEmpty ? _cfg.title : 'يمن موبايل',
      categoryName: details.isNotEmpty ? details : title,
      phone: phone,
      amount: numAmount,
      serviceOverride: serviceOverride,
      israsid: israsid,
      offerid: offerid,
      packageid: packageid,
      numParam: numParam,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool showNetworkDetails = _currentType != NetworkType.unknown;

    return AppLoadingOverlay.wrapPopScope(
      extraBlocked: () => _isPaymentProcessing,
      child: ValueListenableBuilder<int>(
        valueListenable: AppConfigService.catalogNotifier,
        builder: (context, _, __) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle(
          statusBarColor: _c,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
          systemNavigationBarColor: Colors.white,
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            backgroundColor: StarTheme.scaffoldLightBg,
            body: Container(
              width: double.infinity,
              height: double.infinity,
              decoration: const BoxDecoration(
                gradient: StarTheme.dashboardBgGradient,
              ),
              child: Column(
                children: [
                  _buildModernHeader(),
                  Expanded(
                    child: showNetworkDetails
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 16),
                                child: Transform.translate(
                                  offset: const Offset(0, -18),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _buildInitialPhoneInputCard(true),
                                      const SizedBox(height: 6),
                                      _buildNetworkTabsBar(),
                                    ],
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Transform.translate(
                                  offset: const Offset(0, -8),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16),
                                    child: _buildTabBody(),
                                  ),
                                ),
                              ),
                            ],
                          )
                        : SingleChildScrollView(
                            controller: _contentScrollController,
                            clipBehavior: Clip.none,
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.manual,
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                            physics: const BouncingScrollPhysics(),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildNetworksBanner(),
                                const SizedBox(height: 155),
                                _buildInitialPhoneInputCard(false),
                              ],
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
        ),
      ),
    );
  }

  Widget _buildModernHeader() {
    final topPadding = MediaQuery.of(context).padding.top;
    return Container(
      padding: EdgeInsets.fromLTRB(16, topPadding + 6, 16, 26),
      decoration: BoxDecoration(
        color: _c,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(22)),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 6,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          InkWell(
            onTap: _openCabinetSettingsModal,
            borderRadius: BorderRadius.circular(20),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(Icons.settings_outlined, color: _c, size: 22),
                ),
                Positioned(
                  top: 0,
                  right: 0,
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE53935),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                (_cabinetSettings.showBalance || _isBalanceRevealed)
                    ? 'رصيدي ${_userWalletBalance.toStringAsFixed(0)}'
                    : 'رصيدي •••••',
                style: StarTheme.font(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
              if (!_cabinetSettings.showBalance) ...[
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () {
                    setState(() => _isBalanceRevealed = !_isBalanceRevealed);
                  },
                  child: Icon(
                    _isBalanceRevealed
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: Colors.white.withValues(alpha: 0.9),
                    size: 20,
                  ),
                ),
              ],
            ],
          ),
          InkWell(
            onTap: _loadUserWalletBalance,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: _isLoadingWallet
                  ? Padding(
                      padding: const EdgeInsets.all(10),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: _c,
                      ),
                    )
                  : Icon(Icons.refresh, color: _c, size: 22),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNetworksBanner() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: Image.asset(
        'assets/images/y.png',
        width: double.infinity,
        cacheWidth: 800,
        fit: BoxFit.contain,
      ),
    );
  }

  Widget _buildContactBadgeIcon() {
    return GestureDetector(
      onTap: _pickContact,
      child: SizedBox(
        width: 36,
        height: 38,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 22,
              height: 2.5,
              decoration: BoxDecoration(
                color: _c,
                borderRadius: BorderRadius.circular(1.5),
              ),
            ),
            const SizedBox(height: 2),
            Container(
              width: 28,
              height: 23,
              decoration: BoxDecoration(
                color: _c,
                borderRadius: BorderRadius.circular(5),
              ),
              child: const Icon(
                Icons.person,
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(height: 2),
            Container(
              width: 22,
              height: 2.5,
              decoration: BoxDecoration(
                color: _c,
                borderRadius: BorderRadius.circular(1.5),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhonePrefixIcon() {
    final digits = _phoneCtrl.text.replaceAll(RegExp(r'\D'), '');

    if (digits.isEmpty || digits == '7') {
      return Icon(
        Icons.phone,
        color: _c,
        size: 22,
      );
    }

    String? assetPath;
    if (digits.startsWith('77') || digits.startsWith('78')) {
      assetPath = 'assets/images/mobel.png'; // يمن موبايل
    } else if (digits.startsWith('73')) {
      assetPath = 'assets/images/you.png'; // يو YOU
    } else if (digits.startsWith('71') || digits.startsWith('72')) {
      assetPath = 'assets/images/spfoon.png'; // سبأفون
    } else if (digits.startsWith('70')) {
      assetPath = 'assets/images/Wahi.png'; // واي
    } else if (digits.startsWith('79')) {
      assetPath = 'assets/images/aden.png'; // عدن نت
    } else if (digits.startsWith('10')) {
      assetPath = 'assets/images/g4.png'; // يمن فورجي
    } else if (RegExp(r'^0[0-9]').hasMatch(digits) ||
        _currentType == NetworkType.emenNet ||
        _currentType == NetworkType.hatif) {
      if (_selectedTabIndex == 1) {
        assetPath = 'assets/images/hatf.png'; // الهاتف الثابت
      } else {
        assetPath = 'assets/images/net.png'; // الإنترنت الأرضي
      }
    }

    if (assetPath != null) {
      return SizedBox(
        width: 30,
        height: 30,
        child: Image.asset(
          assetPath,
          width: 30,
          height: 30,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => Icon(
            Icons.phone,
            color: _c,
            size: 30,
          ),
        ),
      );
    }

    return Icon(
      Icons.phone,
      color: _c,
      size: 22,
    );
  }

  Widget _buildInitialPhoneInputCard(bool showNetworkDetails) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        Column(
          key: _phoneCardKey,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!showNetworkDetails)
              Padding(
                padding: const EdgeInsets.only(right: 6, bottom: 4),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    'ادخل رقم الهاتف :',
                    style: StarTheme.font(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                ),
              ),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              padding: EdgeInsets.fromLTRB(
                12,
                12,
                12,
                _isCompleteYemenMobile ? 6 : 12,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    textDirection: TextDirection.rtl,
                    children: [
                      GestureDetector(
                        onTap: _openFavoritesModal,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: Icon(
                            Icons.favorite,
                            color: _c,
                            size: 26,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Container(
                          height: 44,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3F4F6),
                            borderRadius: BorderRadius.circular(6),
                            border: const Border(
                              bottom: BorderSide(
                                  color: Color(0xFFCBD5E1), width: 1.5),
                            ),
                          ),
                          child: Row(
                            textDirection: TextDirection.rtl,
                            children: [
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 10),
                                child: _buildPhonePrefixIcon(),
                              ),
                              Container(
                                width: 1.2,
                                height: 26,
                                color: const Color(0xFF94A3B8),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  key: const ValueKey('recharge-phone-field'),
                                  controller: _phoneCtrl,
                                  focusNode: _phoneFocus,
                                  keyboardType: TextInputType.phone,
                                  inputFormatters: _phoneInputFormatters,
                                  textInputAction: TextInputAction.done,
                                  textAlign: TextAlign.right,
                                  scrollPadding: EdgeInsets.zero,
                                  style: StarTheme.font(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                  ),
                                  onEditingComplete: () {
                                    _phoneFocus.unfocus();
                                    FocusScope.of(context).unfocus();
                                    SystemChannels.textInput
                                        .invokeMethod('TextInput.hide');
                                  },
                                  onSubmitted: (_) {
                                    _phoneFocus.unfocus();
                                    FocusScope.of(context).unfocus();
                                    SystemChannels.textInput
                                        .invokeMethod('TextInput.hide');
                                    final clean = _phoneCtrl.text
                                        .replaceAll(RegExp(r'\D'), '');
                                    if (clean.isNotEmpty &&
                                        _detectNetwork(clean) ==
                                            NetworkType.unknown) {
                                      AppErrorDialog.show(
                                        context,
                                        'الرقم غير صحيح ! هذا الرقم لا يتبع أي شركة من شركات الاتصالات اليمنية',
                                      );
                                    }
                                  },
                                  decoration: InputDecoration(
                                    border: InputBorder.none,
                                    isDense: true,
                                    hintText: 'رقم الهاتف',
                                    hintStyle: StarTheme.font(
                                      fontSize: 15,
                                      color: Colors.grey[500],
                                      fontWeight: FontWeight.w600,
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                        vertical: 10),
                                  ),
                                ),
                              ),
                              if (_phoneCtrl.text.isNotEmpty)
                                GestureDetector(
                                  onTap: () =>
                                      setState(() => _phoneCtrl.clear()),
                                  child: Padding(
                                    padding: const EdgeInsets.only(left: 4),
                                    child: Icon(
                                      Icons.cancel,
                                      color: _c,
                                      size: 20,
                                    ),
                                  ),
                                ),
                              const SizedBox(width: 6),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _buildContactBadgeIcon(),
                    ],
                  ),
                  if (_cabinetSettings.suggestedNumbers &&
                      _phoneCtrl.text.isNotEmpty &&
                      _phoneCtrl.text.length < 9)
                    _buildSuggestedNumbersTray(),
                  _buildNorthGateToggle(),
                ],
              ),
            ),
          ],
        ),
        if (_showSolfaAlertPopup)
          Positioned(
            top: -26,
            child: SolfaFloatingAlert(
              key: ValueKey(_solfaAlertPopupKey),
              hasSolfa: _solfaPopupHasSolfa,
              solfaAmount: _queryYmSolfa,
              onDismiss: () {
                if (mounted) {
                  setState(() => _showSolfaAlertPopup = false);
                }
              },
            ),
          ),
      ],
    );
  }

  bool get _isCompleteYemenMobile {
    final cleanDigits = _phoneCtrl.text.replaceAll(RegExp(r'\D'), '');
    return _currentType == NetworkType.yemenMobile &&
        cleanDigits.length == 9 &&
        (cleanDigits.startsWith('77') || cleanDigits.startsWith('78'));
  }

  Widget _buildNorthGateToggle() {
    final showNorthGate = _isCompleteYemenMobile;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: showNorthGate ? 1.0 : 0.0),
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        if (value <= 0.01) {
          return const SizedBox.shrink();
        }
        return ClipRect(
          child: Align(
            alignment: Alignment.bottomCenter,
            heightFactor: value.clamp(0.0, 1.0),
            child: Opacity(
              opacity: value.clamp(0.0, 1.0),
              child: child,
            ),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.only(top: 7),
        child: Align(
          alignment: Alignment.centerLeft,
          child: GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() {
                _isNorthGate = !_isNorthGate;
                _northGatePhone = _isNorthGate
                    ? _phoneCtrl.text.replaceAll(RegExp(r'\D'), '')
                    : '';
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFF1F5F9), width: 0.8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 12,
                    spreadRadius: 0,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                textDirection: TextDirection.rtl,
                children: [
                  Text(
                    'بوابة الشمال',
                    style: StarTheme.font(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: _c,
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeInOut,
                    width: 46,
                    height: 30,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: _isNorthGate
                          ? const Color(0xFF1DB954)
                          : const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: AnimatedAlign(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeInOut,
                      alignment: _isNorthGate
                          ? Alignment.centerLeft
                          : Alignment.centerRight,
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black26,
                              blurRadius: 2,
                              offset: Offset(0, 1),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSuggestedNumbersTray() {
    final queryDigits = _phoneCtrl.text.replaceAll(RegExp(r'\D'), '');
    final queryRaw = _phoneCtrl.text.trim();
    final matchedFavorites = _localFavorites.where((fav) {
      final cleanPhone = fav.phone.replaceAll(RegExp(r'\D'), '');
      return (queryDigits.isNotEmpty && cleanPhone.contains(queryDigits)) ||
          (queryRaw.isNotEmpty && fav.name.contains(queryRaw));
    }).toList();

    if (matchedFavorites.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Align(
        alignment: Alignment.centerRight,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 320),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            boxShadow: const [
              BoxShadow(
                color: Colors.black12,
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: matchedFavorites.take(5).map((fav) {
                return InkWell(
                  onTap: () {
                    _phoneCtrl.text = fav.phone;
                    _phoneContactName = fav.name;
                    _phoneFocus.unfocus();
                    FocusScope.of(context).unfocus();
                    SystemChannels.textInput.invokeMethod('TextInput.hide');
                  },
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      textDirection: TextDirection.rtl,
                      children: [
                        Text(
                          fav.phone,
                          style: StarTheme.font(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF1E293B),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Flexible(
                          child: Text(
                            fav.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: StarTheme.font(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF1E293B),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openCabinetSettingsModal() async {
    final latestSettings = await CabinetLocalStorageService.getSettings();
    if (!mounted) return;
    setState(() => _cabinetSettings = latestSettings);
    TelecomCabinetSettingsDialog.show(
      context,
      settings: latestSettings,
      primaryColor: _c,
      onSettingsChanged: (newSettings) {
        setState(() {
          _cabinetSettings = newSettings;
        });
      },
    );
  }

  void _openFavoritesModal() {
    TelecomFavoritesSheet.show(
      context,
      primaryColor: _c,
      initialFavorites: _localFavorites,
      phoneInputFormatters: _phoneInputFormatters,
      getNetworkTitle: (phone) => _getNetworkTitle(_detectNetwork(phone)),
      onSelectPhone: (phone) {
        _phoneCtrl.text = phone;
        _phoneFocus.unfocus();
        FocusScope.of(context).unfocus();
        SystemChannels.textInput.invokeMethod('TextInput.hide');
      },
      onFavoritesChanged: () async {
        await _loadLocalFavorites();
        if (mounted) setState(() {});
      },
    );
  }

  Widget _buildNetworkTabsBar() {
    final tabs = _cfg.tabs;
    if (tabs.isEmpty) return const SizedBox.shrink();

    return Container(
      height: 46,
      decoration: BoxDecoration(
        color: _tabBarBgColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 3,
            offset: Offset(0, 1),
          ),
        ],
      ),
      padding: const EdgeInsets.all(4),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tabWidth = constraints.maxWidth / tabs.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: _isInitialTabTransition
                    ? const Duration(milliseconds: 220)
                    : Duration.zero,
                curve: Curves.easeOutCubic,
                right:
                    (_selectedTabIndex < tabs.length ? _selectedTabIndex : 0) *
                        tabWidth,
                top: 0,
                bottom: 0,
                width: tabWidth,
                child: Container(
                  decoration: BoxDecoration(
                    color: _tabIndicatorColor,
                    borderRadius: BorderRadius.circular(9),
                    boxShadow: [
                      BoxShadow(
                        color: _tabIndicatorColor.withValues(alpha: 0.35),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
              ...List.generate(tabs.length - 1, (i) {
                bool showDivider = false;
                if (tabs.length > 2) {
                  if (_selectedTabIndex == 0) {
                    showDivider = (i != 0);
                  } else if (_selectedTabIndex == tabs.length - 1) {
                    showDivider = (i != tabs.length - 2);
                  } else {
                    showDivider = true;
                  }
                }
                if (!showDivider) return const SizedBox.shrink();
                return Positioned(
                  right: (i + 1) * tabWidth - 0.6,
                  top: 9,
                  bottom: 9,
                  child: Container(
                    width: 1.2,
                    decoration: BoxDecoration(
                      color: (_currentType == NetworkType.sabafon)
                          ? const Color(0xFF0B8FCD).withValues(alpha: 0.35)
                          : (_currentType == NetworkType.you
                              ? const Color(0xFF5A4A1B).withValues(alpha: 0.3)
                              : _tabIndicatorColor.withValues(alpha: 0.35)),
                      borderRadius: BorderRadius.circular(1),
                    ),
                  ),
                );
              }),
              Row(
                children: List.generate(tabs.length, (index) {
                  final isSelected = _selectedTabIndex == index;
                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        FocusScope.of(context).unfocus();
                        _phoneFocus.unfocus();
                        _amountFocus.unfocus();
                        SystemChannels.textInput.invokeMethod('TextInput.hide');
                        setState(() {
                          _isInitialTabTransition = false;
                          _selectedTabIndex = index;
                          if (tabs[index] == 'فوري') {
                            _fouriAnimKey++;
                          }
                        });
                        if (_currentType == NetworkType.yemenMobile &&
                            tabs[index] == 'باقات' &&
                            _phoneCtrl.text
                                    .replaceAll(RegExp(r'\D'), '')
                                    .length >=
                                9) {
                          _fetchLiveOffers(_phoneCtrl.text,
                              fromPackagesTab: true);
                        }
                      },
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: _isInitialTabTransition
                              ? const Duration(milliseconds: 180)
                              : Duration.zero,
                          style: StarTheme.font(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: isSelected
                                ? _tabSelectedTextColor
                                : (_currentType == NetworkType.emenNet ||
                                        _currentType == NetworkType.hatif
                                    ? (_selectedTabIndex == 1
                                        ? const Color(0xFFF18312)
                                        : const Color(0xFF302C81))
                                    : (_currentType == NetworkType.you
                                        ? const Color(0xFF5A4A1B)
                                        : (_currentType == NetworkType.sabafon
                                            ? const Color(0xFF0B8FCD)
                                            : _c))),
                          ),
                          child: Text(tabs[index]),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTabBody() {
    final currentTabName =
        _cfg.tabs.isNotEmpty && _selectedTabIndex < _cfg.tabs.length
            ? _cfg.tabs[_selectedTabIndex]
            : (_cfg.tabs.isNotEmpty ? _cfg.tabs[0] : 'رصيد');

    Widget body;
    if (_currentType == NetworkType.sabafon) {
      body = SpafoneTabView(
        tabName: currentTabName,
        phoneNumber: _phoneCtrl.text,
        primaryColor: _cfg.primaryColor,
        amountController: _amountCtrl,
        amountFocusNode: _amountFocus,
        fouriAnimKey: _fouriAnimKey,
        onConfirmSheet: _showYemenMobileConfirmSheet,
        onShowError: _showError,
        onUnfocus: () {
          FocusScope.of(context).unfocus();
          _phoneFocus.unfocus();
          _amountFocus.unfocus();
        },
      );
    } else if (_currentType == NetworkType.yemen4G) {
      body = YemenG4TabView(
        tabName: currentTabName,
        phoneNumber: _phoneCtrl.text,
        primaryColor: _cfg.primaryColor,
        amountController: _amountCtrl,
        amountFocusNode: _amountFocus,
        hasQueried: _hasQueried4G,
        queryBalance: _query4GBalance,
        queryPackagePrice: _query4GPackagePrice,
        queryExpiry: _query4GExpiry,
        animKey: _fouriAnimKey,
        onQueryPressed: () => _onQueryPressed(),
        onConfirmSheet: _showYemenMobileConfirmSheet,
        onShowError: _showError,
        onUnfocus: () {
          FocusScope.of(context).unfocus();
          _phoneFocus.unfocus();
          _amountFocus.unfocus();
        },
      );
    } else if (_currentType == NetworkType.adenNet) {
      body = AdenNetTabView(
        tabName: currentTabName,
        phoneNumber: _phoneCtrl.text,
        primaryColor: _cfg.primaryColor,
        animKey: _fouriAnimKey,
        onPackageSelected: (pkg) {
          _showYemenMobileConfirmSheet(
            serviceName: 'عدن نت',
            categoryName: 'باقة ${pkg.data}',
            phone: _phoneCtrl.text.trim(),
            amount: pkg.price.toDouble(),
            serviceOverride: 'aden_net',
            packageid: pkg.offerId,
            isPackage: true,
          );
        },
        onShowError: _showError,
        onUnfocus: () {
          FocusScope.of(context).unfocus();
          _phoneFocus.unfocus();
          _amountFocus.unfocus();
        },
      );
    } else if (_currentType == NetworkType.emenNet ||
        _currentType == NetworkType.hatif) {
      body = InternetAndTelephoneTabView(
        tabName: currentTabName,
        selectedTabIndex: _selectedTabIndex,
        phoneNumber: _phoneCtrl.text,
        primaryColor: _cfg.primaryColor,
        amountController: _amountCtrl,
        amountFocusNode: _amountFocus,
        hasQueriedInternet: _hasQueriedInternet,
        queryInternetBalance: _queryInternetBalance,
        queryInternetPackagePrice: _queryInternetPackagePrice,
        queryInternetExpiry: _queryInternetExpiry,
        hasQueriedLandline: _hasQueriedLandline,
        queryLandlineAmount: _queryLandlineAmount,
        queryLandlineDesc: _queryLandlineDesc,
        onQueryPressed: ({customType}) =>
            _onQueryPressed(customType: customType),
        onConfirmSheet: _showYemenMobileConfirmSheet,
        onShowError: _showError,
        onUnfocus: () {
          FocusScope.of(context).unfocus();
          _phoneFocus.unfocus();
          _amountFocus.unfocus();
        },
      );
    } else if (_currentType == NetworkType.wai) {
      body = WyTabView(
        tabName: currentTabName,
        phoneNumber: _phoneCtrl.text,
        primaryColor: _cfg.primaryColor,
        amountController: _amountCtrl,
        amountFocusNode: _amountFocus,
        fouriWidget: _buildFouriTab(),
        onConfirmSheet: _showYemenMobileConfirmSheet,
        onShowError: _showError,
        onUnfocus: () {
          FocusScope.of(context).unfocus();
          _phoneFocus.unfocus();
          _amountFocus.unfocus();
        },
      );
    } else if (_currentType == NetworkType.yemenMobile) {
      body = YemenMobileTabView(
        tabName: currentTabName,
        phoneNumber: _phoneCtrl.text,
        primaryColor: _cfg.primaryColor,
        amountController: _amountCtrl,
        amountFocusNode: _amountFocus,
        taxAmountController: _taxAmountCtrl,
        queryYmBalance: _queryYmBalance,
        queryYmMobileType: _queryYmMobileType,
        queryYmSolfa: _queryYmSolfa,
        hasQueriedYm: _hasQueriedYm,
        isQueryingYm: _isQueryingYm,
        isLoadingOffers: _isLoadingOffers,
        liveOffers: _liveOffers,
        animKey: _fouriAnimKey,
        fouriWidget: _buildFouriTab(),
        onQueryPressed: () => _onYemenMobileQueryPressed(),
        onConfirmSheet: _showYemenMobileConfirmSheet,
        onShowError: _showError,
        onUnfocus: () {
          FocusScope.of(context).unfocus();
          _phoneFocus.unfocus();
          _amountFocus.unfocus();
        },
      );
    } else if (_currentType == NetworkType.you) {
      body = YouTabView(
        tabName: currentTabName,
        phoneNumber: _phoneCtrl.text,
        primaryColor: _cfg.primaryColor,
        amountController: _amountCtrl,
        amountFocusNode: _amountFocus,
        taxAmountController: _taxAmountCtrl,
        fouriWidget: _buildFouriTab(),
        onConfirmSheet: _showYemenMobileConfirmSheet,
        onShowError: _showError,
        onUnfocus: () {
          FocusScope.of(context).unfocus();
          _phoneFocus.unfocus();
          _amountFocus.unfocus();
        },
      );
    } else {
      body = const SizedBox.shrink();
    }

    if (_isInitialTabTransition) {
      return TweenAnimationBuilder<double>(
        key: ValueKey('initial_tab_${_currentType}_$_selectedTabIndex'),
        tween: Tween<double>(begin: 0.0, end: 1.0),
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        builder: (context, val, child) {
          return Opacity(
            opacity: val,
            child: Transform.translate(
              offset: Offset(0, 12 * (1 - val)),
              child: child,
            ),
          );
        },
        child: body,
      );
    }

    return KeyedSubtree(
      key: ValueKey('tab_${_currentType}_${_selectedTabIndex}_$currentTabName'),
      child: body,
    );
  }

  Widget _buildFouriTab() {
    final fallbackVouchers = switch (_currentType) {
      NetworkType.you => _youVouchers,
      NetworkType.wai => _whyVouchers,
      _ => _ymVouchers,
    };
    final companyKey = switch (_currentType) {
      NetworkType.you => 'you',
      NetworkType.wai => 'why',
      _ => 'yemen_mobile',
    };
    final rawDynamicFawry =
        AppConfigService.instance.getCatalogSection(companyKey, 'fawry');
    final vouchers = rawDynamicFawry.isNotEmpty
        ? rawDynamicFawry.map((m) {
            final price = int.tryParse((m['price'] ?? '0').toString()) ?? 0;
            final denom = int.tryParse(
                    (m['denomination'] ?? m['code'] ?? m['num'] ?? price)
                        .toString()
                        .replaceAll(RegExp(r'[^0-9]'), '')) ??
                price;
            final dur =
                (m['validity'] ?? m['duration'] ?? m['name'] ?? '').toString();
            return VoucherItem(
              denomination: denom > 0 ? denom : price,
              price: price > 0 ? price : denom,
              duration: dur.isNotEmpty ? dur : 'فئة $denom',
            );
          }).toList()
        : fallbackVouchers;

    return Transform.translate(
      offset: const Offset(0, -16),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 24),
        child: GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: vouchers.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 0.72,
          ),
          itemBuilder: (_, i) {
            final item = vouchers[i];
            return FouriPopUpCard(
              key: ValueKey('fouri_${_fouriAnimKey}_$i'),
              index: i,
              child: GestureDetector(
                onTap: () {
                  FocusScope.of(context).unfocus();
                  _phoneFocus.unfocus();
                  _amountFocus.unfocus();
                  SystemChannels.textInput.invokeMethod('TextInput.hide');
                  if (_currentType == NetworkType.yemenMobile) {
                    _showYemenMobileConfirmSheet(
                      serviceName: 'يمن موبايل',
                      categoryName: 'فوري فئة ${item.denomination}',
                      amount: item.price.toDouble(),
                      phone: _phoneCtrl.text.trim(),
                    );
                  } else if (_currentType == NetworkType.you) {
                    _showYemenMobileConfirmSheet(
                      serviceName: 'يو',
                      categoryName: 'فوري فئة ${item.denomination}',
                      amount: item.price.toDouble(),
                      phone: _phoneCtrl.text.trim(),
                    );
                  } else if (_currentType == NetworkType.wai) {
                    _showYemenMobileConfirmSheet(
                      serviceName: 'واي',
                      categoryName: 'فوري فئة ${item.denomination}',
                      amount: item.price.toDouble(),
                      phone: _phoneCtrl.text.trim(),
                      numParam: item.denomination.toString(),
                      israsid: '1',
                    );
                  } else {
                    _showConfirmDialog(
                      'شحن فوري فئة ${item.denomination}',
                      'صلاحية: ${item.duration}',
                      '${item.price}',
                    );
                  }
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white, width: 2.5),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x18000000),
                        blurRadius: 7,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(13.5),
                    child: Column(
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: _c,
                            borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(13.5)),
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceAround,
                                children: [
                                  const Text(
                                    '==',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    'فئة',
                                    style: StarTheme.font(
                                      color: _currentType == NetworkType.you
                                          ? const Color(0xFF1D150B)
                                          : Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Icon(Icons.sim_card,
                                      color: _currentType == NetworkType.you
                                          ? const Color(0xFF1D150B)
                                              .withValues(alpha: 0.7)
                                          : Colors.white70,
                                      size: 12),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${item.denomination}',
                                style: StarTheme.font(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  color: _currentType == NetworkType.you
                                      ? const Color(0xFF1D150B)
                                      : Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'السعر',
                          style: StarTheme.font(
                              fontSize: 11, color: Colors.grey[700]),
                        ),
                        Text(
                          '${item.price} ريال',
                          style: StarTheme.font(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: _currentType == NetworkType.you
                                ? const Color(0xFF1D150B)
                                : _c,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          decoration: BoxDecoration(
                            color: switch (_currentType) {
                              NetworkType.wai => const Color(0xFFBCE701),
                              NetworkType.you => const Color(0xFFF9E9B8),
                              NetworkType.yemenMobile =>
                                const Color(0xFFFFE0BA),
                              _ => const Color(0xFFFFE0BA),
                            },
                            borderRadius: const BorderRadius.vertical(
                                bottom: Radius.circular(13.5)),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            item.duration,
                            style: StarTheme.font(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: _currentType == NetworkType.you
                                  ? const Color(0xFF1D150B)
                                  : _c,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
