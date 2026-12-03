import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class CabinetFavoriteItem {
  final String id;
  final String name;
  final String phone;
  final bool isPinned;
  final DateTime createdAt;

  CabinetFavoriteItem({
    required this.id,
    required this.name,
    required this.phone,
    this.isPinned = false,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'isPinned': isPinned,
        'createdAt': createdAt.toIso8601String(),
      };

  factory CabinetFavoriteItem.fromJson(Map<String, dynamic> json) =>
      CabinetFavoriteItem(
        id: json['id'] as String? ??
            DateTime.now().millisecondsSinceEpoch.toString(),
        name: json['name'] as String? ?? '',
        phone: json['phone'] as String? ?? '',
        isPinned: json['isPinned'] as bool? ?? false,
        createdAt: json['createdAt'] != null
            ? DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now()
            : DateTime.now(),
      );

  CabinetFavoriteItem copyWith({
    String? id,
    String? name,
    String? phone,
    bool? isPinned,
    DateTime? createdAt,
  }) {
    return CabinetFavoriteItem(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      isPinned: isPinned ?? this.isPinned,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class CabinetSettings {
  final bool loanSounds;
  final bool rechargeAlerts;
  final bool suggestedNumbers;
  final bool lastTransaction;
  final bool priceAlert;
  final double priceAlertLimit;
  final bool showBalance;

  const CabinetSettings({
    this.loanSounds = true,
    this.rechargeAlerts = true,
    this.suggestedNumbers = true,
    this.lastTransaction = true,
    this.priceAlert = false,
    this.priceAlertLimit = 0,
    this.showBalance = true,
  });

  Map<String, dynamic> toJson() => {
        'loanSounds': loanSounds,
        'rechargeAlerts': rechargeAlerts,
        'suggestedNumbers': suggestedNumbers,
        'lastTransaction': lastTransaction,
        'priceAlert': priceAlert,
        'priceAlertLimit': priceAlertLimit,
        'showBalance': showBalance,
      };

  factory CabinetSettings.fromJson(Map<String, dynamic> json) =>
      CabinetSettings(
        loanSounds: json['loanSounds'] as bool? ?? true,
        rechargeAlerts: json['rechargeAlerts'] as bool? ?? true,
        suggestedNumbers: json['suggestedNumbers'] as bool? ?? true,
        lastTransaction: json['lastTransaction'] as bool? ?? true,
        priceAlert: json['priceAlert'] as bool? ?? false,
        priceAlertLimit: (json['priceAlertLimit'] as num?)?.toDouble() ?? 0,
        showBalance: json['showBalance'] as bool? ?? true,
      );

  CabinetSettings copyWith({
    bool? loanSounds,
    bool? rechargeAlerts,
    bool? suggestedNumbers,
    bool? lastTransaction,
    bool? priceAlert,
    double? priceAlertLimit,
    bool? showBalance,
  }) {
    return CabinetSettings(
      loanSounds: loanSounds ?? this.loanSounds,
      rechargeAlerts: rechargeAlerts ?? this.rechargeAlerts,
      suggestedNumbers: suggestedNumbers ?? this.suggestedNumbers,
      lastTransaction: lastTransaction ?? this.lastTransaction,
      priceAlert: priceAlert ?? this.priceAlert,
      priceAlertLimit: priceAlertLimit ?? this.priceAlertLimit,
      showBalance: showBalance ?? this.showBalance,
    );
  }
}

class CabinetLocalStorageService {
  static const String _favoritesKey = 'local_cabinet_favorites_v1';
  static const String _settingsKey = 'local_cabinet_settings_v1';

  static Future<List<CabinetFavoriteItem>> getFavorites() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final listJson = prefs.getStringList(_favoritesKey) ?? [];
      final items = listJson
          .map((e) {
            try {
              return CabinetFavoriteItem.fromJson(
                  jsonDecode(e) as Map<String, dynamic>);
            } catch (_) {
              return null;
            }
          })
          .whereType<CabinetFavoriteItem>()
          .toList();

      items.sort((a, b) {
        if (a.isPinned && !b.isPinned) return -1;
        if (!a.isPinned && b.isPinned) return 1;
        return b.createdAt.compareTo(a.createdAt);
      });

      return items;
    } catch (e) {
      return [];
    }
  }

  static Future<void> saveFavorite(CabinetFavoriteItem item) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final currentList = await getFavorites();
      final index = currentList.indexWhere((e) => e.id == item.id);

      if (index >= 0) {
        currentList[index] = item;
      } else {
        currentList.insert(0, item);
      }

      final stringList =
          currentList.map((e) => jsonEncode(e.toJson())).toList();
      await prefs.setStringList(_favoritesKey, stringList);
    } catch (e) {
      // ignore
    }
  }

  static Future<void> deleteFavorite(String id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final currentList = await getFavorites();
      currentList.removeWhere((e) => e.id == id);
      final stringList =
          currentList.map((e) => jsonEncode(e.toJson())).toList();
      await prefs.setStringList(_favoritesKey, stringList);
    } catch (e) {
      // ignore
    }
  }

  static Future<CabinetSettings> getSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_settingsKey);
      if (raw != null) {
        return CabinetSettings.fromJson(
            jsonDecode(raw) as Map<String, dynamic>);
      }
      return const CabinetSettings();
    } catch (e) {
      return const CabinetSettings();
    }
  }

  static Future<void> saveSettings(CabinetSettings settings) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_settingsKey, jsonEncode(settings.toJson()));
    } catch (e) {
      // ignore
    }
  }
}
