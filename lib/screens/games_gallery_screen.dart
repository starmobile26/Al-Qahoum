import 'package:myapp/services/app_config_service.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:myapp/screens/Settings/recharge_payment_success_sheet.dart';
import 'package:myapp/services/auth_service.dart';
import 'package:myapp/services/sound_service.dart';
import 'package:myapp/theme/star_theme.dart';
import 'package:myapp/utils/arabic_text.dart';
import 'package:myapp/utils/app_error_dialog.dart';
import 'package:myapp/utils/app_loading_overlay.dart';

class GameItem {
  final String id;
  final String name;
  final String subName;
  final String imageAsset;
  final String currencyName;
  final String idPlaceholder;

  const GameItem({
    required this.id,
    required this.name,
    required this.subName,
    required this.imageAsset,
    required this.currencyName,
    required this.idPlaceholder,
  });
}

class GamePackage {
  final String id;
  final String code;
  final String name;
  final double price;
  final int roundedPrice;

  const GamePackage({
    required this.id,
    required this.code,
    required this.name,
    required this.price,
    required this.roundedPrice,
  });
}

class GamesGalleryScreen extends StatefulWidget {
  const GamesGalleryScreen({super.key});

  @override
  State<GamesGalleryScreen> createState() => _GamesGalleryScreenState();
}

