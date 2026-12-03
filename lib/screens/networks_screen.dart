import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:lottie/lottie.dart';
import 'package:myapp/screens/Settings/order_review_dialog.dart';
import 'package:myapp/screens/Settings/telecom_favorites_sheet.dart';
import 'package:myapp/services/app_config_service.dart';
import 'package:myapp/services/auth_service.dart';
import 'package:myapp/services/cabinet_local_storage_service.dart';
import 'package:myapp/services/contact_picker_service.dart';
import 'package:myapp/services/sms_gateway_client.dart';
import 'package:myapp/services/local_network_service.dart';
import 'package:myapp/services/star_mobile_api.dart';
import 'package:myapp/theme/star_theme.dart';
import 'package:myapp/utils/arabic_amount_words.dart';
import 'package:myapp/utils/arabic_text.dart';
import 'package:myapp/utils/app_error_dialog.dart';
import 'package:myapp/utils/app_loading_overlay.dart';
import 'package:myapp/services/sound_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NetworksScreen extends StatefulWidget {
  final bool favoritesOnly;
  final StarMobileApiService? api;
  final VoidCallback? onBackToHome;

  static final ValueNotifier<int> favoritesUpdateNotifier =
      ValueNotifier<int>(0);

  static Map<String, StarMobileNetwork>? _inMemoryFavorites;

  static Future<void> preloadFavorites() async {
    if (_inMemoryFavorites != null) return;
    try {
      final preferences = await SharedPreferences.getInstance();
      final stored = preferences.getStringList(_NetworksScreenState._favoritesKey) ?? const [];
      final favorites = <String, StarMobileNetwork>{};
      for (final value in stored) {
        try {
          final decoded = jsonDecode(value);
          if (decoded is Map) {
            final network = StarMobileNetwork.fromStorageJson(
              Map<String, dynamic>.from(decoded),
            );
            if (network.id.isNotEmpty) favorites[network.id] = network;
          }
        } on FormatException {
          continue;
        }
      }
      _inMemoryFavorites = favorites;
    } catch (_) {}
  }

  const NetworksScreen({
    super.key,
    this.favoritesOnly = false,
    this.api,
    this.onBackToHome,
  });

  @override
  State<NetworksScreen> createState() => _NetworksScreenState();
}

class _NetworksScreenState extends State<NetworksScreen> {
  static const _favoritesKey = 'star_mobile_favorite_networks_v1';
  static const _externalNetworksCacheKey = 'star_mobile_external_api_v5';
  static const _networksUpdatedKey = 'star_mobile_networks_updated_v5';
  static const _customCitiesKey = 'star_mobile_custom_cities_v1';

  static const List<String> _defaultCities = [
    'الكل',
    'تريم',
    'سيئون',
    'شبام',
    'القطن',
    'وادي العين',
    'وادي دوعن',
    'المكلا',
  ];

  final _searchController = TextEditingController();
  StarMobileApiService get _api => widget.api ?? StarMobileApiService.instance;
  List<StarMobileNetwork> _networks = [];
  Map<String, StarMobileNetwork> _favorites = {};
  List<String> _cities = [..._defaultCities];
  String _selectedCity = 'الكل';
  bool _isLoading = true;
  bool _isRefreshing = false;
  String? _error;
  StreamSubscription<List<StarMobileNetwork>>? _localNetworksSub;

  @override
  void initState() {
    super.initState();
    NetworksScreen.favoritesUpdateNotifier.addListener(_onFavoritesNotifierUpdated);

    if (widget.favoritesOnly) {
      if (NetworksScreen._inMemoryFavorites != null) {
        _favorites = Map<String, StarMobileNetwork>.from(NetworksScreen._inMemoryFavorites!);
        _isLoading = false;
      } else {
        _isLoading = true;
      }
      _load();
      return;
    }

    _loadCities();
    _load();
    _startLocalNetworksListener();
  }

  @override
  void dispose() {
    _localNetworksSub?.cancel();
    NetworksScreen.favoritesUpdateNotifier.removeListener(_onFavoritesNotifierUpdated);
    _searchController.dispose();
    super.dispose();
  }

  void _startLocalNetworksListener() {
    _localNetworksSub = LocalNetworkService.instance.watchApprovedNetworks().listen((localLive) {
      if (!mounted || _isLoading) return;
      final externalOnly = _networks.where((n) => !n.id.startsWith('local_')).toList();
      if (externalOnly.isNotEmpty) {
        setState(() {
          _networks = [...localLive, ...externalOnly];
        });
      }
    }, onError: (e) {
      debugPrint('Local networks stream error: $e');
    });
  }

  Future<List<StarMobileNetwork>> _loadCachedExternalNetworks() async {
    final preferences = await SharedPreferences.getInstance();
    final cached = <StarMobileNetwork>[];
    for (final value
        in preferences.getStringList(_externalNetworksCacheKey) ?? const []) {
      try {
        final decoded = jsonDecode(value);
        if (decoded is Map) {
          final network = StarMobileNetwork.fromStorageJson(
            Map<String, dynamic>.from(decoded),
          );
          if (network.id.isNotEmpty && !network.id.startsWith('local_')) {
            cached.add(network);
          }
        }
      } on FormatException {
        continue;
      }
    }
    return cached;
  }

