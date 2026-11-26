import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum BankFeedType {
  kuraimi, // الرمز التعريفي + المبلغ (مع نص الإرشادات)
  qutaibi, // رقم الحساب + المبلغ + كود الشراء
  standard, // رقم الحساب / السند + المبلغ
}

class BankFeedItem {
  final String id;
  final String name;
  final String title;
  final String subtitle;
  final String headerSubtitle;
  final Color themeColor;
  final BankFeedType type;
  final String? instructions;
  final String? logoAsset;
  final IconData icon;
  final String accountNumber;
  final String accountHolder;
  final String status;
  final num balance;

  const BankFeedItem({
    required this.id,
    required this.name,
    required this.title,
    required this.subtitle,
    required this.headerSubtitle,
    required this.themeColor,
    required this.type,
    this.instructions,
    this.logoAsset,
    this.icon = Icons.account_balance_rounded,
    this.accountNumber = '',
    this.accountHolder = '',
    this.status = 'active',
    this.balance = 0,
  });

  factory BankFeedItem.fromMap(Map<String, dynamic> map) {
    final id = '${map['id'] ?? ''}'.trim();
    final name = '${map['bankName'] ?? map['name'] ?? 'بنك معتمد'}'.trim();
    final accHolder = '${map['accountHolder'] ?? ''}'.trim();
    final accNum = '${map['accountNumber'] ?? ''}'.trim();
    final iconName = '${map['icon'] ?? ''}'.trim().toLowerCase();
    final status = '${map['status'] ?? 'active'}'.trim();
    final balance = map['balance'] is num
        ? map['balance'] as num
        : (num.tryParse('${map['balance']}') ?? 0);

    final BankFeedType type;
    final nameLower = name.toLowerCase();
    if (nameLower.contains('كريمي') || nameLower.contains('kuraimi')) {
      type = BankFeedType.kuraimi;
    } else if (nameLower.contains('قطيبي') || nameLower.contains('qutaibi')) {
      type = BankFeedType.qutaibi;
    } else {
      type = BankFeedType.standard;
    }

    final Color color;
    if (nameLower.contains('عمقي') || nameLower.contains('omqy')) {
      color = const Color(0xFF00A859); // الأخضر المعتمد لشركة العمقي للصرافة كالصورة
    } else if (nameLower.contains('مشقاص') || nameLower.contains('mashqas')) {
      color = const Color(0xFF00A859); // لون شركة المشقاص الأخضر
    } else if (nameLower.contains('كريمي') || nameLower.contains('kuraimi')) {
      color = const Color.fromARGB(255, 77, 15, 151);
    } else if (nameLower.contains('قطيبي') || nameLower.contains('qutaibi')) {
      color = const Color(0xFF557B18);
    } else if (nameLower.contains('تضامن') || nameLower.contains('tadhamon')) {
      color = const Color(0xFF0F766E); // لون تركواز تضامن
    } else if (nameLower.contains('بسيري') || nameLower.contains('bousiri')) {
      color = const Color(0xFFB45309); // كهرماني
    } else if (nameLower.contains('محافظ') ||
        nameLower.contains('كاش') ||
        nameLower.contains('فلوسك') ||
        nameLower.contains('جوالي')) {
      color = const Color(0xFFB20443); // بيري القحوم
    } else {
      const palette = [
        Color(0xFF00A859), // Green
        Color(0xFF0F766E), // Teal
        Color(0xFF1E40AF), // Deep Blue
        Color(0xFF557B18), // Olive
        Color(0xFFB45309), // Amber
        Color(0xFF7E22CE), // Purple
        Color(0xFFB20443), // Berry
      ];
      final idx = (id.hashCode.abs()) % palette.length;
      color = palette[idx];
    }

    final IconData iconData;
    if (iconName == 'building-columns' ||
        iconName.contains('building') ||
        iconName.contains('bank')) {
      iconData = Icons.account_balance_rounded;
    } else if (iconName.contains('wallet') || iconName.contains('cash')) {
      iconData = Icons.account_balance_wallet_rounded;
    } else if (iconName.contains('card')) {
      iconData = Icons.credit_card_rounded;
    } else {
      iconData = Icons.account_balance_rounded;
    }

    final instructions = type == BankFeedType.kuraimi
        ? 'لتفعيل الخدمه من ايقونة تفعيل التسوق الالكتروني في تطبيق البنك اختر اشحن لي اونلاين ثم ادخل رقم هاتفك المسجل لدينا'
        : (accNum.isNotEmpty
            ? 'يرجى التحويل إلى رقم الحساب أعلاه، ثم إدخال رقم السند/المرجع والمبلغ لتأكيد التغذية فوراً.'
            : 'قم بالتحويل عبر البنك ثم أدخل رقم الحساب والمبلغ المودع لتأكيد التغذية.');

    final subtitle = accHolder.isNotEmpty
        ? 'حساب: $accHolder'
        : (accNum.isNotEmpty ? 'رقم الحساب: $accNum' : 'غذي حسابك بنفسك مباشر');

    return BankFeedItem(
      id: id.isNotEmpty ? id : 'bank_${name.hashCode}',
      name: name,
      title: name,
      subtitle: subtitle,
      headerSubtitle: 'غذي حسابك بنفسك مباشرة عبر $name',
      themeColor: color,
      type: type,
      instructions: instructions,
      icon: iconData,
      accountNumber: accNum,
      accountHolder: accHolder,
      status: status,
      balance: balance,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'bankName': name,
      'accountHolder': accountHolder,
      'accountNumber': accountNumber,
      'status': status,
      'balance': balance,
    };
  }
}