class _GamesGalleryScreenState extends State<GamesGalleryScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  static const List<GameItem> _games = [
    GameItem(
      id: 'pubg',
      name: 'ببجي موبايل',
      subName: 'PUBG Mobile UC',
      imageAsset: 'assets/images/bbgi.jpg',
      currencyName: 'شدة',
      idPlaceholder: 'أدخل معرف اللاعب (Player ID)',
    ),
    GameItem(
      id: 'freefire',
      name: 'فري فاير',
      subName: 'Garena Free Fire',
      imageAsset: 'assets/images/fri farr.jpg',
      currencyName: 'جوهرة',
      idPlaceholder: 'أدخل معرف الحساب (Player ID)',
    ),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<GameItem> get _filteredGames {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return _games;
    return _games.where((game) {
      return game.name.toLowerCase().contains(query) ||
          game.subName.toLowerCase().contains(query) ||
          game.id.toLowerCase().contains(query);
    }).toList();
  }

  void _openGame(GameItem game) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GamePackagesScreen(game: game),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final games = _filteredGames;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          backgroundColor: Colors.white,
          foregroundColor: StarTheme.textDark,
          elevation: 0,
          centerTitle: true,
          title: Text(
            'شحن الألعاب',
            style: StarTheme.font(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: StarTheme.textDark,
            ),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: StarTheme.textDark),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        body: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              color: Colors.white,
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: TextField(
                  controller: _searchController,
                  textDirection: TextDirection.rtl,
                  onChanged: (val) => setState(() => _searchQuery = val),
                  style: StarTheme.font(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: StarTheme.textDark,
                  ),
                  decoration: InputDecoration(
                    hintText: 'ابحث عن لعبتك المفضلة',
                    hintStyle: StarTheme.font(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF94A3B8),
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: StarTheme.primaryBerry,
                      size: 22,
                    ),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 8),

            Expanded(
              child: games.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.sports_esports_outlined,
                            size: 64,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'لم يتم العثور على اللعبة المطلوبة',
                            style: StarTheme.font(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      physics: const BouncingScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 14,
                        childAspectRatio: 0.74,
                      ),
                      itemCount: games.length,
                      itemBuilder: (context, index) {
                        final game = games[index];
                        return _buildGameCard(game);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGameCard(GameItem game) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x100F172A),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _openGame(game),
          borderRadius: BorderRadius.circular(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 11,
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(19)),
                  child: Image.asset(
                    game.imageAsset,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: StarTheme.primaryBerry.withValues(alpha: 0.1),
                      child: const Icon(
                        Icons.sports_esports_rounded,
                        size: 40,
                        color: StarTheme.primaryBerry,
                      ),
                    ),
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
                child: Column(
                  children: [
                    Text(
                      game.name,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: StarTheme.font(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: StarTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      game.subName,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: StarTheme.font(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: StarTheme.textMuted,
                      ),
                    ),
                    const SizedBox(height: 8),

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      decoration: BoxDecoration(
                        gradient: StarTheme.cardGradient,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: StarTheme.primaryBerry.withValues(alpha: 0.25),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          'شحن الآن',
                          style: StarTheme.font(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class GamePackagesScreen extends StatefulWidget {
  final GameItem game;

  const GamePackagesScreen({super.key, required this.game});

  @override
  State<GamePackagesScreen> createState() => _GamePackagesScreenState();
}

class _GamePackagesScreenState extends State<GamePackagesScreen> {
  static const Map<String, List<GamePackage>> _gamePackages = {
    'pubg': [
      GamePackage(id: '10', code: '10', name: '10 شدات', price: 138.0, roundedPrice: 138),
      GamePackage(id: '60', code: '60', name: '60 شدة', price: 495.0, roundedPrice: 495),
      GamePackage(id: '325', code: '325', name: '325 شدة', price: 2454.0, roundedPrice: 2454),
      GamePackage(id: '385', code: '385', name: '385 شدة', price: 4909.0, roundedPrice: 4909),
      GamePackage(id: '660', code: '660', name: '660 شدة', price: 5404.0, roundedPrice: 5404),
      GamePackage(id: '720', code: '720', name: '720 شدة', price: 12283.0, roundedPrice: 12283),
      GamePackage(id: '1800', code: '1800', name: '1800 شدة', price: 24413.0, roundedPrice: 24413),
      GamePackage(id: '8100', code: '8100', name: '8100 شدة', price: 48832.0, roundedPrice: 48832),
    ],
    'freefire': [
      GamePackage(id: '100', code: '100', name: '100 جوهرة', price: 534.0, roundedPrice: 534),
      GamePackage(id: '210', code: '210', name: '210 جوهرة', price: 1068.0, roundedPrice: 1068),
      GamePackage(id: '530', code: '530', name: '530 جوهرة', price: 2669.0, roundedPrice: 2669),
      GamePackage(id: '1080', code: '1080', name: '1080 جوهرة', price: 5339.0, roundedPrice: 5339),
      GamePackage(id: '2200', code: '2200', name: '2200 جوهرة', price: 10677.0, roundedPrice: 10677),
      GamePackage(id: 'weekly', code: 'weekly', name: 'عضوية اسبوعية', price: 1200.0, roundedPrice: 1200),
      GamePackage(id: 'monthly', code: 'monthly', name: 'عضوية شهرية', price: 5875.0, roundedPrice: 5875),
      GamePackage(id: 'booyah', code: 'booyah', name: 'بويا باس', price: 1797.0, roundedPrice: 1797),
    ],
  };

  GamePackage? _selectedPackage;
  final TextEditingController _playerIdController = TextEditingController();
  final FocusNode _playerIdFocus = FocusNode();
  bool _isBusy = false;

  @override
  void dispose() {
    _playerIdController.dispose();
    _playerIdFocus.dispose();
    super.dispose();
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data != null && data.text != null && data.text!.isNotEmpty) {
      final cleanText = data.text!.replaceAll(RegExp(r'\s+'), '');
      setState(() {
        _playerIdController.text = cleanText;
      });
    }
  }

  Future<void> _handlePaymentPressed() async {
    final playerId = _playerIdController.text.trim();
    if (playerId.isEmpty) {
      AppErrorDialog.show(context, 'يرجى إدخال معرف اللاعب أولاً.');
      return;
    }
    if (_selectedPackage == null) {
      AppErrorDialog.show(context, 'يرجى اختيار الفئة المطلوبة أولاً.');
      return;
    }

    FocusScope.of(context).unfocus();
    _playerIdFocus.unfocus();

    AppLoadingOverlay.show(context);
    try {
      await AppConfigService.instance.fetchLiveConfig(force: true);
    } catch (_) {}
    AppLoadingOverlay.hide();
    if (!mounted) return;

    final package = _selectedPackage!;
    final serviceKey = widget.game.id;
    final rate = AppConfigService.instance.getRateForService(serviceKey: serviceKey);
    final rateDisplay = AppConfigService.instance.formatRateDisplay(rate);
    final calculatedAmount = AppConfigService.instance.calculateFinalAmount(
      baseAmount: package.roundedPrice.toDouble(),
      serviceKey: serviceKey,
    ).round();
    final totalAmount = calculatedAmount;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x99000000),
      builder: (sheetContext) => _GameConfirmationSheet(
        game: widget.game,
        package: package,
        playerId: playerId,
        rateDisplay: rateDisplay,
        totalAmount: totalAmount,
        onCancel: () => Navigator.of(sheetContext).pop(),
        onConfirm: () {
          Navigator.of(sheetContext).pop();
          _submitCharge(
            playerId: playerId,
            package: package,
            totalAmount: totalAmount,
          );
        },
      ),
    );
  }

  Future<void> _submitCharge({
    required String playerId,
    required GamePackage package,
    required int totalAmount,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      AppErrorDialog.show(context, 'يرجى تسجيل الدخول لتنفيذ العملية.');
      return;
    }

    final opDigits = (10000000 + Random().nextInt(90000000)).toString();
    final webhookUrl =
        'https://alqahoum2.vercel.app/api/webhook?userId=${user.uid}&uid=${user.uid}&transid=$opDigits';

    setState(() => _isBusy = true);
    AppLoadingOverlay.show(context, message: 'جاري تنفيذ طلب الشحن...');

    final gameType = widget.game.id == 'pubg' ? 'تسديد ببجي موبايل' : 'تسديد فري فاير';

    try {
      await AuthService.instance.deductBalanceAndRecordTransaction(
        amount: totalAmount.toDouble(),
        transactionType: gameType,
        extraData: {
          'operationId': opDigits,
          'transactionId': opDigits,
          'status': 'pending',
          'readiness': 'قيد الانتظار',
          'networkName': widget.game.name,
          'className': package.name,
          'phone': playerId,
          'notes': 'معرف اللاعب: $playerId - الصنف: ${package.name} - المبلغ: $totalAmount ر.ي',
        },
      );

      const apiUrl = 'https://star26.vercel.app/api/external/v1/games';
      const apiKey = 'star_27cwiz9sw1ehc7t38svv9am';

      http.Response? response;
      try {
        response = await http
            .post(
              Uri.parse(apiUrl),
              headers: {
                'Authorization': 'Bearer $apiKey',
                'Content-Type': 'application/json',
              },
              body: jsonEncode({
                'action': 'pay',
                'game': widget.game.id,
                'playerId': playerId,
                'packageCode': package.code,
                'transid': opDigits,
                'backurl': webhookUrl,
              }),
            )
            .timeout(const Duration(seconds: 30));
      } on TimeoutException {
        if (!mounted) return;
        SoundService.instance.playSuccess();
        AppLoadingOverlay.hide();
        _showSuccessReceipt(
          transId: opDigits,
          playerId: playerId,
          packageName: package.name,
          amount: '$totalAmount',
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
          SoundService.instance.playSuccess();
          AppLoadingOverlay.hide();
          _showSuccessReceipt(
            transId: opDigits,
            playerId: playerId,
            packageName: package.name,
            amount: '$totalAmount',
          );
          return;
        }
        rethrow;
      }

      Object? decodedObj;
      try {
        decodedObj = jsonDecode(response.body);
      } catch (_) {}

      final decoded = decodedObj is Map<String, dynamic> ? decodedObj : <String, dynamic>{};
      final bool isSuccess = response.statusCode == 200 && decoded['success'] == true;

      if (isSuccess) {
        await AuthService.instance.updateTransactionStatus(
          transId: opDigits,
          status: 'completed',
          readiness: 'جاهز',
        );

        if (!mounted) return;
        SoundService.instance.playSuccess();
        AppLoadingOverlay.hide();
        _showSuccessReceipt(
          transId: opDigits,
          playerId: playerId,
          packageName: package.name,
          amount: '$totalAmount',
        );
      } else {
        final sourceMsg = decoded['message'] ?? decoded['error'] ?? decoded['desc'] ?? 'فشل تنفيذ عملية الشحن من المزود.';
        final cleanMsg = repairMojibake(sourceMsg.toString().trim());

        await AuthService.instance.refundAndFailTransaction(
          transId: opDigits,
          amount: totalAmount.toDouble(),
          reason: cleanMsg,
        );

        if (!mounted) return;
        AppLoadingOverlay.hide();
        AppErrorDialog.show(context, cleanMsg);
      }
    } catch (error) {
      if (mounted) {
        AppLoadingOverlay.hide();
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

  void _showSuccessReceipt({
    required String transId,
    required String playerId,
    required String packageName,
    required String amount,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x99000000),
      builder: (sheetContext) => RechargePaymentSuccessSheet(
        accentColor: StarTheme.primaryBerry,
        transId: transId,
        serviceName: widget.game.name,
        categoryName: packageName,
        phoneLabel: 'معرف اللاعب',
        phone: playerId,
        amount: amount,
        amountLabel: 'المبلغ الاجمالي',
        onClose: () => Navigator.of(sheetContext).pop(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final packages = _gamePackages[widget.game.id] ?? const [];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          backgroundColor: Colors.white,
          foregroundColor: StarTheme.textDark,
          elevation: 0,
          centerTitle: true,
          title: Text(
            widget.game.name,
            style: StarTheme.font(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: StarTheme.textDark,
            ),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: StarTheme.textDark),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        body: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0C000000),
                      blurRadius: 10,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.asset(
                            widget.game.imageAsset,
                            width: 50,
                            height: 50,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            widget.game.name,
                            style: StarTheme.font(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: StarTheme.textDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFCBD5E1)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _playerIdController,
                              focusNode: _playerIdFocus,
                              keyboardType: TextInputType.number,
                              textAlign: TextAlign.right,
                              style: StarTheme.font(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: Colors.black,
                              ),
                              decoration: InputDecoration(
                                hintText: widget.game.idPlaceholder,
                                hintStyle: StarTheme.font(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF94A3B8),
                                ),
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                              ),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: _pasteFromClipboard,
                            icon: const Icon(Icons.paste_rounded, size: 16),
                            label: Text(
                              'لصق',
                              style: StarTheme.font(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            style: TextButton.styleFrom(
                              foregroundColor: StarTheme.primaryBerry,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            SliverPadding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 0.88,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final pkg = packages[index];
                    final isSelected = _selectedPackage?.id == pkg.id;
                    return _buildPackageCard(pkg, isSelected);
                  },
                  childCount: packages.length,
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -3),
                ),
              ],
            ),
            child: SizedBox(
              width: double.infinity,
              height: 54,
              child: FilledButton(
                onPressed: _isBusy ? null : _handlePaymentPressed,
                style: FilledButton.styleFrom(
                  backgroundColor: StarTheme.primaryBerry,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 2,
                ),
                child: Text(
                  'تسديد',
                  style: StarTheme.font(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPackageCard(GamePackage package, bool isSelected) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSelected ? StarTheme.primaryBerry : const Color(0xFFCBD5E1),
          width: isSelected ? 2.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: isSelected
                ? StarTheme.primaryBerry.withValues(alpha: 0.25)
                : const Color(0x140F172A),
            blurRadius: isSelected ? 8 : 6,
            offset: const Offset(0, 3),
          ),
        ],
        image: DecorationImage(
          image: AssetImage(widget.game.imageAsset),
          fit: BoxFit.cover,
          colorFilter: ColorFilter.mode(
            Colors.black.withValues(alpha: isSelected ? 0.75 : 0.65),
            BlendMode.darken,
          ),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            setState(() {
              _selectedPackage = package;
            });
          },
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (isSelected)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 4),
                    child: Icon(
                      Icons.check_circle_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                Text(
                  package.name,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: StarTheme.font(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? StarTheme.primaryBerry
                        : StarTheme.primaryBerry.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: StarTheme.primaryBerry.withValues(alpha: 0.35),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    '${package.roundedPrice} ر.ي',
                    style: StarTheme.font(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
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

class _GameConfirmationSheet extends StatelessWidget {
  final GameItem game;
  final GamePackage package;
  final String playerId;
  final String rateDisplay;
  final int totalAmount;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  const _GameConfirmationSheet({
    required this.game,
    required this.package,
    required this.playerId,
    required this.rateDisplay,
    required this.totalAmount,
    required this.onCancel,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    final rows = [
      MapEntry('اللعبة', game.name),
      MapEntry('معرف اللاعب', playerId),
      MapEntry('الفئة', package.name),
      if (rateDisplay.isNotEmpty) MapEntry('النسبة', rateDisplay),
      MapEntry('المبلغ الاجمالي', '$totalAmount ر.ي'),
    ];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 42),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 56, 20, 24),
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
                        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
                        decoration: BoxDecoration(
                          color: StarTheme.primaryBerry,
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: [
                            BoxShadow(
                              color: StarTheme.primaryBerry.withValues(alpha: 0.35),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Text(
                              'المبلغ الاجمالي',
                              style: StarTheme.font(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Colors.white.withValues(alpha: 0.9),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '$totalAmount ر.ي',
                              textAlign: TextAlign.center,
                              style: StarTheme.font(
                                fontSize: 28,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'ريال يمني',
                              style: StarTheme.font(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Colors.white.withValues(alpha: 0.9),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F6FA),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          children: [
                            for (var index = 0; index < rows.length; index++) ...[
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 13),
                                child: Row(
                                  children: [
                                    Text(
                                      rows[index].key,
                                      style: StarTheme.font(
                                        fontSize: 13,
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
                                            fontSize: 13,
                                            fontWeight: FontWeight.w800,
                                            color: (rows[index].key == 'النسبة' ||
                                                    rows[index].key == 'المبلغ الاجمالي')
                                                ? StarTheme.primaryBerry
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
                      const SizedBox(height: 20),

                      Row(
                        children: [
                          Expanded(
                            flex: 1,
                            child: SizedBox(
                              height: 56,
                              child: TextButton(
                                onPressed: onCancel,
                                style: TextButton.styleFrom(
                                  backgroundColor: const Color(0xFFF3F6FA),
                                  foregroundColor: StarTheme.textMuted,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(18),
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
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: SizedBox(
                              height: 56,
                              child: FilledButton(
                                onPressed: onConfirm,
                                style: FilledButton.styleFrom(
                                  backgroundColor: StarTheme.primaryBerry,
                                  foregroundColor: Colors.white,
                                  elevation: 2,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                ),
                                child: Text(
                                  'تأكيد',
                                  style: StarTheme.font(
                                    fontSize: 16.5,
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
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: StarTheme.primaryBerry,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 6),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x18000000),
                        blurRadius: 10,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.sports_esports_rounded,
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