  Future<void> _saveExternalNetworksToCache(List<StarMobileNetwork> networks) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final externalOnly = networks.where((n) => !n.id.startsWith('local_')).toList();
      await preferences.setStringList(
        _externalNetworksCacheKey,
        externalOnly.map((n) => jsonEncode(n.toJson())).toList(),
      );
      await preferences.setString(_networksUpdatedKey, DateTime.now().toIso8601String());
    } catch (e) {
      debugPrint('Error caching external networks: $e');
    }
  }

  Future<void> _loadCities() async {
    final prefs = await SharedPreferences.getInstance();
    final custom = prefs.getStringList(_customCitiesKey) ?? [];
    if (!mounted) return;
    setState(() {
      final combined = [..._defaultCities];
      for (final c in custom) {
        if (!combined.contains(c)) combined.add(c);
      }
      _cities = combined;
    });
  }

  Future<void> _saveCustomCities() async {
    final prefs = await SharedPreferences.getInstance();
    final custom = _cities.where((c) => !_defaultCities.contains(c)).toList();
    await prefs.setStringList(_customCitiesKey, custom);
  }

  bool _networkMatchesCity(StarMobileNetwork network, String city) {
    final c = city.trim().toLowerCase();
    if (c.isEmpty || c == 'الكل') return true;
    if (network.location.toLowerCase().contains(c)) return true;
    for (final area in network.coverageAreas) {
      if (area.toLowerCase().contains(c)) return true;
    }
    return false;
  }

  int _getNetworkCountForCity(String city) {
    if (city == 'الكل') return _networks.length;
    return _networks.where((net) => _networkMatchesCity(net, city)).length;
  }

  void _onFavoritesNotifierUpdated() {
    if (!mounted) return;
    _readFavorites().then((favs) {
      if (mounted) {
        setState(() {
          _favorites = favs;
          if (widget.favoritesOnly) {
            _isLoading = false;
          }
        });
      }
    });
  }

  Future<Map<String, StarMobileNetwork>> _readFavorites() async {
    if (NetworksScreen._inMemoryFavorites != null) {
      return Map<String, StarMobileNetwork>.from(NetworksScreen._inMemoryFavorites!);
    }
    final preferences = await SharedPreferences.getInstance();
    final stored = preferences.getStringList(_favoritesKey) ?? const [];
    final favorites = <String, StarMobileNetwork>{};
    for (final value in stored) {
      try {
        final decoded = jsonDecode(value);
        if (decoded is Map) {
          final network = StarMobileNetwork.fromStorageJson(
            Map<String, dynamic>.from(decoded),
          );
          if (network.id.isNotEmpty) favorites[network.id] = network;
        }
      } on FormatException {
        continue;
      }
    }
    NetworksScreen._inMemoryFavorites = Map<String, StarMobileNetwork>.from(favorites);
    return favorites;
  }

  Future<void> _saveFavorites() async {
    NetworksScreen._inMemoryFavorites = Map<String, StarMobileNetwork>.from(_favorites);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList(
      _favoritesKey,
      _favorites.values.map((network) => jsonEncode(network.toJson())).toList(),
    );
    NetworksScreen.favoritesUpdateNotifier.value++;
  }

  Future<void> _load({bool force = false}) async {
    if (_isRefreshing) return;

    try {
      final favorites = await _readFavorites();
      if (!mounted) return;

      if (widget.favoritesOnly) {
        setState(() {
          _favorites = favorites;
          _isLoading = false;
        });
        return;
      }

      final cachedExternal = await _loadCachedExternalNetworks();

      if (!force && cachedExternal.isNotEmpty) {
        final localNetworks = await LocalNetworkService.instance.getApprovedNetworks().catchError((_) => <StarMobileNetwork>[]);
        if (!mounted) return;
        setState(() {
          _favorites = favorites;
          _networks = [...localNetworks, ...cachedExternal];
          _isLoading = false;
          _isRefreshing = false;
          _error = null;
        });
        return;
      }

      setState(() {
        _isRefreshing = _networks.isNotEmpty;
        _isLoading = _networks.isEmpty;
        _error = null;
      });

      final results = await Future.wait([
        _api.fetchNetworks().catchError((e) {
          debugPrint('Error fetching Star Mobile external networks: $e');
          return <StarMobileNetwork>[];
        }),
        LocalNetworkService.instance.getApprovedNetworks(forceRefresh: force).catchError((e) {
          debugPrint('Error fetching local networks: $e');
          return <StarMobileNetwork>[];
        }),
      ]);

      final externalNetworks = results[0].where((n) => !n.id.startsWith('local_')).toList();
      final localNetworks = results[1];

      if (externalNetworks.isNotEmpty) {
        await _saveExternalNetworksToCache(externalNetworks);
      }

      final activeExternal = externalNetworks.isNotEmpty ? externalNetworks : cachedExternal;
      final finalCombined = [...localNetworks, ...activeExternal];

      if (!mounted) return;
      setState(() {
        _favorites = favorites;
        _networks = finalCombined;
        _error = finalCombined.isEmpty ? 'تعذر جلب الشبكات، يرجى التحقق من اتصال الإنترنت' : null;
        _isLoading = false;
        _isRefreshing = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _isLoading = false;
        _isRefreshing = false;
      });
    }
  }

  Future<void> _toggleFavorite(StarMobileNetwork network) async {
    final wasFavorite = _favorites.containsKey(network.id);
    setState(() {
      if (wasFavorite) {
        _favorites.remove(network.id);
        if (widget.favoritesOnly) {
          _networks.removeWhere((item) => item.id == network.id);
        }
      } else {
        _favorites[network.id] = network;
      }
    });
    await _saveFavorites();
  }

  List<StarMobileNetwork> get _visibleNetworks {
    final source =
        widget.favoritesOnly ? _favorites.values.toList() : _networks;
    final query = _searchController.text.trim().toLowerCase();
    return source.where((network) {
      if (!widget.favoritesOnly && _selectedCity != 'الكل') {
        if (!_networkMatchesCity(network, _selectedCity)) return false;
      }
      if (query.isNotEmpty) {
        final matchesName = network.name.toLowerCase().contains(query);
        final matchesLocation = network.location.toLowerCase().contains(query);
        final matchesCoverage = network.coverageAreas.any((a) => a.toLowerCase().contains(query));
        if (!matchesName && !matchesLocation && !matchesCoverage) return false;
      }
      return true;
    }).toList();
  }

  Future<void> _showAddCityDialog(BuildContext context) async {
    final controller = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Dialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'إضافة مدينة',
                    style: StarTheme.font(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: controller,
                    autofocus: true,
                    textAlign: TextAlign.right,
                    style: StarTheme.font(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                    decoration: InputDecoration(
                      hintText: 'اسم المدينة',
                      hintStyle: StarTheme.font(
                        fontSize: 13,
                        color: const Color(0xFF94A3B8),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: StarTheme.primaryBerry, width: 1.6),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: StarTheme.primaryBerry, width: 1.6),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: StarTheme.primaryBerry, width: 2.0),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                        onPressed: () {
                          final name = controller.text.trim();
                          if (name.isNotEmpty && !_cities.contains(name)) {
                            setState(() {
                              _cities.add(name);
                              _selectedCity = name;
                            });
                            _saveCustomCities();
                          }
                          Navigator.pop(dialogCtx);
                        },
                        child: Text(
                          'إضافة',
                          style: StarTheme.font(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: StarTheme.primaryBerry,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(dialogCtx),
                        child: Text(
                          'إلغاء',
                          style: StarTheme.font(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCityFilterBar() {
    return Container(
      height: 38,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _cities.length + 1,
        itemBuilder: (context, index) {
          if (index == _cities.length) {
            return Center(
              child: GestureDetector(
                onTap: () => _showAddCityDialog(context),
                child: Container(
                  width: 32,
                  height: 32,
                  margin: const EdgeInsets.only(left: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 6,
                        offset: const Offset(0, 1.5),
                      ),
                    ],
                    border: Border.all(
                      color: const Color(0xFFE2E8F0),
                      width: 1,
                    ),
                  ),
                  child: const Icon(
                    Icons.add,
                    color: StarTheme.primaryBerry,
                    size: 19,
                  ),
                ),
              ),
            );
          }

          final city = _cities[index];
          final isSelected = _selectedCity == city;
          final count = _getNetworkCountForCity(city);

          return Center(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _selectedCity = city;
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.only(left: 6),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                decoration: BoxDecoration(
                  color: isSelected ? StarTheme.primaryBerry : Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isSelected ? StarTheme.primaryBerry : const Color(0xFFE2E8F0),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: isSelected
                          ? StarTheme.primaryBerry.withValues(alpha: 0.22)
                          : Colors.black.withValues(alpha: 0.04),
                      blurRadius: 5,
                      offset: const Offset(0, 1.5),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: isSelected ? Colors.white : StarTheme.primaryBerry,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          '$count',
                          style: StarTheme.font(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                            color: isSelected ? StarTheme.primaryBerry : Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      city,
                      style: StarTheme.font(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: isSelected ? Colors.white : const Color(0xFF1E293B),
                      ),
                    ),
                    const SizedBox(width: 3),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.favoritesOnly ? 'الشبكات المفضلة' : 'الشبكات';
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: StarTheme.scaffoldLightBg,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          leading: widget.onBackToHome != null
              ? IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new_rounded,
                      color: StarTheme.textDark, size: 20),
                  tooltip: 'الرئيسية',
                  onPressed: widget.onBackToHome,
                )
              : (Navigator.canPop(context)
                  ? IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new_rounded,
                          color: StarTheme.textDark, size: 20),
                      onPressed: () => Navigator.pop(context),
                    )
                  : null),
          title: Text(
            title,
            style: StarTheme.font(
              fontSize: 19,
              fontWeight: FontWeight.w900,
              color: StarTheme.textDark,
            ),
          ),
          actions: [
            if (!widget.favoritesOnly)
              IconButton(
                tooltip: 'تحديث الشبكات من الخادم',
                onPressed: _isRefreshing ? null : () => _load(force: true),
                icon: _isRefreshing
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded),
              ),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
              child: TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'البحث في الشبكات...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'مسح البحث',
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: Color(0xFFE4E7EC)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: Color(0xFFE4E7EC)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(
                      color: StarTheme.primaryBerry,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ),
            if (!widget.favoritesOnly)
              _buildCityFilterBar(),
            Expanded(child: _buildNetworkContent()),
          ],
        ),
      ),
    );
  }

  Widget _buildNetworkContent() {
    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Lottie.asset(
              'photo/Loading Lottie animation.json',
              width: 130,
              height: 130,
              fit: BoxFit.contain,
              repeat: true,
            ),
            const SizedBox(height: 16),
            Text(
              'جاري تحميل وتحديث الشبكات...',
              style: StarTheme.font(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: StarTheme.textDark.withValues(alpha: 0.75),
              ),
            ),
          ],
        ),
      );
    }
    if (_error != null && !widget.favoritesOnly && _networks.isEmpty) {
      return _MessageState(
        icon: Icons.wifi_off_rounded,
        message:
            'تعذر تحميل الشبكات. تحقق من اتصالك بالإنترنت ثم أعد المحاولة.',
        actionLabel: 'تحديث',
        onAction: () => _load(force: true),
      );
    }
    final networks = _visibleNetworks;
    if (networks.isEmpty) {
      return _MessageState(
        icon: widget.favoritesOnly
            ? Icons.favorite_border_rounded
            : Icons.search_off_rounded,
        message: widget.favoritesOnly
            ? 'لم تضف أي شبكة إلى المفضلة بعد.'
            : 'لا توجد شبكات مطابقة للبحث.',
        actionLabel: widget.favoritesOnly ? null : 'تحديث',
        onAction: widget.favoritesOnly || _isRefreshing
            ? null
            : () => _load(force: true),
      );
    }
    return RefreshIndicator(
      color: StarTheme.primaryBerry,
      onRefresh: () => _load(force: true),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(
          16,
          2,
          16,
          widget.onBackToHome != null ? 100 : 28,
        ),
        itemCount: networks.length,
        separatorBuilder: (_, __) => const SizedBox(height: 14),
        itemBuilder: (context, index) {
          final network = networks[index];
          return _NetworkTile(
            index: index,
            network: network,
            isFavorite: _favorites.containsKey(network.id),
            onFavorite: () => _toggleFavorite(network),
            onTap: () async {
              if (network.isSalesPaused) {
                AppErrorDialog.show(
                  context,
                  'عذراً، مبيعات الكروت لهذه الشبكة متوقفة حالياً من قبل إدارة الشبكة.',
                );
                return;
              }
              await Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => NetworkClassesScreen(network: network),
                ),
              );
              if (!mounted) return;
              final favorites = await _readFavorites();
              if (mounted) setState(() => _favorites = favorites);
            },
          );
        },
      ),
    );
  }
}