class BanksData {
  BanksData._();
  static final BanksData instance = BanksData._();

  static const String _kLocalBanksKey = 'cached_all_banks_list_v1';

  final ValueNotifier<List<BankFeedItem>> banksNotifier =
      ValueNotifier<List<BankFeedItem>>([]);
  final ValueNotifier<bool> isLoadingNotifier = ValueNotifier<bool>(true);

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _subscription;
  bool _initialized = false;

  static List<BankFeedItem> get banks => instance.banksNotifier.value;

  void dispose() {
    _subscription?.cancel();
    _subscription = null;
    _initialized = false;
  }

  void startRealtimeListener() {
    if (_initialized) return;
    _initialized = true;

    _loadFromLocal();

    try {
      _subscription = FirebaseFirestore.instance
          .collection('banks')
          .doc('all_banks')
          .snapshots()
          .listen(
        (snapshot) {
          isLoadingNotifier.value = false;
          if (!snapshot.exists || snapshot.data() == null) {
            banksNotifier.value = [];
            _saveToLocal([]);
            return;
          }

          final data = snapshot.data()!;
          final rawList = data['banksList'];
          if (rawList is List) {
            final items = <BankFeedItem>[];
            for (final entry in rawList) {
              if (entry is Map) {
                final map = Map<String, dynamic>.from(entry);
                final status = '${map['status'] ?? 'active'}'.toLowerCase();
                if (status == 'active' || status.isEmpty) {
                  items.add(BankFeedItem.fromMap(map));
                }
              }
            }
            banksNotifier.value = items;
            _saveToLocal(items);
          } else {
            banksNotifier.value = [];
            _saveToLocal([]);
          }
        },
        onError: (err) {
          isLoadingNotifier.value = false;
          debugPrint('Error listening to banks/all_banks: $err');
        },
      );
    } catch (e) {
      isLoadingNotifier.value = false;
      debugPrint('Error starting Banks listener: $e');
    }
  }

  Future<void> _loadFromLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final str = prefs.getString(_kLocalBanksKey);
      if (str != null && str.isNotEmpty) {
        final decoded = jsonDecode(str);
        if (decoded is List) {
          final items = <BankFeedItem>[];
          for (final entry in decoded) {
            if (entry is Map) {
              items.add(BankFeedItem.fromMap(Map<String, dynamic>.from(entry)));
            }
          }
          if (items.isNotEmpty && banksNotifier.value.isEmpty) {
            banksNotifier.value = items;
            isLoadingNotifier.value = false;
          }
        }
      }
    } catch (e) {
      debugPrint('Error loading cached banks: $e');
    }
  }

  Future<void> _saveToLocal(List<BankFeedItem> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final listMaps = items.map((e) => e.toMap()).toList();
      await prefs.setString(_kLocalBanksKey, jsonEncode(listMaps));
    } catch (e) {
      debugPrint('Error saving cached banks: $e');
    }
  }
}