class _NetworkTile extends StatefulWidget {
  final StarMobileNetwork network;
  final bool isFavorite;
  final VoidCallback onFavorite;
  final VoidCallback? onTap;
  final int index;

  const _NetworkTile({
    required this.network,
    
    required this.isFavorite,
    required this.onFavorite,
    required this.onTap,
    this.index = 0,
  });

  @override
  State<_NetworkTile> createState() => _NetworkTileState();
}

class _NetworkTileState extends State<_NetworkTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final delayMs = (widget.index * 55).clamp(0, 450);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 340 + delayMs),
      curve: Curves.easeOutCubic,
      builder: (context, progress, child) {
        return Transform.translate(
          offset: Offset(0, (1.0 - progress) * 26),
          child: Opacity(
            opacity: progress,
            child: child,
          ),
        );
      },
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.96 : 1.0,
          duration: const Duration(milliseconds: 130),
          curve: Curves.easeOutCubic,
          child: Container(
            height: 90,
            decoration: BoxDecoration(
              gradient: StarTheme.cardGradient,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: StarTheme.primaryBerry.withValues(alpha: 0.22),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.3),
                        width: 1.2,
                      ),
                    ),
                    child: const Icon(
                      Icons.wifi_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.network.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.right,
                          style: StarTheme.font(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                        if (widget.network.location.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            widget.network.location,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.right,
                            style: StarTheme.font(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.white.withValues(alpha: 0.82),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.25),
                      ),
                    ),
                    child: IconButton(
                      tooltip: widget.isFavorite ? 'إزالة من المفضلة' : 'إضافة للمفضلة',
                      onPressed: widget.onFavorite,
                      style: IconButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(42, 42),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
                        child: Icon(
                          widget.isFavorite
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          key: ValueKey<bool>(widget.isFavorite),
                          color: widget.isFavorite ? Colors.redAccent.shade100 : Colors.white,
                          size: 22,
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
}

class NetworkClassesScreen extends StatefulWidget {
  final StarMobileNetwork network;
  final StarMobileApiService? api;

  const NetworkClassesScreen({super.key, required this.network, this.api});

  @override
  State<NetworkClassesScreen> createState() => _NetworkClassesScreenState();
}

class _NetworkClassesScreenState extends State<NetworkClassesScreen> {
  static const _classesCacheKeyPrefix = 'star_mobile_classes_cache_v1_';
  static const _favoritesKey = 'star_mobile_favorite_networks_v1';

  StarMobileApiService get _api => widget.api ?? StarMobileApiService.instance;
  List<StarMobileCardClass> _classes = [];
  bool _isFavorite = false;
  bool _isLoading = true;
  bool _isOrdering = false;
  String? _error;
  final TextEditingController _phoneCtrl = TextEditingController();
  List<CabinetFavoriteItem> _localFavorites = [];

  @override
  void initState() {
    super.initState();
    _loadClasses();
    _loadFavoriteState();
    _loadLocalFavorites();
  }

  Future<void> _loadLocalFavorites() async {
    final list = await CabinetLocalStorageService.getFavorites();
    if (mounted) {
      setState(() => _localFavorites = list);
    }
  }

  void _openFavoritesModal() {
    TelecomFavoritesSheet.show(
      context,
      primaryColor: StarTheme.primaryBerry,
      initialFavorites: _localFavorites,
      getNetworkTitle: (_) => widget.network.name,
      onSelectPhone: (phone) {
        setState(() => _phoneCtrl.text = phone);
        FocusScope.of(context).unfocus();
        SystemChannels.textInput.invokeMethod('TextInput.hide');
      },
      onFavoritesChanged: () async {
        await _loadLocalFavorites();
      },
    );
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickContact() async {
    final picked = await ContactPickerService.pickPhoneContact();
    if (picked == null || !mounted) return;
    setState(() {
      _phoneCtrl.text = picked.number;
      _phoneCtrl.selection =
          TextSelection.fromPosition(TextPosition(offset: picked.number.length));
    });
  }

  Future<void> _loadFavoriteState() async {
    final preferences = await SharedPreferences.getInstance();
    final isFavorite =
        (preferences.getStringList(_favoritesKey) ?? const []).any((value) {
      try {
        final decoded = jsonDecode(value);
        return decoded is Map && '${decoded['id'] ?? ''}' == widget.network.id;
      } on FormatException {
        return false;
      }
    });
    if (mounted) setState(() => _isFavorite = isFavorite);
  }

  Future<void> _toggleFavorite() async {
    final preferences = await SharedPreferences.getInstance();
    final favorites = <String, StarMobileNetwork>{};
    for (final value in preferences.getStringList(_favoritesKey) ?? const []) {
      try {
        final decoded = jsonDecode(value);
        if (decoded is Map) {
          final network = StarMobileNetwork.fromStorageJson(
            Map<String, dynamic>.from(decoded),
          );
          if (network.id.isNotEmpty) favorites[network.id] = network;
        }
      } on FormatException {
        continue;
      }
    }

    final wasFavorite = favorites.containsKey(widget.network.id);
    if (wasFavorite) {
      favorites.remove(widget.network.id);
    } else {
      favorites[widget.network.id] = widget.network;
    }
    await preferences.setStringList(
      _favoritesKey,
      favorites.values.map((network) => jsonEncode(network.toJson())).toList(),
    );
    NetworksScreen.favoritesUpdateNotifier.value++;
    if (!mounted) return;

    setState(() => _isFavorite = !wasFavorite);
  }

  Future<void> _loadClasses() async {
    setState(() {
      _isLoading = _classes.isEmpty;
      _error = null;
    });
    try {
      final preferences = await SharedPreferences.getInstance();
      final cacheKey = '$_classesCacheKeyPrefix${widget.network.id}';
      final cached = <StarMobileCardClass>[];
      for (final value in preferences.getStringList(cacheKey) ?? const []) {
        try {
          final decoded = jsonDecode(value);
          if (decoded is Map) {
            final cardClass = StarMobileCardClass.fromJson(
              Map<String, dynamic>.from(decoded),
            );
            if (cardClass.id.isNotEmpty) cached.add(cardClass);
          }
        } on FormatException {
          continue;
        }
      }
      if (cached.isNotEmpty && mounted) {
        setState(() {
          _classes = cached;
          _isLoading = false;
        });
      }

      final List<StarMobileCardClass> classes;
      if (widget.network.id.startsWith('local_')) {
        final cleanId = widget.network.id.replaceFirst('local_', '');
        final netDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(cleanId)
            .collection('local_networks')
            .doc(cleanId)
            .get();
        if (netDoc.exists && netDoc.data()?['isSalesPaused'] == true) {
          if (!mounted) return;
          setState(() {
            _isLoading = false;
            _error = 'عذراً، مبيعات الكروت لهذه الشبكة متوقفة حالياً من قبل إدارة الشبكة.';
          });
          AppErrorDialog.show(
            context,
            'عذراً، مبيعات الكروت لهذه الشبكة متوقفة حالياً من قبل إدارة الشبكة.',
          );
          return;
        }
        classes = await LocalNetworkService.instance.getLocalNetworkCardClasses(widget.network.id);
      } else {
        classes = await _api.fetchClasses(widget.network.id);
      }
      await preferences.setStringList(
        cacheKey,
        classes.map((cardClass) => jsonEncode(cardClass.toJson())).toList(),
      );
      if (!mounted) return;
      setState(() {
        _classes = classes;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      final shouldShowError = _classes.isEmpty;
      setState(() {
        _isLoading = false;
        _error = shouldShowError
            ? 'تعذر تحميل الفئات. تحقق من اتصالك بالإنترنت ثم أعد المحاولة.'
            : null;
      });
      if (shouldShowError) {
        AppErrorDialog.show(context, _error!);
      }
    }
  }

  Future<void> _confirmOrder(StarMobileCardClass cardClass) async {
    if (widget.network.id.startsWith('local_')) {
      final cleanId = widget.network.id.replaceFirst('local_', '');
      try {
        final netDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(cleanId)
            .collection('local_networks')
            .doc(cleanId)
            .get();
        if (netDoc.exists && netDoc.data()?['isSalesPaused'] == true) {
          if (!mounted) return;
          AppErrorDialog.show(
            context,
            'عذراً، مبيعات الكروت لهذه الشبكة متوقفة حالياً من قبل إدارة الشبكة.',
          );
          return;
        }
      } catch (_) {}
    }

    if (!mounted) return;
    AppLoadingOverlay.show(context);
    try {
      await AppConfigService.instance.fetchLiveConfig(force: true);
    } catch (_) {}
    AppLoadingOverlay.hide();
    if (!mounted) return;

    if (!AppConfigService.instance
        .ensureServiceAvailable(context, 'networks')) {
      return;
    }

    final rate = AppConfigService.instance.getRateForService(serviceKey: 'local_networks');
    final rateDisplay = AppConfigService.instance.formatRateDisplay(rate);
    final calculatedAmount = AppConfigService.instance.calculateFinalAmount(
      baseAmount: cardClass.price.toDouble(),
      serviceKey: 'local_networks',
    );

    final phoneInput = toEnglishDigits(_phoneCtrl.text.trim());
    if (phoneInput.isNotEmpty && !RegExp(r'^7\d{8}$').hasMatch(phoneInput)) {
      if (!mounted) return;
      AppErrorDialog.show(
        context,
        'رقم الهاتف يجب أن يبدأ بـ 7 ويتكون من 9 أرقام.',
      );
      return;
    }
    bool accepted = false;
    await OrderReviewDialog.show(
      context,
      serviceName: widget.network.name,
      categoryName: cardClass.name,
      targetValue: phoneInput.isNotEmpty ? phoneInput : 'شراء كرت',
      amount: cardClass.price.toStringAsFixed(0),
      rateDisplay: rateDisplay,
      totalCost:
          calculatedAmount > 0 ? calculatedAmount : cardClass.price.toDouble(),
      serviceHeader: 'الشبكة',
      categoryHeader: 'الفئة',
      targetHeader: 'الطلب',
      accentColor: StarTheme.primaryBerry,
      onSms: () {
        final code = OfflineSmsLauncher.generateCardToken(
          networkId: widget.network.id,
          classId: cardClass.id,
          price: cardClass.price.toDouble(),
          isExternal: !widget.network.id.startsWith('local_'),
          targetPhone: phoneInput,
        );
        OfflineSmsLauncher.open(code);
      },
      onConfirm: () {
        accepted = true;
      },
    );
    if (!accepted || !mounted) return;

    final cardPrice = calculatedAmount > 0 ? calculatedAmount : cardClass.price.toDouble();
    Map<String, dynamic> userProfile = {};
    try {
      userProfile = await AuthService.instance.getProfile();
      final currentBalance = (userProfile['balance'] as num?)?.toDouble() ?? 0.0;
      if (currentBalance < cardPrice || currentBalance <= 0) {
        if (mounted) {
          AppErrorDialog.show(
            context,
            'رصيدك الحالي (${currentBalance.toStringAsFixed(2)} ريال) لا يكفي لشراء هذه البطاقة بقيمة (${cardPrice.toStringAsFixed(2)} ريال). يرجى شحن رصيدك أولاً.',
          );
        }
        return;
      }
    } catch (e) {
      if (mounted) AppErrorDialog.show(context, e.toString());
      return;
    }

    if (!mounted) return;
    setState(() => _isOrdering = true);
    AppLoadingOverlay.show(context, message: 'جاري شراء الكرت وتأكيد الطلب...');
    try {
      final opDigits = (10000000 + Random().nextInt(90000000)).toString();
      final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
      final webhookUrl =
          'https://wefaq2.vercel.app/api/webhook?userId=$currentUid&uid=$currentUid&transid=$opDigits';

      if (widget.network.id.startsWith('local_')) {
        final order = await LocalNetworkService.instance.orderLocalCard(
          networkId: widget.network.id,
          classId: cardClass.id,
        );
        if (!mounted) return;

        final ownerUid = widget.network.id.replaceFirst('local_', '');

        String buyerName = '';
        String buyerAccount = '';
        try {
          buyerName = (userProfile['fullName'] ?? userProfile['name'] ?? userProfile['firstName'] ?? '').toString();
          buyerAccount = (userProfile['accountNumber'] ?? userProfile['phone'] ?? '').toString();
        } catch (_) {}

        await AuthService.instance.deductBalanceAndRecordTransaction(
          amount: cardPrice,
          transactionType: 'شراء كرت شبكة',
          extraData: {
            'operationId': opDigits,
            'transactionId': opDigits,
            'networkName': widget.network.name,
            'className': cardClass.name,
            'cardNumber': order.cardNumber,
            'cardPassword': order.cardPassword,
            'card': order.cardNumber,
            'pwd': order.cardPassword,
            'net': widget.network.name,
            'cat': cardClass.name,
            'notes': '${widget.network.name} - ${cardClass.name}',
          },
        );

        if (ownerUid.isNotEmpty && ownerUid != currentUid) {
          await LocalNetworkService.instance.creditNetworkOwnerSalesShare(
            ownerUid: ownerUid,
            cardPrice: cardPrice,
            networkName: widget.network.name,
            className: cardClass.name,
            cardNumber: order.cardNumber,
            operationId: opDigits,
            buyerName: buyerName,
            buyerAccount: buyerAccount,
          );
        }

        if (!mounted) return;
        final targetPhone = _phoneCtrl.text.trim();
        if (targetPhone.isNotEmpty) {
          final currentBal = (userProfile['balance'] as num?)?.toDouble() ?? 0.0;
          final afterBal = (currentBal - cardPrice).clamp(0, double.infinity);
          unawaited(SmsGatewayClient.send(
            templateKey: 'network_card',
            phone: targetPhone,
            vars: {
              'network': widget.network.name,
              'card': order.cardNumber,
              'amount': cardPrice.toStringAsFixed(0),
              'balance': afterBal.toStringAsFixed(0),
            },
          ));
        }
        final operationDate = DateTime.now();
        AppLoadingOverlay.hide(context);
        setState(() => _isOrdering = false);
        SoundService.instance.playSuccess();
        await showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          backgroundColor: Colors.transparent,
          builder: (_) => _NetworkOrderResult(
            network: widget.network,
            cardClass: cardClass,
            rateDisplay: rateDisplay,
            finalCalculatedAmount: calculatedAmount,
            order: order,
            operationDate: operationDate,
            opDigits: opDigits,
          ),
        );
        return;
      }

      await AuthService.instance.deductBalanceAndRecordTransaction(
        amount: cardPrice,
        transactionType: 'شراء كرت شبكة',
        extraData: {
          'operationId': opDigits,
          'transactionId': opDigits,
          'status': 'pending',
          'readiness': 'قيد الانتظار',
          'networkName': widget.network.name,
          'className': cardClass.name,
          'net': widget.network.name,
          'cat': cardClass.name,
          'notes': '${widget.network.name} - ${cardClass.name}',
        },
      );

      late final StarMobileCardOrder order;
      try {
        order = await _api.orderCard(
          networkId: widget.network.id,
          classId: cardClass.id,
          transId: opDigits,
          backUrl: webhookUrl,
        );
      } on TimeoutException {
        if (!mounted) return;
        AppLoadingOverlay.hide(context);
        setState(() => _isOrdering = false);
        SoundService.instance.playSuccess();
        await showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          backgroundColor: Colors.transparent,
          builder: (_) => _NetworkOrderResult(
            network: widget.network,
            cardClass: cardClass,
            rateDisplay: rateDisplay,
            finalCalculatedAmount: calculatedAmount,
            order: StarMobileCardOrder(
              transactionId: opDigits,
              cardNumber: 'قيد المعالجة من المزود',
              cardPassword: '',
              price: cardPrice,
            ),
            operationDate: DateTime.now(),
            opDigits: opDigits,
          ),
        );
        return;
      } catch (e) {
        final str = e.toString().toLowerCase();
        final isNetError = str.contains('socketexception') ||
            str.contains('failed host lookup') ||
            str.contains('network is unreachable') ||
            str.contains('connection refused') ||
            str.contains('clientexception') ||
            str.contains('handshakeexception');
        if (isNetError) {
          if (!mounted) return;
          AppLoadingOverlay.hide(context);
          setState(() => _isOrdering = false);
          SoundService.instance.playSuccess();
          await showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            backgroundColor: Colors.transparent,
            builder: (_) => _NetworkOrderResult(
              network: widget.network,
              cardClass: cardClass,
              rateDisplay: rateDisplay,
              finalCalculatedAmount: calculatedAmount,
              order: StarMobileCardOrder(
                transactionId: opDigits,
                cardNumber: 'قيد المعالجة من المزود',
                cardPassword: '',
                price: cardPrice,
              ),
              operationDate: DateTime.now(),
              opDigits: opDigits,
            ),
          );
          return;
        }

        final cleanError = repairMojibake(
          e.toString().replaceFirst('Exception: ', '').replaceFirst('StarMobileApiException: ', ''),
        );
        await AuthService.instance.refundAndFailTransaction(
          transId: opDigits,
          amount: cardPrice,
          reason: cleanError,
        );
        if (!mounted) return;
        AppLoadingOverlay.hide(context);
        setState(() => _isOrdering = false);
        AppErrorDialog.show(context, cleanError);
        return;
      }

      await AuthService.instance.updateTransactionStatus(
        transId: opDigits,
        status: 'completed',
        readiness: 'جاهز',
        extraUpdates: {
          'card': order.cardNumber,
          'cardNumber': order.cardNumber,
          'pwd': order.cardPassword,
          'cardPassword': order.cardPassword,
          'networkName': widget.network.name,
          'className': cardClass.name,
          'net': widget.network.name,
          'cat': cardClass.name,
        },
      );

      if (!mounted) return;
      final targetPhone = _phoneCtrl.text.trim();
      if (targetPhone.isNotEmpty && order.cardNumber.isNotEmpty) {
        unawaited(() async {
          try {
            final prof = await AuthService.instance.getProfile();
            final bal = (prof['balance'] as num?)?.toDouble() ?? 0.0;
            await SmsGatewayClient.send(
              templateKey: 'network_card',
              phone: targetPhone,
              vars: {
                'network': widget.network.name,
                'card': order.cardNumber,
                'amount': cardPrice.toStringAsFixed(0),
                'balance': bal.toStringAsFixed(0),
              },
            );
          } catch (_) {}
        }());
      }
      final operationDate = DateTime.now();
      AppLoadingOverlay.hide(context);
      setState(() => _isOrdering = false);
      SoundService.instance.playSuccess();
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        builder: (_) => _NetworkOrderResult(
          network: widget.network,
          cardClass: cardClass,
          rateDisplay: rateDisplay,
          finalCalculatedAmount: calculatedAmount,
          order: order,
          operationDate: operationDate,
          opDigits: opDigits,
        ),
      );
    } catch (error) {
      AppLoadingOverlay.hide();
      if (mounted) {
        AppErrorDialog.show(context, error.toString());
      }
    } finally {
      AppLoadingOverlay.hide();
      if (mounted) {
        setState(() => _isOrdering = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppLoadingOverlay.wrapPopScope(
      extraBlocked: () => _isOrdering,
      child: Directionality(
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
          title: Text(
            widget.network.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: StarTheme.font(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: StarTheme.textDark,
            ),
          ),
        ),
        body: Column(
          children: [
            _NetworkHeader(
              network: widget.network,
              isFavorite: _isFavorite,
              onFavorite: _toggleFavorite,
            ),
            _buildPhoneInputBar(),
            Expanded(child: _buildClasses()),
            if (_isOrdering)
              const LinearProgressIndicator(color: StarTheme.primaryBerry),
          ],
        ),
      ),
    ),
    );
  }

  Widget _buildClasses() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: StarTheme.primaryBerry),
      );
    }
    if (_error != null && _classes.isEmpty) {
      return _MessageState(
        icon: Icons.wifi_off_rounded,
        message: 'تعذر تحميل الفئات. تحقق من اتصالك بالإنترنت ثم أعد المحاولة.',
        actionLabel: 'إعادة المحاولة',
        onAction: _loadClasses,
      );
    }
    if (_classes.isEmpty) {
      return const _MessageState(
        icon: Icons.credit_card_off_rounded,
        message: 'لا توجد فئات متاحة لهذه الشبكة حاليًا.',
      );
    }
    return RefreshIndicator(
      color: StarTheme.primaryBerry,
      onRefresh: _loadClasses,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: _classes.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) => _CardClassTile(
          index: index,
          cardClass: _classes[index],
          onTap: _isOrdering ? null : () => _confirmOrder(_classes[index]),
        ),
      ),
    );
  }

  Widget _buildPhoneInputBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
      child: Container(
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
        padding: const EdgeInsets.all(12),
        child: Row(
          textDirection: TextDirection.rtl,
          children: [
            GestureDetector(
              onTap: _openFavoritesModal,
              child: const Icon(
                Icons.favorite,
                color: StarTheme.primaryBerry,
                size: 26,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Container(
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(6),
                  border: const Border(
                    bottom: BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
                  ),
                ),
                child: Row(
                  textDirection: TextDirection.rtl,
                  children: [
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 10),
                      child: Icon(
                        Icons.phone_android_rounded,
                        color: StarTheme.primaryBerry,
                        size: 20,
                      ),
                    ),
                    Container(
                      width: 1.2,
                      height: 26,
                      color: const Color(0xFF94A3B8),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _phoneCtrl,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.done,
                        textAlign: TextAlign.right,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(9),
                          TextInputFormatter.withFunction((oldValue, newValue) {
                            final digits = toEnglishDigits(newValue.text)
                                .replaceAll(RegExp(r'\D'), '');
                            if (digits.isNotEmpty && !digits.startsWith('7')) {
                              return oldValue;
                            }
                            if (digits.length > 9) {
                              return oldValue;
                            }
                            return newValue.copyWith(
                              text: digits,
                              selection: TextSelection.collapsed(
                                  offset: digits.length),
                            );
                          }),
                        ],
                        onChanged: (val) {
                          setState(() {});
                          if (val.length >= 9) {
                            FocusManager.instance.primaryFocus?.unfocus();
                          }
                        },
                        style: StarTheme.font(
                          fontSize: 15.5,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          isDense: true,
                          hintText: 'رقم الهاتف',
                          hintStyle: StarTheme.font(
                            fontSize: 15,
                            color: Colors.grey[500],
                            fontWeight: FontWeight.w600,
                          ),
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                    if (_phoneCtrl.text.isNotEmpty)
                      GestureDetector(
                        onTap: () => setState(() => _phoneCtrl.clear()),
                        child: const Padding(
                          padding: EdgeInsets.only(left: 4),
                          child: Icon(
                            Icons.cancel,
                            color: StarTheme.primaryBerry,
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
                color: StarTheme.primaryBerry,
                borderRadius: BorderRadius.circular(1.5),
              ),
            ),
            const SizedBox(height: 2),
            Container(
              width: 28,
              height: 23,
              decoration: BoxDecoration(
                color: StarTheme.primaryBerry,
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
                color: StarTheme.primaryBerry,
                borderRadius: BorderRadius.circular(1.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NetworkHeader extends StatelessWidget {
  final StarMobileNetwork network;
  final bool isFavorite;
  final VoidCallback onFavorite;

  const _NetworkHeader({
    required this.network,
    
    required this.isFavorite,
    required this.onFavorite,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        child: _NetworkTile(
          network: network,
          isFavorite: isFavorite,
          onFavorite: onFavorite,
          onTap: null,
        ),
      );
}

class _CardClassTile extends StatelessWidget {
  final StarMobileCardClass cardClass;
  final VoidCallback? onTap;
  final int index;

  const _CardClassTile({
    required this.cardClass,
    required this.onTap,
    this.index = 0,
  });

  @override
  Widget build(BuildContext context) {
    final delayMs = (index * 45).clamp(0, 400);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 320 + delayMs),
      curve: Curves.easeOutCubic,
      builder: (context, progress, child) {
        return Transform.translate(
          offset: Offset(0, (1.0 - progress) * 20),
          child: Opacity(
            opacity: progress,
            child: child,
          ),
        );
      },
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE9E7E8)),
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        cardClass.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: StarTheme.font(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: StarTheme.textDark,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '${_priceText(cardClass.price)} ر.ي',
                      style: StarTheme.font(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: StarTheme.primaryBerry,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _ClassAttribute(
                        icon: Icons.data_usage_rounded,
                        label: 'البيانات',
                        value: cardClass.dataLimit.isEmpty
                            ? 'غير محدد'
                            : cardClass.dataLimit,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ClassAttribute(
                        icon: Icons.schedule_rounded,
                        label: 'الصلاحية',
                        value: cardClass.validity.isEmpty
                            ? 'غير محددة'
                            : cardClass.validity,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 44,
                  child: FilledButton(
                    onPressed: onTap,
                    style: FilledButton.styleFrom(
                      backgroundColor: StarTheme.primaryBerry,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'شراء الكرت',
                      style: StarTheme.font(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ClassAttribute extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _ClassAttribute({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 62),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: StarTheme.primaryLighter,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        children: [
          Icon(icon, color: StarTheme.primaryBerry, size: 17),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: StarTheme.font(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: StarTheme.textMuted,
                  ),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: StarTheme.font(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: StarTheme.primaryDark,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NetworkOrderResult extends StatelessWidget {
  final StarMobileNetwork network;
  final StarMobileCardClass cardClass;

  final String? rateDisplay;
  final double? finalCalculatedAmount;
  final StarMobileCardOrder order;
  final DateTime operationDate;
  final String opDigits;

  const _NetworkOrderResult({
    required this.network,
    this.rateDisplay,
    this.finalCalculatedAmount,
    required this.cardClass,
    required this.order,
    required this.operationDate,
    required this.opDigits,
  });

  @override
  Widget build(BuildContext context) {
    final amount = order.price == 0 ? cardClass.price : order.price;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding:
            EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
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
                    Image.asset(
                      'photo/5.png',
                      width: 180,
                      height: 70,
                      cacheWidth: 360,
                      cacheHeight: 140,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE7F6EE),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Text(
                        'تم شراء الكرت بنجاح',
                        style: StarTheme.font(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFF16834A),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _PurchaseAmountPanel(amount: amount),
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F6FA),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        children: [
                          _ConfirmationRow(
                            label: 'رقم العملية',
                            value: opDigits,
                          ),
                          const Divider(height: 1),
                          _ConfirmationRow(
                            label: 'تاريخ العملية',
                            value: _operationDateText(operationDate),
                          ),
                          const Divider(height: 1),
                          _ConfirmationRow(
                            label: 'اسم الشبكة',
                            value: network.name,
                          ),
                          const Divider(height: 1),
                          _ConfirmationRow(
                            label: 'الفئة',
                            value: cardClass.name,
                          ),
                          const Divider(height: 1),
                          if (rateDisplay != null && rateDisplay!.isNotEmpty) ...[
                            _ConfirmationRow(
                              label: 'النسبة',
                              value: rateDisplay!,
                              emphasized: true,
                            ),
                            const Divider(height: 1),
                          ],
                          _ConfirmationRow(
                            label: 'المبلغ الاجمالي',
                            value: '${_priceText(amount)} ر.ي',
                            emphasized: true,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    _CardCredential(
                        label: 'رقم الكرت', value: order.cardNumber),
                    if (order.cardPassword.isNotEmpty &&
                        order.cardPassword != order.cardNumber) ...[
                      const SizedBox(height: 8),
                      _CardCredential(
                        label: 'كلمة المرور',
                        value: order.cardPassword,
                      ),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: FilledButton.styleFrom(
                          backgroundColor: StarTheme.primaryBerry,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          'تم',
                          style: StarTheme.font(
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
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
                  color: const Color(0xFF16834A),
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
    );
  }
}

String _operationDateText(DateTime date) {
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  final minute = date.minute.toString().padLeft(2, '0');
  final period = date.hour < 12 ? 'ص' : 'م';
  return '${date.day}/${date.month}/${date.year} - $hour:$minute $period';
}

class _CardCredential extends StatelessWidget {
  final String label;
  final String value;

  const _CardCredential({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F5F6),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style:
                      StarTheme.font(fontSize: 11, color: StarTheme.textMuted),
                ),
                const SizedBox(height: 3),
                SelectableText(
                  value,
                  textDirection: TextDirection.ltr,
                  style: StarTheme.font(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: StarTheme.textDark,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'نسخ $label',
            onPressed: () {
              Clipboard.setData(ClipboardData(text: value));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('تم نسخ $label')),
              );
            },
            icon: const Icon(Icons.copy_rounded),
            color: StarTheme.primaryBerry,
          ),
        ],
      ),
    );
  }
}

class _MessageState extends StatelessWidget {
  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _MessageState({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: StarTheme.primaryBerry),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: StarTheme.font(
                fontSize: 14,
                height: 1.5,
                color: StarTheme.textMuted,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: onAction,
                style: OutlinedButton.styleFrom(
                  foregroundColor: StarTheme.primaryBerry,
                ),
                icon: const Icon(Icons.refresh_rounded),
                label: Text(actionLabel!, style: StarTheme.font()),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

String _priceText(num price) =>
    price == price.roundToDouble() ? price.toStringAsFixed(0) : '$price';
class _PurchaseAmountPanel extends StatelessWidget {
  final num amount;

  const _PurchaseAmountPanel({required this.amount});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: StarTheme.primaryBerry,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: StarTheme.primaryBerry.withValues(alpha: 0.2),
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
            '${_priceText(amount)} ر.ي',
            textAlign: TextAlign.center,
            style: StarTheme.font(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            arabicYemeniRiyalAmountWords(amount),
            textAlign: TextAlign.center,
            style: StarTheme.font(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.white.withValues(alpha: 0.92),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfirmationRow extends StatelessWidget {
  final String label;
  final String value;
  final bool emphasized;

  const _ConfirmationRow({
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: StarTheme.font(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: StarTheme.textMuted,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 3,
            child: Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.left,
              style: StarTheme.font(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: emphasized ? StarTheme.primaryBerry : StarTheme.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

