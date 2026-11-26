import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:myapp/screens/notifications_screen.dart';
import 'package:myapp/screens/payment_services_screen.dart';
import 'package:myapp/screens/recharge_screen.dart';
import 'package:myapp/screens/networks_screen.dart';
import 'package:myapp/screens/service_placeholder_screen.dart';
import 'package:myapp/screens/star_account_screen.dart';
import 'package:myapp/screens/transfer_to_subscriber_screen.dart';
import 'package:myapp/screens/feed_account_screen.dart';
import 'package:myapp/screens/games_gallery_screen.dart';
import 'package:myapp/screens/technical_support_screen.dart';
import 'package:myapp/services/auth_service.dart';
import 'package:myapp/services/local_network_service.dart';
import 'package:myapp/services/device_service.dart';
import 'package:myapp/services/notification_service.dart';
import 'package:myapp/services/star_receipt_service.dart';
import 'package:myapp/theme/star_theme.dart';

class StarHomeScreen extends StatefulWidget {
  const StarHomeScreen({super.key});

  @override
  State<StarHomeScreen> createState() => _StarHomeScreenState();
}

class _StarHomeScreenState extends State<StarHomeScreen>
    with TickerProviderStateMixin {
  int _currentTab = 0;
  bool _isBalanceVisible = false;
  late final PageController _bannerController;
  int _currentBannerIndex = 0;
  Timer? _bannerTimer;
  bool _isExitDialogShowing = false;

  String _txCategoryFilter = 'الكل';
  DateTimeRange? _txDateRange;
  int _txLimit = 10;
  bool _isLoadingMoreTx = false;
  double _cachedBalance = 0.0;
  Map<String, dynamic> _cachedProfile = const {};
  int _favoritesTabKey = 0;



  final List<String> _bannerImages = [
    'assets/images/banr4.png',
    'assets/images/banr3.png',
  ];

  @override
  void initState() {
    super.initState();
    NetworksScreen.preloadFavorites();
    _bannerController = PageController();
    _startBannerTimer();
    DeviceService.instance.registerCurrentDevice();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      NotificationService.instance.requestNotificationPermission();
      final user = AuthService.instance.currentUser;
      if (user != null) {
        NotificationService.instance.syncUserFcmToken(user.uid);
        unawaited(LocalNetworkService.instance.reconcileOwnerUncreditedSales(user.uid));
      }
    });
  }

  void _startBannerTimer() {
    _bannerTimer?.cancel();
    _bannerTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_bannerController.hasClients) {
        _currentBannerIndex = (_currentBannerIndex + 1) % _bannerImages.length;
        _bannerController.animateToPage(
          _currentBannerIndex,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOutCubic,
        );
      }
    });
  }

  Widget _homeAnimated(int idx, Widget child) => child;

  @override
  void dispose() {
    _bannerTimer?.cancel();
    _bannerController.dispose();

    super.dispose();
  }

  void _openService(String title, IconData icon) {
    if (title == 'سجل العمليات') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => Directionality(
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
                  'سجل العمليات',
                  style: StarTheme.font(
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    color: StarTheme.textDark,
                  ),
                ),
              ),
              body: _buildTransactionsTab(_cachedBalance, _cachedProfile, isPushed: true),
            ),
          ),
        ),
      );
      return;
    }
    if (title == 'تسديد رصيد') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const RechargeScreen(),
        ),
      );
      return;
    }
    if (title == 'المدفوعات') {
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        barrierColor: const Color(0x99000000),
        builder: (_) => const PaymentServicesScreen(),
      );
      return;
    }
    if (title == 'الشبكات') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const NetworksScreen()),
      );
      return;
    }
    if (title == 'المفضلة') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const NetworksScreen(favoritesOnly: true),
        ),
      );
      return;
    }
    if (title == 'تحويل لمشترك') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const TransferToSubscriberScreen(),
        ),
      );
      return;
    }
    if (title == 'غذي حسابك') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const FeedAccountScreen(),
        ),
      );
      return;
    }
    if (title == 'معرض الألعاب') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const GamesGalleryScreen(),
        ),
      );
      return;
    }
    if (title == 'الدعم الفني') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const TechnicalSupportScreen(),
        ),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ServicePlaceholderScreen(title: title, icon: icon),
      ),
    );
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour >= 4 && hour < 12) {
      return 'صباح الخير';
    } else {
      return 'مساء الخير';
    }
  }

  Future<void> _confirmExit() async {
    if (_isExitDialogShowing) return;
    _isExitDialogShowing = true;

    final shouldExit = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.symmetric(horizontal: 28),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 400),
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.14),
                  blurRadius: 32,
                  offset: const Offset(0, 16),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: StarTheme.primaryLighter,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(
                    Icons.exit_to_app_rounded,
                    color: StarTheme.primaryBerry,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'هل أنت متأكد من الخروج؟',
                  textAlign: TextAlign.center,
                  style: StarTheme.font(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: StarTheme.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'سيتم إغلاق التطبيق والعودة إلى شاشة الجهاز.',
                  textAlign: TextAlign.center,
                  style: StarTheme.font(
                    fontSize: 14,
                    height: 1.5,
                    color: StarTheme.textMuted,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(dialogContext).pop(false),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: StarTheme.textDark,
                          minimumSize: const Size.fromHeight(50),
                          side: const BorderSide(color: Color(0xFFE5E7EB)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          'إلغاء',
                          style: StarTheme.font(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => Navigator.of(dialogContext).pop(true),
                        style: FilledButton.styleFrom(
                          backgroundColor: StarTheme.primaryBerry,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          'موافق',
                          style: StarTheme.font(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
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
      ),
    );

    _isExitDialogShowing = false;
    if (mounted && shouldExit == true) {
      await SystemNavigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          if (_currentTab != 0) {
            setState(() => _currentTab = 0);
          } else {
            _confirmExit();
          }
        }
      },
      child: StreamBuilder<Map<String, dynamic>>(
        stream: AuthService.instance.watchProfile(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Scaffold(
              backgroundColor: StarTheme.scaffoldLightBg,
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'تعذر تحميل بيانات حسابك من Firebase. تحقق من الاتصال وحاول مجددًا.',
                    textAlign: TextAlign.center,
                    style: StarTheme.font(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: StarTheme.textMuted,
                    ),
                  ),
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Scaffold(
              backgroundColor: StarTheme.scaffoldLightBg,
              body: Center(
                child: CircularProgressIndicator(color: StarTheme.primaryBerry),
              ),
            );
          }

          final profile = snapshot.data!;
          final balance = (profile['balance'] as num?)?.toDouble() ?? 0.0;
          _cachedProfile = profile;
          _cachedBalance = balance;
          final rawName = profile['fullName'] ?? profile['name'] ?? 'ماجد';
          final firstName = rawName
              .toString()
              .split(' ')
              .firstWhere((e) => e.isNotEmpty, orElse: () => 'أهلاً');

          return Scaffold(
            extendBody: true,
            backgroundColor: Colors.transparent,
            body: Container(
              width: double.infinity,
              height: double.infinity,
              decoration: const BoxDecoration(
                gradient: StarTheme.dashboardBgGradient,
              ),
              child: SafeArea(
                top: _currentTab != 1, // السماح لصفحة الدعم بالامتداد تحت شريط الحالة الأحمر
                bottom: false,
                child: IndexedStack(
                  index: _currentTab,
                  children: [
                    _buildDashboardTab(balance, firstName, profile),
                    _buildSupportTab(),
                    _buildTransactionsTab(balance, profile),
                    _buildProfileTab(profile),
                    NetworksScreen(
                      key: ValueKey('fav_tab_$_favoritesTabKey'),
                      favoritesOnly: true,
                      onBackToHome: () => setState(() => _currentTab = 0),
                    ),
                  ],
                ),
              ),
            ),
            bottomNavigationBar: _buildBottomNav(),
          );
        },
      ),
    );
  }

  Widget _buildDashboardTab(
      double balance, String firstName, Map<String, dynamic> profile) {
    final uid = AuthService.instance.currentUser?.uid ?? '';
    return RefreshIndicator(
      onRefresh: () async {
        await AuthService.instance.reconcilePendingTransactions();
        if (uid.isNotEmpty) {
          await LocalNetworkService.instance.reconcileOwnerUncreditedSales(uid);
        }
        if (mounted) setState(() {});
      },
      child: ListView(
        physics:
            const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
        children: [
          _homeAnimated(0, _buildHeader(firstName)),
          const SizedBox(height: 14),
          _homeAnimated(1, _buildStackedBalanceCard(balance)),
          const SizedBox(height: 18),
          _homeAnimated(2, _buildPromoBanner()),
          const SizedBox(height: 18),
          _homeAnimated(3, _buildServiceGridTitle()),
          const SizedBox(height: 10),
          _homeAnimated(4, _buildServiceGrid()),
          const SizedBox(height: 22),
          _homeAnimated(5, _buildRecentTransactionsSection()),
        ],
      ),
    );
  }

  Widget _buildServiceGridTitle() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'الخدمات',
          style: StarTheme.font(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            color: const Color(0xFF0F172A),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(String firstName) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _getGreeting(),
              style: StarTheme.font(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: const Color(0xFF0F172A),
              ),
            ),
            Text(
              firstName,
              style: StarTheme.font(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF64748B),
              ),
            ),
          ],
        ),

        StreamBuilder<DocumentSnapshot<Map<String, dynamic>>?>(
          stream: NotificationService.instance.watchPersonalNotifications(
            AuthService.instance.currentUser?.uid ?? '',
          ),
          builder: (context, notifSnap) {
            final unread =
                (notifSnap.data?.data()?['unreadCount'] as num?)?.toInt() ?? 0;

            return InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (ctx) => const NotificationsScreen(),
                  ),
                );
              },
              borderRadius: BorderRadius.circular(22),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.notifications_none_rounded,
                        color: StarTheme.primaryBerry,
                        size: 24,
                      ),
                    ),
                  ),
                  if (unread > 0)
                    Positioned(
                      top: -2,
                      left: -2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE11D48),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                        constraints:
                            const BoxConstraints(minWidth: 18, minHeight: 18),
                        child: Center(
                          child: Text(
                            unread > 99 ? '99+' : '$unread',
                            style: StarTheme.font(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  String _formatHomeBalance(double bal) {
    if (bal <= 0) return '0.00';
    if (bal == bal.roundToDouble()) {
      return bal.toInt().toString();
    }
    return bal.toStringAsFixed(2);
  }

  Widget _buildStackedBalanceCard(double balance) {
    return Center(
      child: SizedBox(
        height: 200,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: -6,
              child: Transform.rotate(
                angle: -0.10,
                child: Container(
                  width: 130,
                  height: 175,
                  decoration: BoxDecoration(
                    color: const Color(0xFF734958).withValues(alpha: 0.28),
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.3),
                    ),
                  ),
                ),
              ),
            ),

            Positioned(
              right: -6,
              child: Transform.rotate(
                angle: 0.10,
                child: Container(
                  width: 130,
                  height: 175,
                  decoration: BoxDecoration(
                    color: const Color(0xFF734958).withValues(alpha: 0.28),
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.3),
                    ),
                  ),
                ),
              ),
            ),

            Container(
              width: double.infinity,
              height: 195,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFFD4145A),
                    Color(0xFFB20443),
                    Color(0xFF7A002C),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFB20443).withValues(alpha: 0.38),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'الرصيد الحالي',
                            style: StarTheme.font(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.white.withValues(alpha: 0.8),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _isBalanceVisible
                                    ? _formatHomeBalance(balance)
                                    : '•••••',
                                style: StarTheme.font(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  letterSpacing: _isBalanceVisible ? 0 : 2,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'ريال يمني',
                                style: StarTheme.font(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white.withValues(alpha: 0.9),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),

                      InkWell(
                        onTap: () => setState(
                            () => _isBalanceVisible = !_isBalanceVisible),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.15),
                            ),
                          ),
                          child: Icon(
                            _isBalanceVisible
                                ? Icons.visibility_rounded
                                : Icons.visibility_off_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),

                  Row(
                    children: [
                      Expanded(
                        child: _buildBalanceActionButton(
                          title: 'المدفوعات',
                          icon: Icons.payments_outlined,
                          onTap: () => _openService(
                              'المدفوعات', Icons.payments_outlined),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildBalanceActionButton(
                          title: 'تسديد رصيد',
                          icon: Icons.phone_android_rounded,
                          onTap: () => _openService(
                              'تسديد رصيد', Icons.phone_android_rounded),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBalanceActionButton({
    required String title,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.22),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              title,
              style: StarTheme.font(
                fontSize: 12,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              icon,
              color: Colors.white,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPromoBanner() {
    return AspectRatio(
      aspectRatio: 2158.0 / 627.0,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: PageView.builder(
            controller: _bannerController,
            itemCount: _bannerImages.length,
            itemBuilder: (context, index) {
              return Image.asset(
                _bannerImages[index],
                fit: BoxFit.contain,
                cacheWidth: 800,
                errorBuilder: (_, __, ___) => Image.asset(
                  'assets/images/banr4.png',
                  fit: BoxFit.contain,
                  cacheWidth: 800,
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildServiceGrid() {
    final List<Map<String, dynamic>> services = [
      {
        'title': 'تسديد رصيد',
        'icon': Icons.phone_android_rounded,
        'asset': 'assets/images/service_rsed.png',
      },
      {
        'title': 'الشبكات',
        'icon': Icons.wifi_rounded,
        'asset': 'assets/images/service_shbkat.png',
      },
      {
        'title': 'المدفوعات',
        'icon': Icons.payments_outlined,
        'asset': 'assets/images/service_mddfwt.png',
      },
      {
        'title': 'تحويل لمشترك',
        'icon': Icons.sync_alt_rounded,
        'asset': 'assets/images/service_tahwel.png',
      },
      {
        'title': 'غذي حسابك',
        'icon': Icons.account_balance_wallet_rounded,
        'asset': 'assets/images/service_tadia.png',
      },
      {
        'title': 'معرض الألعاب',
        'icon': Icons.sports_esports_rounded,
        'asset': 'assets/images/service_alab.png',
      },
      {
        'title': 'المفضلة',
        'icon': Icons.favorite_rounded,
        'asset': 'assets/images/service_mfdaa.png',
      },
      {
        'title': 'سجل العمليات',
        'icon': Icons.receipt_long_rounded,
        'asset': 'assets/images/service_rassed.png',
      },
      {
        'title': 'الدعم الفني',
        'icon': Icons.support_agent_rounded,
        'asset': 'assets/images/service_dam.png',
      },
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: services.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.6,
      ),
      itemBuilder: (context, index) {
        final item = services[index];
        final title = item['title'] as String;
        final icon = item['icon'] as IconData;
        final asset = item['asset'] as String;

        return _ServiceGridItem(
          title: title,
          icon: icon,
          asset: asset,
          onTap: () => _openService(title, icon),
        );
      },
    );
  }

  Widget _buildRecentTransactionsSection() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'آخر العمليات',
              style: StarTheme.font(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: const Color(0xFF0F172A),
              ),
            ),
            InkWell(
              onTap: () => setState(() => _currentTab = 2),
              child: Row(
                children: [
                  Text(
                    'الكل',
                    style: StarTheme.font(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: StarTheme.primaryBlue,
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(
                    Icons.chevron_left_rounded,
                    size: 18,
                    color: StarTheme.primaryBlue,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _buildTransactionFeed(limit: 2),
      ],
    );
  }

  Widget _buildTransactionFeed({int? limit}) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: AuthService.instance.watchTransactions(limit: limit ?? 2),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildEmptyTransactions(
            'تعذر تحميل العمليات من Firebase. تحقق من الاتصال.',
          );
        }
        if (!snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: Center(
              child: CircularProgressIndicator(color: StarTheme.primaryBerry),
            ),
          );
        }

        final transactions = snapshot.data!
            .where((tx) =>
                tx['isWithdrawal'] != true &&
                tx['type'] != 'withdrawal' &&
                !'${tx['transactionType'] ?? tx['t'] ?? ''}'.contains('سحب رصيد'))
            .toList();
        if (transactions.isEmpty) {
          return _buildEmptyTransactions('لا توجد عمليات حتى الآن.');
        }

        final visibleTransactions =
            limit == null ? transactions : transactions.take(limit).toList();
        return Column(
          children: [
            for (var index = 0;
                index < visibleTransactions.length;
                index++) ...[
              RepaintBoundary(
                child: _buildFirestoreTransactionCard(visibleTransactions[index]),
              ),
              if (index < visibleTransactions.length - 1)
                const SizedBox(height: 8),
            ],
          ],
        );
      },
    );
  }

  Widget _buildEmptyTransactions(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.receipt_long_outlined,
            color: StarTheme.textMuted,
            size: 28,
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: StarTheme.font(fontSize: 12, color: StarTheme.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildFirestoreTransactionCard(
    Map<String, dynamic> transaction, {
    String? customerName,
    String? customerPhone,
  }) {
    final type = '${transaction['transactionType'] ?? 'عملية'}';
    final amount = transaction['amount'];
    final amountText = amount is num ? amount.toStringAsFixed(0) : '$amount';
    final isCredit = type.contains('إيداع') ||
        type.contains('تغذية') ||
        transaction['direction'] == 'credit';
    final asset = _getTransactionAsset(type);

    final cat = _detectTxCat(transaction);
    String displayTitle = type;
    if (cat == _TxCat.networkDeposit) {
      displayTitle = 'إيداع رصيد الشبكة';
    } else if (cat == _TxCat.alwadi) {
      displayTitle = 'سداد منظومة الوادي';
    } else if (cat == _TxCat.pubg) {
      displayTitle = 'ببجي موبايل';
    } else if (cat == _TxCat.freefire) {
      displayTitle = 'فري فاير';
    } else if (cat == _TxCat.electricity) {
      displayTitle = 'سداد الكهرباء';
    } else if (cat == _TxCat.water) {
      displayTitle = 'سداد الماء';
    } else if (cat == _TxCat.networks) {
      displayTitle = 'شبكات الانترنت';
    } else if (cat == _TxCat.transferTo) {
      displayTitle = 'تحويل لمشترك';
    } else if (cat == _TxCat.deposit) {
      displayTitle = 'تغذية الحساب';
    } else if (cat == _TxCat.telecom) {
      final op = '${transaction['operatorName'] ?? transaction['operationType'] ?? transaction['serviceName'] ?? transaction['op'] ?? ''}'.trim();
      final notes = '${transaction['notes'] ?? transaction['note'] ?? ''}'.trim();
      final specificSearch = '$op $notes ${transaction['itemType'] ?? ''} ${transaction['category'] ?? ''} ${transaction['cat'] ?? ''} ${transaction['service'] ?? ''}'.toLowerCase();
      final textSearch = '$type $op ${transaction['network'] ?? ''} ${transaction['net'] ?? ''} $notes'.toLowerCase();

      if (textSearch.contains('يمن موبايل') || textSearch.contains('موبايل') || textSearch.contains('yemen')) {
        displayTitle = 'يمن موبايل';
      } else if (textSearch.contains('سبأفون') || textSearch.contains('سبافون') || textSearch.contains('sabafon')) {
        displayTitle = 'سبأفون';
      } else if (textSearch.contains('يو') || textSearch.contains('you')) {
        displayTitle = 'يو';
      } else if (textSearch.contains('واي') || textSearch.contains('why') || textSearch.contains('way')) {
        displayTitle = 'واي';
      } else if (textSearch.contains('فورجي') || textSearch.contains('4g') || textSearch.contains('yem4g')) {
        displayTitle = 'يمن فورجي';
      } else if (textSearch.contains('عدن') || textSearch.contains('aden')) {
        displayTitle = 'عدن نت';
      } else if (specificSearch.contains('انترنت') || specificSearch.contains('adsl') || specificSearch.contains('أرضي') || specificSearch.contains('ارضي') || specificSearch.contains('يمن نت')) {
        displayTitle = 'الإنترنت الأرضي';
      } else if (specificSearch.contains('هاتف') || specificSearch.contains('ثابت') || specificSearch.contains('line')) {
        displayTitle = 'الهاتف الثابت';
      } else if (textSearch.contains('انترنت') || textSearch.contains('adsl')) {
        displayTitle = 'الإنترنت الأرضي';
      } else if (textSearch.contains('هاتف') || textSearch.contains('ثابت')) {
        displayTitle = 'الهاتف الثابت';
      } else {
        displayTitle = '${transaction['operatorName'] ?? transaction['serviceName'] ?? transaction['network'] ?? 'اتصالات'}'.trim();
      }
    }

    final dayAndMonth = _formatArabicDayAndMonth(transaction);

    return _buildTransactionCard(
      title: displayTitle,
      dayAndMonth: dayAndMonth,
      amount: '${isCredit ? '+' : '-'}$amountText ر.ي',
      icon: _transactionIcon(type),
      asset: asset,
      isCredit: isCredit,
      onTap: () => _showTransactionDetails(
        transaction,
        customerName: customerName,
        customerPhone: customerPhone,
      ),
    );
  }

  String _getTransactionAsset(String type) {
    final t = type.toLowerCase();
    if (t.contains('غذي') ||
        t.contains('تغذية') ||
        t.contains('إيداع') ||
        t.contains('ايداع') ||
        t.contains('محفظ') ||
        t.contains('شحن حساب')) {
      return 'assets/images/service_tadia.png';
    }
    if (t.contains('رصيد') ||
        t.contains('سداد') ||
        t.contains('موبايل') ||
        t.contains('سبأفون') ||
        t.contains('يو') ||
        t.contains('واي') ||
        t.contains('باقة')) {
      return 'assets/images/service_rsed.png';
    }
    if (t.contains('شبك') || t.contains('كرت') || t.contains('وايرلس')) {
      return 'assets/images/service_shbkat.png';
    }
    if (t.contains('مدفوع') ||
        t.contains('مياه') ||
        t.contains('كهرباء') ||
        t.contains('هاتف') ||
        t.contains('نت') ||
        t.contains('فاتورة')) {
      return 'assets/images/service_mddfwt.png';
    }
    if (t.contains('تحويل') || t.contains('مشترك')) {
      return 'assets/images/service_tahwel.png';
    }
    if (t.contains('لعب') ||
        t.contains('ألعاب') ||
        t.contains('العاب') ||
        t.contains('ببجي') ||
        t.contains('فري فاير')) {
      return 'assets/images/service_alab.png';
    }
    return 'assets/images/service_rassed.png';
  }

  String _formatArabicDayAndMonth(Map<String, dynamic> transaction) {
    final value = transaction['transactionDate'] ??
        transaction['timestamp'] ??
        transaction['createdAt'] ??
        transaction['date'];
    DateTime? date;
    if (value is Timestamp) {
      date = value.toDate();
    } else if (value is DateTime) {
      date = value;
    } else if (value is String) {
      date = DateTime.tryParse(value);
      if (date == null) {
        final match = RegExp(r'seconds=(\d+)').firstMatch(value);
        if (match != null) {
          final secs = int.tryParse(match.group(1)!);
          if (secs != null) {
            date = DateTime.fromMillisecondsSinceEpoch(secs * 1000);
          }
        }
      }
    } else if (value is num) {
      final n = value.toInt();
      date = n < 10000000000
          ? DateTime.fromMillisecondsSinceEpoch(n * 1000)
          : DateTime.fromMillisecondsSinceEpoch(n);
    }
    date ??= DateTime.now();

    const months = [
      'يناير',
      'فبراير',
      'مارس',
      'أبريل',
      'مايو',
      'يونيو',
      'يوليو',
      'أغسطس',
      'سبتمبر',
      'أكتوبر',
      'نوفمبر',
      'ديسمبر'
    ];
    final monthName = months[date.month - 1];
    return '${date.day} $monthName';
  }

  IconData _transactionIcon(String type) {
    if (type.contains('شبكة') || type.contains('كرت')) {
      return Icons.wifi_rounded;
    }
    if (type.contains('مياه')) return Icons.water_drop_rounded;
    if (type.contains('كهرباء')) return Icons.bolt_rounded;
    if (type.contains('إيداع') || type.contains('تغذية')) {
      return Icons.account_balance_wallet_rounded;
    }
    return Icons.receipt_long_rounded;
  }

  Widget _buildTransactionCard({
    required String title,
    required String dayAndMonth,
    required String amount,
    required IconData icon,
    required String asset,
    bool isCredit = false,
    VoidCallback? onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFE2E8F0).withValues(alpha: 0.8),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: (isCredit
                    ? const Color(0xFF16A34A)
                    : StarTheme.primaryBerry)
                .withValues(alpha: 0.035),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFBFBFA), // White / soft beige (أبيض بيج)
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: const Color(0xFFE7E5E4), // Soft warm beige border
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Image.asset(
                      asset,
                      width: 28,
                      height: 28,
                      cacheWidth: 70,
                      cacheHeight: 70,
                      errorBuilder: (_, __, ___) => Icon(
                        icon,
                        size: 24,
                        color: StarTheme.primaryBerry,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: StarTheme.font(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        dayAndMonth,
                        style: StarTheme.font(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 10),

                Text(
                  amount,
                  style: StarTheme.font(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: isCredit
                        ? const Color(0xFF16A34A)
                        : const Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showTransactionDetails(
    Map<String, dynamic> transaction, {
    String? customerName,
    String? customerPhone,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x99000000),
      builder: (_) => _TransactionDetailSheet(
        transaction: transaction,
        customerName: customerName,
        customerPhone: customerPhone,
      ),
    );
  }

  Widget _buildBottomNav() {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    const double barHeight = 66.0;
    const double totalHeight = 84.0;

    return SizedBox(
      height: totalHeight + bottomInset,
      child: Stack(
        alignment: Alignment.bottomCenter,
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: barHeight + bottomInset,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(28),
                  topRight: Radius.circular(28),
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF52001D).withValues(alpha: 0.08),
                    blurRadius: 24,
                    offset: const Offset(0, -6),
                  ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 8,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: bottomInset > 0 ? bottomInset - 4 : 0,
                  left: 6,
                  right: 6,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildNavItem(
                      index: 0,
                      label: 'الرئيسية',
                      icon: Icons.home_outlined,
                      activeIcon: Icons.home_rounded,
                    ),
                    _buildNavItem(
                      index: 1,
                      label: 'الدعم',
                      icon: Icons.headset_mic_outlined,
                      activeIcon: Icons.headset_mic_rounded,
                    ),
                    const SizedBox(width: 58), // Space reserved for center raised heart button
                    _buildNavItem(
                      index: 2,
                      label: 'العمليات',
                      icon: Icons.receipt_long_outlined,
                      activeIcon: Icons.receipt_long_rounded,
                    ),
                    _buildNavItem(
                      index: 3,
                      label: 'حسابي',
                      icon: Icons.person_outline_rounded,
                      activeIcon: Icons.person_rounded,
                    ),
                  ],
                ),
              ),
            ),
          ),

          Positioned(
            top: 2,
            child: _CenterHeartNavButton(
              isSelected: _currentTab == 4,
              onTap: () {
                NetworksScreen.favoritesUpdateNotifier.value++;
                setState(() {
                  _favoritesTabKey++;
                  _currentTab = 4;
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required String label,
    required IconData icon,
    required IconData activeIcon,
  }) {
    final isSelected = _currentTab == index;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _currentTab = index),
      child: SizedBox(
        width: 62,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedSlide(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              offset: isSelected ? const Offset(0, -0.08) : Offset.zero,
              child: AnimatedScale(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                scale: isSelected ? 1.12 : 1.0,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  transitionBuilder: (child, animation) {
                    return ScaleTransition(
                      scale: animation,
                      child: child,
                    );
                  },
                  child: Icon(
                    isSelected ? activeIcon : icon,
                    key: ValueKey('${isSelected}_$index'),
                    color: isSelected
                        ? StarTheme.primaryBerry
                        : const Color(0xFF94A3B8),
                    size: 24,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 2),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              style: StarTheme.font(
                fontSize: isSelected ? 10.5 : 10,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected
                    ? StarTheme.primaryBerry
                    : const Color(0xFF94A3B8),
              ),
              child: Text(label),
            ),
            const SizedBox(height: 3),
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeInOut,
              width: isSelected ? 18.0 : 0.0,
              height: 3.0,
              decoration: BoxDecoration(
                color: isSelected ? StarTheme.primaryBerry : Colors.transparent,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSupportTab() {
    return TechnicalSupportScreen(
      showBackButton: false,
      onBackToHome: () => setState(() => _currentTab = 0),
    );
  }

  Widget _buildTransactionsTab(double balance, Map<String, dynamic> profile,
      {bool isPushed = false}) {
    final customerName =
        (profile['fullName'] ?? profile['name'] ?? profile['firstName'] ?? 'مستخدم').toString();
    final customerPhone =
        (profile['phone'] ?? profile['phoneNumber'] ?? '').toString();

    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: AuthService.instance.watchTransactions(limit: _txLimit),
      builder: (context, snapshot) {
        final allTransactions = snapshot.data ?? [];
        final filteredList = _filterTransactions(
          allTransactions,
          _txCategoryFilter,
          _txDateRange,
        );

        return NotificationListener<ScrollNotification>(
          onNotification: (scrollInfo) {
            if (scrollInfo.metrics.pixels >=
                    scrollInfo.metrics.maxScrollExtent - 200 &&
                allTransactions.length >= _txLimit &&
                !_isLoadingMoreTx) {
              _isLoadingMoreTx = true;
              setState(() {
                _txLimit += 10;
              });
              Future.delayed(const Duration(milliseconds: 600), () {
                _isLoadingMoreTx = false;
              });
            }
            return false;
          },
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(16, 12, 16, isPushed ? 30 : 100),
            children: [
              if (!isPushed)
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 8),
                  child: Center(
                    child: Text(
                      'سجل العمليات',
                      style: StarTheme.font(
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        color: StarTheme.textDark,
                      ),
                    ),
                  ),
                ),

              Container(
                margin: const EdgeInsets.only(top: 4, bottom: 12),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: StarTheme.primaryBerry.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.description_outlined,
                            color: StarTheme.primaryBerry,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'كشف الحساب',
                          style: StarTheme.font(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                      ],
                    ),
                    FilledButton.icon(
                      onPressed: () => _showExportStatementDialog(
                        allTransactions: allTransactions,
                        profile: profile,
                        currentBalance: balance,
                      ),
                      icon: const Icon(Icons.picture_as_pdf_rounded, size: 16),
                      label: Text(
                        'كشف PDF',
                        style: StarTheme.font(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: StarTheme.primaryBerry,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.calendar_month_rounded,
                          size: 20,
                          color: StarTheme.primaryBerry,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _txDateRange == null
                              ? 'كل الفترات'
                              : 'من ${_txDateRange!.start.day}/${_txDateRange!.start.month} إلى ${_txDateRange!.end.day}/${_txDateRange!.end.month}',
                          style: StarTheme.font(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        if (_txDateRange != null) ...[
                          InkWell(
                            onTap: () => setState(() => _txDateRange = null),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'إلغاء',
                                style: StarTheme.font(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF64748B),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        InkWell(
                          onTap: _showDateFilterSheet,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color:
                                  StarTheme.primaryBerry.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'تغيير الفترة',
                              style: StarTheme.font(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: StarTheme.primaryBerry,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: [
                    for (final cat in const [
                      'الكل',
                      'السداد',
                      'الشبكات',
                      'المدفوعات',
                      'الإيداعات',
                      'الألعاب',
                      'التحويلات',
                    ]) ...[
                      _buildCategoryFilterChip(cat),
                      const SizedBox(width: 6),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 14),

              if (snapshot.connectionState == ConnectionState.waiting && allTransactions.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(
                    child:
                        CircularProgressIndicator(color: StarTheme.primaryBerry),
                  ),
                )
              else if (filteredList.isEmpty)
                _buildEmptyTransactions(
                  'لا توجد عمليات تطابق معايير التصفية المحددة.',
                )
              else ...[
                Column(
                  children: [
                    for (var index = 0; index < filteredList.length; index++) ...[
                      RepaintBoundary(
                        child: _buildFirestoreTransactionCard(
                          filteredList[index],
                          customerName: customerName,
                          customerPhone: customerPhone,
                        ),
                      ),
                      if (index < filteredList.length - 1)
                        const SizedBox(height: 8),
                    ],
                  ],
                ),
                if (allTransactions.length >= _txLimit)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    child: Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: StarTheme.primaryBerry,
                        ),
                      ),
                    ),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildCategoryFilterChip(String title) {
    final isSelected = _txCategoryFilter == title;
    return InkWell(
      onTap: () => setState(() => _txCategoryFilter = title),
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? StarTheme.primaryBerry : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? StarTheme.primaryBerry
                : const Color(0xFFCBD5E1),
            width: 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: StarTheme.primaryBerry.withValues(alpha: 0.2),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          title,
          style: StarTheme.font(
            fontSize: 11.5,
            fontWeight: isSelected ? FontWeight.w900 : FontWeight.w700,
            color: isSelected ? Colors.white : const Color(0xFF475569),
          ),
        ),
      ),
    );
  }

  List<Map<String, dynamic>> _filterTransactions(
    List<Map<String, dynamic>> list,
    String category,
    DateTimeRange? dateRange,
  ) {
    return list.where((tx) {
      if (tx['isWithdrawal'] == true ||
          tx['type'] == 'withdrawal' ||
          '${tx['transactionType'] ?? tx['t'] ?? ''}'.contains('سحب رصيد')) {
        return false;
      }

      final type = '${tx['transactionType'] ?? tx['t'] ?? ''}'.toLowerCase();
      final direction = '${tx['direction'] ?? ''}'.toLowerCase();

      bool matchesCategory = true;
      switch (category) {
        case 'السداد':
          matchesCategory = type.contains('سداد') ||
              type.contains('رصيد') ||
              type.contains('باقة') ||
              type.contains('موبايل') ||
              type.contains('سبأفون') ||
              type.contains('يو') ||
              type.contains('واي') ||
              type.contains('اتصال');
          break;
        case 'الشبكات':
          matchesCategory = type.contains('شبك') ||
              type.contains('كرت') ||
              type.contains('وايرلس');
          break;
        case 'المدفوعات':
          matchesCategory = type.contains('مدفوع') ||
              type.contains('مياه') ||
              type.contains('كهرباء') ||
              type.contains('هاتف') ||
              type.contains('نت') ||
              type.contains('فاتورة');
          break;
        case 'الإيداعات':
          matchesCategory = type.contains('إيداع') ||
              type.contains('ايداع') ||
              type.contains('تغذية') ||
              direction == 'credit';
          break;
        case 'الألعاب':
          matchesCategory = type.contains('لعب') ||
              type.contains('ألعاب') ||
              type.contains('العاب') ||
              type.contains('شحن لعبة');
          break;
        case 'التحويلات':
          matchesCategory = type.contains('تحويل') ||
              type.contains('مشترك');
          break;
        case 'الكل':
        default:
          matchesCategory = true;
      }

      if (!matchesCategory) return false;

      if (dateRange != null) {
        final value =
            tx['transactionDate'] ?? tx['timestamp'] ?? tx['createdAt'];
        DateTime? dt;
        if (value is Timestamp) {
          dt = value.toDate();
        } else if (value is DateTime) {
          dt = value;
        } else if (value != null) {
          dt = DateTime.tryParse(value.toString());
        }
        if (dt != null) {
          final start = DateTime(
              dateRange.start.year, dateRange.start.month, dateRange.start.day);
          final end = DateTime(dateRange.end.year, dateRange.end.month,
              dateRange.end.day, 23, 59, 59);
          if (dt.isBefore(start) || dt.isAfter(end)) {
            return false;
          }
        }
      }

      return true;
    }).toList();
  }

  void _showDateFilterSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'تحديد فترة عرض العمليات',
                  style: StarTheme.font(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'اختر الفترة الزمنية التي تريد تصفية العمليات وسجل الحساب بناءً عليها:',
                  style: StarTheme.font(
                    fontSize: 12,
                    color: const Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 16),
                for (final item in [
                  ('كل الفترات', 'عرض كافة العمليات المسجلة'),
                  ('اليوم', 'العمليات المنفذة اليوم فقط'),
                  ('اخر 7 ايام', 'العمليات المنفذة خلال آخر 7 أيام'),
                  ('هذا الشهر', 'العمليات المنفذة خلال الشهر الحالي'),
                  ('تحديد فترة مخصصة', 'اختيار نطاق تاريخ محدد من وإلى'),
                ]) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      onTap: () async {
                        Navigator.of(ctx).pop();
                        if (item.$1 == 'تحديد فترة مخصصة') {
                          final range = await showDateRangePicker(
                            context: context,
                            firstDate: DateTime(2023),
                            lastDate: DateTime(2030),
                            initialDateRange: _txDateRange,
                            locale: const Locale('ar'),
                            builder: (context, child) {
                              return Theme(
                                data: Theme.of(context).copyWith(
                                  colorScheme: const ColorScheme.light(
                                    primary: StarTheme.primaryBerry,
                                    onPrimary: Colors.white,
                                    surface: Colors.white,
                                    onSurface: Color(0xFF0F172A),
                                  ),
                                ),
                                child: child!,
                              );
                            },
                          );
                          if (range != null) {
                            setState(() {
                              _txDateRange = range;
                            });
                          }
                        } else {
                          setState(() {
                            final now = DateTime.now();
                            switch (item.$1) {
                              case 'اليوم':
                                _txDateRange = DateTimeRange(
                                  start: DateTime(now.year, now.month, now.day),
                                  end: DateTime(now.year, now.month, now.day, 23, 59, 59),
                                );
                                break;
                              case 'اخر 7 ايام':
                                _txDateRange = DateTimeRange(
                                  start: now.subtract(const Duration(days: 7)),
                                  end: now,
                                );
                                break;
                              case 'هذا الشهر':
                                _txDateRange = DateTimeRange(
                                  start: DateTime(now.year, now.month, 1),
                                  end: now,
                                );
                                break;
                              case 'كل الفترات':
                              default:
                                _txDateRange = null;
                                break;
                            }
                          });
                        }
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: const Color(0xFFE2E8F0),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: StarTheme.primaryBerry.withValues(alpha: 0.08),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.calendar_today_rounded,
                                size: 18,
                                color: StarTheme.primaryBerry,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.$1,
                                    style: StarTheme.font(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFF0F172A),
                                    ),
                                  ),
                                  Text(
                                    item.$2,
                                    style: StarTheme.font(
                                      fontSize: 11,
                                      color: const Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 14,
                              color: Color(0xFF94A3B8),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  void _showExportStatementDialog({
    required List<Map<String, dynamic>> allTransactions,
    required Map<String, dynamic> profile,
    required double currentBalance,
  }) {
    final customerName =
        (profile['fullName'] ?? profile['name'] ?? profile['firstName'] ?? 'مستخدم').toString();
    final customerPhone =
        (profile['phone'] ?? profile['phoneNumber'] ?? '').toString();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        String selectedPeriod = 'كل الفترات';
        DateTime? customStart;
        DateTime? customEnd;
        bool isExporting = false;

        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius:
                      BorderRadius.vertical(top: Radius.circular(28)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFCBD5E1),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'تحديد فترة كشف الحساب',
                      style: StarTheme.font(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'اختر الفترة الزمنية لإصدار وتصدير كشف الحساب بصيغة PDF الرسمية:',
                      style: StarTheme.font(
                        fontSize: 12,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 16),
                    for (final p in [
                      'كل الفترات',
                      'اليوم',
                      'اخر 7 ايام',
                      'هذا الشهر',
                      'تحديد فترة مخصصة',
                    ]) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: InkWell(
                          onTap: () async {
                            if (p == 'تحديد فترة مخصصة') {
                              final picked = await showDateRangePicker(
                                context: ctx,
                                firstDate: DateTime(2023),
                                lastDate: DateTime(2030),
                                locale: const Locale('ar'),
                              );
                              if (picked != null) {
                                setModalState(() {
                                  selectedPeriod = p;
                                  customStart = picked.start;
                                  customEnd = picked.end;
                                });
                              }
                            } else {
                              setModalState(() => selectedPeriod = p);
                            }
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 11),
                            decoration: BoxDecoration(
                              color: selectedPeriod == p
                                  ? StarTheme.primaryBerry
                                      .withValues(alpha: 0.08)
                                  : const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: selectedPeriod == p
                                  ? StarTheme.primaryBerry
                                  : const Color(0xFFE2E8F0),
                                width: 1.2,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  selectedPeriod == p
                                      ? Icons.radio_button_checked_rounded
                                      : Icons.radio_button_off_rounded,
                                  color: selectedPeriod == p
                                      ? StarTheme.primaryBerry
                                      : const Color(0xFF94A3B8),
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  p,
                                  style: StarTheme.font(
                                    fontSize: 13.5,
                                    fontWeight: selectedPeriod == p
                                        ? FontWeight.w900
                                        : FontWeight.w700,
                                    color: selectedPeriod == p
                                        ? StarTheme.primaryBerry
                                        : const Color(0xFF1E293B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                    if (selectedPeriod == 'تحديد فترة مخصصة' &&
                        customStart != null &&
                        customEnd != null) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          'الفترة المحددة: ${customStart!.day}/${customStart!.month}/${customStart!.year} إلى ${customEnd!.day}/${customEnd!.month}/${customEnd!.year}',
                          style: StarTheme.font(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: StarTheme.primaryBerry,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: isExporting
                                ? null
                                : () async {
                                    setModalState(() => isExporting = true);
                                    try {
                                      final (fromDate, toDate) =
                                          _resolveDates(selectedPeriod, customStart, customEnd);
                                      final fullList = await AuthService.instance.fetchAllUserTransactions();
                                      final subset = _filterForStatement(
                                          fullList, fromDate, toDate);

                                      if (ctx.mounted) Navigator.of(ctx).pop();
                                      await StarReceiptService.instance.printStatement(
                                        transactions: subset,
                                        fromDate: fromDate,
                                        toDate: toDate,
                                        customerName: customerName,
                                        customerPhone: customerPhone,
                                        currentBalance: currentBalance,
                                      );
                                    } catch (_) {
                                      if (ctx.mounted) setModalState(() => isExporting = false);
                                    }
                                  },
                            icon: isExporting
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.print_rounded, size: 18),
                            label: Text(
                              'طباعة',
                              style: StarTheme.font(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: StarTheme.primaryBerry,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: isExporting
                                ? null
                                : () async {
                                    setModalState(() => isExporting = true);
                                    try {
                                      final (fromDate, toDate) =
                                          _resolveDates(selectedPeriod, customStart, customEnd);
                                      final fullList = await AuthService.instance.fetchAllUserTransactions();
                                      final subset = _filterForStatement(
                                          fullList, fromDate, toDate);

                                      if (ctx.mounted) Navigator.of(ctx).pop();
                                      await StarReceiptService.instance.shareStatement(
                                        transactions: subset,
                                        fromDate: fromDate,
                                        toDate: toDate,
                                        customerName: customerName,
                                        customerPhone: customerPhone,
                                        currentBalance: currentBalance,
                                      );
                                    } catch (_) {
                                      if (ctx.mounted) setModalState(() => isExporting = false);
                                    }
                                  },
                            icon: isExporting
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: StarTheme.primaryBerry,
                                    ),
                                  )
                                : const Icon(Icons.share_rounded, size: 18),
                            label: Text(
                              'مشاركة PDF',
                              style: StarTheme.font(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: StarTheme.primaryBerry,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(
                                  color: StarTheme.primaryBerry),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  (DateTime?, DateTime?) _resolveDates(
    String period,
    DateTime? customStart,
    DateTime? customEnd,
  ) {
    final now = DateTime.now();
    switch (period) {
      case 'اليوم':
        final today = DateTime(now.year, now.month, now.day);
        return (today, now);
      case 'اخر 7 ايام':
      case 'آخر 7 أيام':
        return (now.subtract(const Duration(days: 7)), now);
      case 'هذا الشهر':
        final monthStart = DateTime(now.year, now.month, 1);
        return (monthStart, now);
      case 'تحديد فترة مخصصة':
      case 'تحديد فترة مخصصة...':
        return (customStart, customEnd);
      case 'كل الفترات':
      case 'كل العمليات':
      default:
        return (null, null);
    }
  }

  List<Map<String, dynamic>> _filterForStatement(
    List<Map<String, dynamic>> list,
    DateTime? from,
    DateTime? to,
  ) {
    if (from == null || to == null) return list;
    return list.where((tx) {
      final value = tx['transactionDate'] ?? tx['timestamp'] ?? tx['createdAt'];
      DateTime? dt;
      if (value is Timestamp) {
        dt = value.toDate();
      } else if (value is DateTime) {
        dt = value;
      } else if (value != null) {
        dt = DateTime.tryParse(value.toString());
      }
      if (dt == null) return false;
      final start = DateTime(from.year, from.month, from.day);
      final end = DateTime(to.year, to.month, to.day, 23, 59, 59);
      return !dt.isBefore(start) && !dt.isAfter(end);
    }).toList();
  }

  Widget _buildProfileTab(Map<String, dynamic> profile) {
    return StarAccountScreen(profile: profile);
  }

}

class _ServiceGridItem extends StatefulWidget {
  final String title;
  final IconData icon;
  final String asset;
  final VoidCallback onTap;

  const _ServiceGridItem({
    required this.title,
    required this.icon,
    required this.asset,
    required this.onTap,
  });

  @override
  State<_ServiceGridItem> createState() => _ServiceGridItemState();
}

class _ServiceGridItemState extends State<_ServiceGridItem> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.93 : 1.0,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFFE2E8F0),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(
                widget.asset,
                width: 32,
                height: 32,
                cacheWidth: 80,
                cacheHeight: 80,
                errorBuilder: (_, __, ___) => Icon(
                  widget.icon,
                  size: 28,
                  color: StarTheme.primaryBlue,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                widget.title,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: StarTheme.font(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF1E293B),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CenterHeartNavButton extends StatefulWidget {
  final VoidCallback onTap;
  final bool isSelected;

  const _CenterHeartNavButton({required this.onTap, this.isSelected = false});

  @override
  State<_CenterHeartNavButton> createState() => _CenterHeartNavButtonState();
}

class _CenterHeartNavButtonState extends State<_CenterHeartNavButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedScale(
        scale: _isPressed ? 0.90 : (widget.isSelected ? 1.05 : 1.0),
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            color: const Color(0xFF2C2C2E),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: widget.isSelected ? 0.25 : 0.15),
                blurRadius: widget.isSelected ? 8 : 4,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: const Center(
            child: Icon(
              Icons.favorite_rounded,
              color: Colors.white,
              size: 34,
            ),
          ),
        ),
      ),
    );
  }
}

String _format8DigitOperationId(Map<String, dynamic> transaction) {
  final raw =
      '${transaction['transactionId'] ?? transaction['id'] ?? transaction['operationId'] ?? ''}'
          .trim();
  final digits = raw.replaceAll(RegExp(r'\D'), '');
  if (digits.length >= 8) {
    return digits.substring(0, 8);
  }

  final seed = raw.isNotEmpty
      ? raw
      : '${transaction['createdAt']}_${transaction['amount']}_${transaction['timestamp']}';
  final hash = seed.hashCode.abs();
  final num8 = 10000000 + (hash % 90000000);
  return num8.toString();
}

String _getReadinessStatus(Map<String, dynamic> transaction) {
  final raw =
      '${transaction['readiness'] ?? transaction['status'] ?? transaction['s'] ?? transaction['state'] ?? ''}'
          .toLowerCase()
          .trim();

  if (raw.contains('fail') ||
      raw.contains('غير جاهز') ||
      raw.contains('فشل') ||
      raw.contains('مرفوض') ||
      raw.contains('ملغ') ||
      raw.contains('cancel') ||
      raw.contains('reject') ||
      raw.contains('خطأ')) {
    return 'غير جاهز';
  }

  if (raw.contains('pend') ||
      raw.contains('انتظار') ||
      raw.contains('معلق') ||
      raw.contains('wait') ||
      raw.contains('process')) {
    return 'قيد الانتظار';
  }

  return 'جاهز';
}

String _tafqeet(num value) {
  final int number = value.round();
  if (number == 0) return 'صفر ريال يمني';
  if (number < 0) return 'سالب ${_tafqeet(-number)}';

  String convertHundreds(int n) {
    final ones = ['', 'واحد', 'اثنان', 'ثلاثة', 'أربعة', 'خمسة', 'ستة', 'سبعة', 'ثمانية', 'تسعة'];
    final teens = [
      'عشرة',
      'أحد عشر',
      'اثنا عشر',
      'ثلاثة عشر',
      'أربعة عشر',
      'خمسة عشر',
      'ستة عشر',
      'سبعة عشر',
      'ثمانية عشر',
      'تسعة عشر'
    ];
    final tens = ['', '', 'عشرون', 'ثلاثون', 'أربعون', 'خمسون', 'ستون', 'سبعون', 'ثمانون', 'تسعون'];
    final hundreds = ['', 'مائة', 'مائتان', 'ثلاثمائة', 'أربعمائة', 'خمسمائة', 'ستمائة', 'سبعمائة', 'ثمانمائة', 'تسعمائة'];

    final h = n ~/ 100;
    final rem = n % 100;
    final parts = <String>[];

    if (h > 0) {
      parts.add(hundreds[h]);
    }

    if (rem > 0) {
      if (rem < 10) {
        parts.add(ones[rem]);
      } else if (rem < 20) {
        parts.add(teens[rem - 10]);
      } else {
        final o = rem % 10;
        final t = rem ~/ 10;
        if (o > 0) {
          parts.add('${ones[o]} و${tens[t]}');
        } else {
          parts.add(tens[t]);
        }
      }
    }

    return parts.join(' و');
  }

  String convert(int n) {
    if (n == 0) return '';
    if (n >= 1000000) {
      final millions = n ~/ 1000000;
      final rem = n % 1000000;
      String mStr;
      if (millions == 1) {
        mStr = 'مليون';
      } else if (millions == 2) {
        mStr = 'مليونان';
      } else if (millions >= 3 && millions <= 10) {
        mStr = '${convertHundreds(millions)} ملايين';
      } else {
        mStr = '${convert(millions)} مليون';
      }
      if (rem > 0) {
        return '$mStr و${convert(rem)}';
      }
      return mStr;
    }

    if (n >= 1000) {
      final thousands = n ~/ 1000;
      final rem = n % 1000;
      String thStr;
      if (thousands == 1) {
        thStr = 'ألف';
      } else if (thousands == 2) {
        thStr = 'ألفان';
      } else if (thousands >= 3 && thousands <= 10) {
        thStr = '${convertHundreds(thousands)} آلاف';
      } else {
        thStr = '${convert(thousands)} ألف';
      }
      if (rem > 0) {
        return '$thStr و${convert(rem)}';
      }
      return thStr;
    }

    return convertHundreds(n);
  }

  return '${convert(number)} ريال يمني';
}

enum _TxCat {
  telecom,
  networks,
  alwadi,
  electricity,
  water,
  transferTo,
  pubg,
  freefire,
  deposit,
  networkDeposit,
  general,
}

_TxCat _detectTxCat(Map<String, dynamic> tx) {
  final raw = '${tx['transactionType'] ?? tx['t'] ?? ''}'.toLowerCase();
  final op = '${tx['operationType'] ?? tx['operatorName'] ?? tx['serviceName'] ?? tx['service'] ?? tx['network'] ?? ''}'.toLowerCase();
  final cat = '${tx['categoryName'] ?? tx['itemType'] ?? tx['category'] ?? ''}'.toLowerCase();
  final notes = '${tx['notes'] ?? tx['note'] ?? ''}'.toLowerCase();

  if (raw.contains('إيداع رصيد الشبكة') ||
      raw.contains('ايداع رصيد الشبكة') ||
      tx['type'] == 'network_deposit') {
    return _TxCat.networkDeposit;
  }

  if (raw.contains('فري فاير') || op.contains('فري فاير') || op.contains('freefire') || cat.contains('فري فاير') || cat.contains('freefire') || notes.contains('فري فاير')) {
    return _TxCat.freefire;
  }
  if (raw.contains('ببجي') || op.contains('ببجي') || op.contains('pubg') || cat.contains('ببجي') || cat.contains('شدات') || cat.contains('pubg') || notes.contains('ببجي')) {
    return _TxCat.pubg;
  }

  if (raw.contains('إيداع') || raw.contains('ايداع') || raw.contains('تغذية') || raw.contains('استلام') || tx['direction'] == 'credit' || raw.contains('deposit')) {
    return _TxCat.deposit;
  }

  if (raw.contains('تحويل لمشترك') || raw.contains('تحويل إلى') || raw.contains('تحويل رصيد') || op.contains('تحويل لمشترك')) {
    return _TxCat.transferTo;
  }

  final isTelecom = raw.contains('موبايل') ||
      raw.contains('سبأفون') ||
      raw.contains('سبافون') ||
      raw.contains('يو') ||
      raw.contains('واي') ||
      raw.contains('فورجي') ||
      raw.contains('عدن') ||
      raw.contains('هاتف') ||
      raw.contains('ثابت') ||
      raw.contains('أرضي') ||
      raw.contains('adsl') ||
      raw.contains('رصيد') ||
      raw.contains('باقة') ||
      raw == 'سداد فاتورة' ||
      raw.startsWith('تسديد ') ||
      op.contains('موبايل') ||
      op.contains('سبأفون') ||
      op.contains('سبافون') ||
      op.contains('يو') ||
      op.contains('واي') ||
      op.contains('فورجي') ||
      op.contains('عدن') ||
      op.contains('هاتف') ||
      op.contains('ثابت') ||
      op.contains('أرضي') ||
      op.contains('adsl') ||
      op.contains('اتصال') ||
      notes.contains('موبايل') ||
      notes.contains('سبأفون') ||
      notes.contains('سبافون') ||
      notes.contains('واي') ||
      notes.contains('يو') ||
      notes.contains('تسديد');

  if (isTelecom) {
    return _TxCat.telecom;
  }

  if (raw.contains('كهرباء') || op.contains('كهرباء') || cat.contains('كهرباء') || notes.contains('كهرباء')) {
    return _TxCat.electricity;
  }
  if (raw.contains('ماء') || raw.contains('مياه') || op.contains('ماء') || op.contains('مياه') || cat.contains('ماء') || cat.contains('مياه') || notes.contains('مياه')) {
    return _TxCat.water;
  }

  final isAlwadi = (raw.contains('منظومة') || (raw.contains('سداد') && raw.contains('الوادي')) || op.contains('منظومة') || cat.contains('منظومة')) &&
      !raw.contains('شراء كرت') &&
      !raw.contains('شبك');
  if (isAlwadi) {
    return _TxCat.alwadi;
  }

  if (raw.contains('شراء كرت') || raw.contains('شبك') || raw.contains('كرت') || op.contains('شبك') || op.contains('وايرلس')) {
    return _TxCat.networks;
  }

  return _TxCat.general;
}

String _extractNotes(Map<String, dynamic> transaction, String readiness) {
  final status = '${transaction['status'] ?? ''}'.toLowerCase();
  if (readiness == 'جاهز' || status == 'completed' || status == 'success') {
    return 'تم تسديد المبلغ بنجاح !';
  }

  final failReason =
      '${transaction['failReason'] ?? transaction['fail_reason'] ?? transaction['failureReason'] ?? ''}'
          .trim();
  if (readiness == 'غير جاهز' && failReason.isNotEmpty) {
    return failReason;
  }

  final provMsg =
      '${transaction['providerMsg'] ?? transaction['provider_msg'] ?? ''}'
          .trim();
  if (provMsg.isNotEmpty) {
    return provMsg;
  }

  final rawNote =
      '${transaction['notes'] ?? transaction['note'] ?? transaction['message'] ?? transaction['msg'] ?? transaction['reason'] ?? ''}'
          .trim();

  if (readiness == 'غير جاهز') {
    if (failReason.isNotEmpty) return failReason;
    if (rawNote.isNotEmpty && !rawNote.startsWith('تسديد ')) return rawNote;
    return 'فشلت العملية';
  }

  if (readiness == 'قيد الانتظار') {
    return 'قيد الانتظار';
  }

  return 'تم تسديد المبلغ بنجاح !';
}

class _TransactionDetailSheet extends StatelessWidget {
  final Map<String, dynamic> transaction;
  final String? customerName;
  final String? customerPhone;

  const _TransactionDetailSheet({
    required this.transaction,
    this.customerName,
    this.customerPhone,
  });

  @override
  Widget build(BuildContext context) {
    final cat = _detectTxCat(transaction);
    final rawType = '${transaction['transactionType'] ?? 'عملية'}';

    num rawAmount = (transaction['amount'] is num)
        ? transaction['amount']
        : (double.tryParse('${transaction['amount']}') ?? 0);

    final solfaRaw = transaction['solfaAmount'] ?? transaction['solfa'];
    if (solfaRaw != null) {
      final solfaNum =
          solfaRaw is num ? solfaRaw : (double.tryParse('$solfaRaw') ?? 0);
      if (transaction['baseAmount'] != null &&
          rawAmount == transaction['baseAmount']) {
        rawAmount = rawAmount + solfaNum;
      }
    }

    final amountText = rawAmount == rawAmount.roundToDouble()
        ? rawAmount.toInt().toString()
        : rawAmount.toStringAsFixed(2);
    final tafqeetText = _tafqeet(rawAmount);

    final isCredit = cat == _TxCat.deposit ||
        rawType.contains('إيداع') ||
        rawType.contains('تغذية') ||
        transaction['direction'] == 'credit';

    final id = _format8DigitOperationId(transaction);
    final readiness = _getReadinessStatus(transaction);
    final date = _formatDetailDate(transaction);
    final notes = _extractNotes(transaction, readiness);

    final cardNumber =
        '${transaction['cardNumber'] ?? transaction['card'] ?? ''}'.trim();
    final phone =
        '${transaction['recipientPhoneNumber'] ?? transaction['targetPhone'] ?? transaction['phone'] ?? transaction['num'] ?? transaction['mobile'] ?? ''}'
            .trim();
    final subscriberName =
        '${transaction['subscriberName'] ?? transaction['name'] ?? ''}'.trim();
    final networkName =
        '${transaction['networkName'] ?? transaction['network'] ?? transaction['net'] ?? ''}'.trim();
    final networkCategory =
        '${transaction['categoryName'] ?? transaction['cardPrice'] ?? transaction['category'] ?? transaction['cat'] ?? transaction['className'] ?? ''}'
            .trim();
    final depositorPerson =
        '${transaction['senderName'] ?? transaction['depositorName'] ?? ''}'
            .trim();
    String bankName =
        '${transaction['bankName'] ?? transaction['bank'] ?? transaction['net'] ?? ''}'
            .trim();
    if (bankName.isEmpty) {
      final noteText = '${transaction['note'] ?? transaction['notes'] ?? transaction['transactionType'] ?? ''}';
      if (noteText.contains('الكريمي') || noteText.contains('كريمي')) {
        bankName = 'بنك الكريمي';
      } else if (noteText.contains('القطيبي') || noteText.contains('قطيبي')) {
        bankName = 'بنك القطيبي';
      } else if (noteText.contains('عدن')) {
        bankName = 'بنك عدن';
      } else if (noteText.contains('البسيري')) {
        bankName = 'شركة البسيري';
      } else if (noteText.contains('العمقي')) {
        bankName = 'شركة العمقي';
      } else if (noteText.contains('اليمن والكويت')) {
        bankName = 'بنك اليمن والكويت';
      } else if (noteText.contains('التضامن')) {
        bankName = 'بنك التضامن';
      } else if (depositorPerson.isNotEmpty) {
        bankName = depositorPerson;
      } else {
        bankName = 'بنك معتمد';
      }
    }
    final counterNumber =
        '${transaction['counterNumber'] ?? transaction['subscriberNumber'] ?? transaction['cardNumber'] ?? transaction['phone'] ?? ''}'
            .trim();
    final agreementNumber =
        '${transaction['agreementNumber'] ?? transaction['contractNumber'] ?? transaction['phone'] ?? transaction['cardNumber'] ?? ''}'
            .trim();

    String waterElecSubName = subscriberName;
    if (waterElecSubName.isEmpty) {
      final noteStr = '${transaction['note'] ?? transaction['notes'] ?? ''}';
      final match = RegExp(r'(?:الاسم|المشترك)\s*[:=]\s*([^\s-]+(?:\s+[^\s-]+){0,4})').firstMatch(noteStr);
      if (match != null && match.group(1) != null) {
        waterElecSubName = match.group(1)!.trim();
      }
    }

    String alwadiSubName = subscriberName;
    if (alwadiSubName.isEmpty) {
      final noteStr = '${transaction['note'] ?? transaction['notes'] ?? ''}';
      final match = RegExp(r'(?:المشترك|الاسم)\s*[:=]\s*([^\s-]+(?:\s+[^\s-]+){0,4})').firstMatch(noteStr);
      if (match != null && match.group(1) != null) {
        alwadiSubName = match.group(1)!.trim();
      }
    }

    String transferRecipient =
        '${transaction['recipientName'] ?? transaction['subscriberName'] ?? ''}'.trim();
    if (transferRecipient.isEmpty) {
      final noteStr = '${transaction['note'] ?? transaction['notes'] ?? ''}';
      final match = RegExp(r'إلى\s+([^\s-]+(?:\s+[^\s-]+){0,4})').firstMatch(noteStr);
      if (match != null && match.group(1) != null) {
        transferRecipient = match.group(1)!.trim();
      } else {
        transferRecipient = '${transaction['recipientAccount'] ?? transaction['ph'] ?? transaction['phone'] ?? ''}'.trim();
      }
    }

    String telecomOpName = '';
    final op = '${transaction['operatorName'] ?? transaction['operationType'] ?? transaction['serviceName'] ?? transaction['op'] ?? ''}'.trim();
    final txNotes = '${transaction['notes'] ?? transaction['note'] ?? ''}'.trim();
    final specificSearch = '$op $txNotes ${transaction['itemType'] ?? ''} ${transaction['category'] ?? ''} ${transaction['cat'] ?? ''} ${transaction['service'] ?? ''}'.toLowerCase();
    final textSearch = '$rawType $op ${transaction['operator'] ?? ''} ${transaction['network'] ?? ''} ${transaction['net'] ?? ''} ${transaction['service'] ?? ''} $txNotes'.toLowerCase();

    if (textSearch.contains('يمن موبايل') || textSearch.contains('موبايل') || textSearch.contains('yemen')) {
      telecomOpName = 'يمن موبايل';
    } else if (textSearch.contains('سبأفون') || textSearch.contains('سبافون') || textSearch.contains('sabafon')) {
      telecomOpName = 'سبأفون';
    } else if (textSearch.contains('يو') || textSearch.contains('you')) {
      telecomOpName = 'يو';
    } else if (textSearch.contains('واي') || textSearch.contains('why') || textSearch.contains('way') || textSearch.contains('y ')) {
      telecomOpName = 'واي';
    } else if (textSearch.contains('فورجي') || textSearch.contains('4g') || textSearch.contains('yem4g')) {
      telecomOpName = 'يمن فورجي';
    } else if (textSearch.contains('عدن') || textSearch.contains('aden')) {
      telecomOpName = 'عدن نت';
    } else if (specificSearch.contains('انترنت') || specificSearch.contains('adsl') || specificSearch.contains('أرضي') || specificSearch.contains('ارضي') || specificSearch.contains('يمن نت')) {
      telecomOpName = 'الإنترنت الأرضي';
    } else if (specificSearch.contains('هاتف') || specificSearch.contains('ثابت') || specificSearch.contains('line')) {
      telecomOpName = 'الهاتف الثابت';
    } else if (textSearch.contains('انترنت') || textSearch.contains('adsl')) {
      telecomOpName = 'الإنترنت الأرضي';
    } else if (textSearch.contains('هاتف') || textSearch.contains('ثابت')) {
      telecomOpName = 'الهاتف الثابت';
    } else {
      telecomOpName = '${transaction['operatorName'] ?? transaction['serviceName'] ?? transaction['network'] ?? 'اتصالات'}'.trim();
    }

    String telecomCategoryName =
        '${transaction['packageCategory'] ?? transaction['packageName'] ?? transaction['category'] ?? transaction['itemType'] ?? transaction['cat'] ?? ''}'
            .trim();
    final isTelecomPackage = telecomCategoryName.contains('باقة') ||
        transaction['packageid'] != null ||
        transaction['offerid'] != null ||
        (telecomCategoryName.isNotEmpty && telecomCategoryName != 'رصيد');
    if (isTelecomPackage) {
      if (!telecomCategoryName.startsWith('تسديد باقة') && !telecomCategoryName.startsWith('باقة')) {
        telecomCategoryName = 'تسديد باقة $telecomCategoryName';
      }
    } else {
      telecomCategoryName = 'رصيد';
    }

    final gamesCategory =
        '${transaction['categoryName'] ?? transaction['itemType'] ?? transaction['category'] ?? ''}'
            .trim();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding:
              EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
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
                Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 14),

                Image.asset(
                  'photo/5.png',
                  height: 44,
                  cacheHeight: 120,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 14),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    gradient: isCredit
                        ? const LinearGradient(
                            colors: [
                              Color(0xFF22C55E),
                              Color(0xFF16A34A),
                              Color(0xFF15803D),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          )
                        : StarTheme.cardGradient,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: (isCredit
                                ? const Color(0xFF16A34A)
                                : StarTheme.primaryBerry)
                            .withValues(alpha: 0.22),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Text(
                        isCredit ? 'المبلغ المودع' : 'المبلغ المالي',
                        style: StarTheme.font(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$amountText ر.ي',
                        textAlign: TextAlign.center,
                        style: StarTheme.font(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        tafqeetText,
                        textAlign: TextAlign.center,
                        style: StarTheme.font(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white.withValues(alpha: 0.95),
                        ),
                      ),
                    ],
                  ),
                ),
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
                      if (cat == _TxCat.telecom) ...[
                        _TransactionInfoRow(label: 'رقم العملية', value: id),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'الخدمة', value: telecomOpName),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'الصنف', value: telecomCategoryName),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(
                          label: 'رقم الهاتف',
                          value: phone.isNotEmpty ? phone : '-',
                          trailing: phone.isNotEmpty
                              ? InkWell(
                                  onTap: () {
                                    Clipboard.setData(ClipboardData(text: phone));
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('تم نسخ رقم الهاتف بنجاح'),
                                        backgroundColor: StarTheme.primaryBerry,
                                        behavior: SnackBarBehavior.floating,
                                        duration: Duration(seconds: 2),
                                      ),
                                    );
                                  },
                                  borderRadius: BorderRadius.circular(6),
                                  child: Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: StarTheme.primaryBerry
                                          .withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: const Icon(
                                      Icons.copy_rounded,
                                      size: 14,
                                      color: StarTheme.primaryBerry,
                                    ),
                                  ),
                                )
                              : null,
                        ),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'المبلغ', value: '$amountText ر.ي', emphasized: true),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'التاريخ', value: date),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'الجاهزية', value: readiness),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'ملاحظات', value: notes),
                      ] else if (cat == _TxCat.networks) ...[
                        _TransactionInfoRow(label: 'رقم العملية', value: id),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'الخدمة', value: 'شبكات الانترنت'),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'الشبكة', value: networkName.isNotEmpty ? networkName : 'شبكة محلية'),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'الفئة', value: networkCategory.isNotEmpty ? networkCategory : 'كرت شبكة'),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'تاريخ العملية', value: date),
                        if (cardNumber.isNotEmpty) ...[
                          const Divider(height: 1, color: Color(0xFFE5EAF0)),
                          _TransactionInfoRow(
                            label: 'رقم الكرت',
                            value: cardNumber,
                            trailing: InkWell(
                              onTap: () {
                                Clipboard.setData(ClipboardData(text: cardNumber));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('تم نسخ رقم الكرت بنجاح'),
                                    backgroundColor: StarTheme.primaryBerry,
                                    behavior: SnackBarBehavior.floating,
                                    duration: Duration(seconds: 2),
                                  ),
                                );
                              },
                              borderRadius: BorderRadius.circular(6),
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: StarTheme.primaryBerry
                                      .withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Icon(
                                  Icons.copy_rounded,
                                  size: 14,
                                  color: StarTheme.primaryBerry,
                                ),
                              ),
                            ),
                          ),
                        ],
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'المبلغ', value: '$amountText ر.ي', emphasized: true),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'الجاهزية', value: readiness),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'ملاحظات', value: notes),
                      ] else if (cat == _TxCat.alwadi) ...[
                        _TransactionInfoRow(label: 'رقم العملية', value: id),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'الخدمة', value: 'سداد منظومة الوادي'),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(
                          label: 'اسم المشترك',
                          value: alwadiSubName.isNotEmpty
                              ? alwadiSubName
                              : 'مشترك منظومة الوادي',
                        ),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(
                          label: 'رقم الكرت',
                          value: cardNumber.isNotEmpty ? cardNumber : (phone.isNotEmpty ? phone : '-'),
                        ),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'تاريخ العملية', value: date),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'المبلغ', value: '$amountText ر.ي', emphasized: true),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'الجاهزية', value: readiness),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'ملاحظات', value: notes),
                      ] else if (cat == _TxCat.electricity) ...[
                        _TransactionInfoRow(label: 'رقم العملية', value: id),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'الخدمة', value: 'سداد الكهرباء'),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(
                          label: 'اسم المشترك',
                          value: waterElecSubName.isNotEmpty
                              ? waterElecSubName
                              : 'مشترك الكهرباء',
                        ),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(
                          label: 'رقم المشترك',
                          value: counterNumber.isNotEmpty ? counterNumber : (phone.isNotEmpty ? phone : '-'),
                        ),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'تاريخ العملية', value: date),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'المبلغ', value: '$amountText ر.ي', emphasized: true),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'الجاهزية', value: readiness),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'ملاحظات', value: notes),
                      ] else if (cat == _TxCat.water) ...[
                        _TransactionInfoRow(label: 'رقم العملية', value: id),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'الخدمة', value: 'سداد الماء'),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(
                          label: 'اسم المشترك',
                          value: waterElecSubName.isNotEmpty
                              ? waterElecSubName
                              : 'مشترك المياه',
                        ),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(
                          label: 'رقم الاتفاقية',
                          value: agreementNumber.isNotEmpty ? agreementNumber : (phone.isNotEmpty ? phone : '-'),
                        ),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'تاريخ العملية', value: date),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'المبلغ', value: '$amountText ر.ي', emphasized: true),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'الجاهزية', value: readiness),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'ملاحظات', value: notes),
                      ] else if (cat == _TxCat.transferTo) ...[
                        _TransactionInfoRow(label: 'رقم العملية', value: id),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'الخدمة', value: 'تحويل لمشترك'),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(
                          label: 'اسم المشترك',
                          value: transferRecipient.isNotEmpty
                              ? transferRecipient
                              : (phone.isNotEmpty ? phone : 'مشترك'),
                        ),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'تاريخ العملية', value: date),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'المبلغ', value: '$amountText ر.ي', emphasized: true),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(
                          label: 'ملاحظات',
                          value: '${transaction['notes'] ?? transaction['note'] ?? ''}'.trim().isNotEmpty
                              ? '${transaction['notes'] ?? transaction['note']}'.trim()
                              : 'تحويل رصيد لمشترك',
                        ),
                      ] else if (cat == _TxCat.pubg) ...[
                        _TransactionInfoRow(label: 'رقم العملية', value: id),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'الخدمة', value: 'ببجي موبايل'),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(
                          label: 'الصنف',
                          value: gamesCategory.isNotEmpty ? gamesCategory : 'شدات ببجي',
                        ),
                        if (phone.isNotEmpty || (transaction['playerId'] != null && '${transaction['playerId']}'.trim().isNotEmpty)) ...[
                          const Divider(height: 1, color: Color(0xFFE5EAF0)),
                          _TransactionInfoRow(
                            label: 'رقم الهاتف',
                            value: '${transaction['playerId'] ?? phone}',
                          ),
                        ],
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'تاريخ العملية', value: date),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'المبلغ', value: '$amountText ر.ي', emphasized: true),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'الجاهزية', value: readiness),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'ملاحظات', value: notes),
                      ] else if (cat == _TxCat.freefire) ...[
                        _TransactionInfoRow(label: 'رقم العملية', value: id),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'الخدمة', value: 'فري فاير'),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(
                          label: 'الصنف',
                          value: gamesCategory.isNotEmpty ? gamesCategory : 'جواهر فري فاير',
                        ),
                        if (phone.isNotEmpty || (transaction['playerId'] != null && '${transaction['playerId']}'.trim().isNotEmpty)) ...[
                          const Divider(height: 1, color: Color(0xFFE5EAF0)),
                          _TransactionInfoRow(
                            label: 'رقم الهاتف',
                            value: '${transaction['playerId'] ?? phone}',
                          ),
                        ],
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'تاريخ العملية', value: date),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'المبلغ', value: '$amountText ر.ي', emphasized: true),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'الجاهزية', value: readiness),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'ملاحظات', value: notes),
                      ] else if (cat == _TxCat.networkDeposit) ...[
                        _TransactionInfoRow(label: 'الخدمة', value: 'إيداع رصيد الشبكة'),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(
                          label: 'الفئة',
                          value: networkCategory.isNotEmpty ? networkCategory : 'كرت شبكة',
                        ),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'تاريخ العملية', value: date),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'المبلغ', value: '$amountText ر.ي', emphasized: true),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'الجاهزية', value: 'جاهز'),
                      ] else if (cat == _TxCat.deposit) ...[
                        _TransactionInfoRow(label: 'رقم العملية', value: id),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'الخدمة', value: 'تغذية الحساب'),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(
                          label: 'البنك',
                          value: bankName,
                        ),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'تاريخ العملية', value: date),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'المبلغ', value: '$amountText ر.ي', emphasized: true),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'الجاهزية', value: readiness),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'ملاحظات', value: notes),
                      ] else ...[
                        _TransactionInfoRow(label: 'رقم العملية', value: id),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'الخدمة', value: rawType.isNotEmpty ? rawType : 'سداد خدمة'),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'تاريخ العملية', value: date),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'المبلغ', value: '$amountText ر.ي', emphasized: true),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'الجاهزية', value: readiness),
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _TransactionInfoRow(label: 'ملاحظات', value: notes),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildDetailActionButton(
                      context: context,
                      icon: Icons.share_rounded,
                      label: 'مشاركة',
                      onTap: () async {
                        await StarReceiptService.instance.shareReceipt(
                          transaction: transaction,
                          opId: id,
                          readiness: readiness,
                          customerName: customerName,
                          customerPhone: customerPhone,
                        );
                      },
                    ),
                    const SizedBox(width: 14),
                    _buildDetailActionButton(
                      context: context,
                      icon: Icons.copy_rounded,
                      label: 'نسخ',
                      onTap: () {
                        final text = _formatCopyText(
                          transaction: transaction,
                          opId: id,
                          readiness: readiness,
                          date: date,
                          notes: notes,
                          customerName: customerName,
                          customerPhone: customerPhone,
                        );
                        Clipboard.setData(ClipboardData(text: text));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('تم نسخ بيانات العملية بنجاح'),
                            backgroundColor: StarTheme.primaryBerry,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: 14),
                    _buildDetailActionButton(
                      context: context,
                      icon: Icons.print_rounded,
                      label: 'طباعة',
                      onTap: () async {
                        await StarReceiptService.instance.printReceipt(
                          transaction: transaction,
                          opId: id,
                          readiness: readiness,
                          customerName: customerName,
                          customerPhone: customerPhone,
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFFCBD5E1)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      'إغلاق',
                      style: StarTheme.font(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: StarTheme.textDark,
                      ),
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

  String _formatDetailDate(Map<String, dynamic> transaction) {
    dynamic value = transaction['transactionDate'] ??
        transaction['timestamp'] ??
        transaction['createdAt'] ??
        transaction['date'] ??
        transaction['d'];
    DateTime? date;
    if (value is DateTime) {
      date = value;
    } else if (value != null) {
      try {
        if (value.runtimeType.toString().contains('Timestamp')) {
          date = (value as dynamic).toDate();
        }
      } catch (_) {}
      if (date == null) {
        if (value is num) {
          date = DateTime.fromMillisecondsSinceEpoch(value.toInt());
        } else {
          final str = value.toString();
          final match = RegExp(r'seconds=(\d+)').firstMatch(str);
          if (match != null) {
            final secs = int.tryParse(match.group(1)!);
            if (secs != null) {
              date = DateTime.fromMillisecondsSinceEpoch(secs * 1000);
            }
          } else {
            date = DateTime.tryParse(str);
          }
        }
      }
    }
    date ??= DateTime.now();
    final h = date.hour.toString().padLeft(2, '0');
    final m = date.minute.toString().padLeft(2, '0');
    final s = date.second.toString().padLeft(2, '0');
    return '${date.day}-${date.month}-${date.year}  $h:$m:$s';
  }

  Widget _buildDetailActionButton({
    required BuildContext context,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFFE2E8F0),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Center(
                child: Icon(
                  icon,
                  size: 20,
                  color: StarTheme.primaryBerry,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: StarTheme.font(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF0F172A),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatCopyText({
    required Map<String, dynamic> transaction,
    required String opId,
    required String readiness,
    required String date,
    required String notes,
    String? customerName,
    String? customerPhone,
  }) {
    final cat = _detectTxCat(transaction);
    final rawType = '${transaction['transactionType'] ?? 'عملية'}';

    num rawAmount = (transaction['amount'] is num)
        ? transaction['amount']
        : (double.tryParse('${transaction['amount']}') ?? 0);

    final solfaRaw = transaction['solfaAmount'] ?? transaction['solfa'];
    if (solfaRaw != null) {
      final solfaNum =
          solfaRaw is num ? solfaRaw : (double.tryParse('$solfaRaw') ?? 0);
      if (transaction['baseAmount'] != null &&
          rawAmount == transaction['baseAmount']) {
        rawAmount = rawAmount + solfaNum;
      }
    }

    final amountText = rawAmount == rawAmount.roundToDouble()
        ? rawAmount.toInt().toString()
        : rawAmount.toStringAsFixed(2);

    final cardNumber =
        '${transaction['cardNumber'] ?? transaction['card'] ?? ''}'.trim();
    final phone =
        '${transaction['recipientPhoneNumber'] ?? transaction['targetPhone'] ?? transaction['phone'] ?? transaction['num'] ?? transaction['mobile'] ?? ''}'
            .trim();
    final subscriberName =
        '${transaction['subscriberName'] ?? transaction['name'] ?? ''}'.trim();
    final networkName =
        '${transaction['networkName'] ?? transaction['network'] ?? transaction['net'] ?? ''}'.trim();
    final networkCategory =
        '${transaction['categoryName'] ?? transaction['cardPrice'] ?? transaction['category'] ?? transaction['cat'] ?? transaction['className'] ?? ''}'
            .trim();
    final depositorPerson =
        '${transaction['senderName'] ?? transaction['depositorName'] ?? ''}'
            .trim();
    String bankName =
        '${transaction['bankName'] ?? transaction['bank'] ?? transaction['net'] ?? ''}'
            .trim();
    if (bankName.isEmpty) {
      final noteText = '${transaction['note'] ?? transaction['notes'] ?? transaction['transactionType'] ?? ''}';
      if (noteText.contains('الكريمي') || noteText.contains('كريمي')) {
        bankName = 'بنك الكريمي';
      } else if (noteText.contains('القطيبي') || noteText.contains('قطيبي')) {
        bankName = 'بنك القطيبي';
      } else if (noteText.contains('عدن')) {
        bankName = 'بنك عدن';
      } else if (noteText.contains('البسيري')) {
        bankName = 'شركة البسيري';
      } else if (noteText.contains('العمقي')) {
        bankName = 'شركة العمقي';
      } else if (noteText.contains('اليمن والكويت')) {
        bankName = 'بنك اليمن والكويت';
      } else if (noteText.contains('التضامن')) {
        bankName = 'بنك التضامن';
      } else if (depositorPerson.isNotEmpty) {
        bankName = depositorPerson;
      } else {
        bankName = 'بنك معتمد';
      }
    }
    final counterNumber =
        '${transaction['counterNumber'] ?? transaction['subscriberNumber'] ?? transaction['cardNumber'] ?? transaction['phone'] ?? ''}'
            .trim();
    final agreementNumber =
        '${transaction['agreementNumber'] ?? transaction['contractNumber'] ?? transaction['phone'] ?? transaction['cardNumber'] ?? ''}'
            .trim();

    String waterElecSubName = subscriberName;
    if (waterElecSubName.isEmpty) {
      final noteStr = '${transaction['note'] ?? transaction['notes'] ?? ''}';
      final match = RegExp(r'(?:الاسم|المشترك)\s*[:=]\s*([^\s-]+(?:\s+[^\s-]+){0,4})').firstMatch(noteStr);
      if (match != null && match.group(1) != null) {
        waterElecSubName = match.group(1)!.trim();
      }
    }

    String alwadiSubName = subscriberName;
    if (alwadiSubName.isEmpty) {
      final noteStr = '${transaction['note'] ?? transaction['notes'] ?? ''}';
      final match = RegExp(r'(?:المشترك|الاسم)\s*[:=]\s*([^\s-]+(?:\s+[^\s-]+){0,4})').firstMatch(noteStr);
      if (match != null && match.group(1) != null) {
        alwadiSubName = match.group(1)!.trim();
      }
    }

    String transferRecipient =
        '${transaction['recipientName'] ?? transaction['subscriberName'] ?? ''}'.trim();
    if (transferRecipient.isEmpty) {
      final noteStr = '${transaction['note'] ?? transaction['notes'] ?? ''}';
      final match = RegExp(r'إلى\s+([^\s-]+(?:\s+[^\s-]+){0,4})').firstMatch(noteStr);
      if (match != null && match.group(1) != null) {
        transferRecipient = match.group(1)!.trim();
      } else {
        transferRecipient = '${transaction['recipientAccount'] ?? transaction['ph'] ?? transaction['phone'] ?? ''}'.trim();
      }
    }

    String telecomOpName = '';
    final op = '${transaction['operatorName'] ?? transaction['operationType'] ?? transaction['serviceName'] ?? transaction['op'] ?? ''}'.trim();
    final txNotes = '${transaction['notes'] ?? transaction['note'] ?? ''}'.trim();
    final specificSearch = '$op $txNotes ${transaction['itemType'] ?? ''} ${transaction['category'] ?? ''} ${transaction['cat'] ?? ''} ${transaction['service'] ?? ''}'.toLowerCase();
    final textSearch = '$rawType $op ${transaction['operator'] ?? ''} ${transaction['network'] ?? ''} ${transaction['net'] ?? ''} ${transaction['service'] ?? ''} $txNotes'.toLowerCase();

    if (textSearch.contains('يمن موبايل') || textSearch.contains('موبايل') || textSearch.contains('yemen')) {
      telecomOpName = 'يمن موبايل';
    } else if (textSearch.contains('سبأفون') || textSearch.contains('سبافون') || textSearch.contains('sabafon')) {
      telecomOpName = 'سبأفون';
    } else if (textSearch.contains('يو') || textSearch.contains('you')) {
      telecomOpName = 'يو';
    } else if (textSearch.contains('واي') || textSearch.contains('why') || textSearch.contains('way') || textSearch.contains('y ')) {
      telecomOpName = 'واي';
    } else if (textSearch.contains('فورجي') || textSearch.contains('4g') || textSearch.contains('yem4g')) {
      telecomOpName = 'يمن فورجي';
    } else if (textSearch.contains('عدن') || textSearch.contains('aden')) {
      telecomOpName = 'عدن نت';
    } else if (specificSearch.contains('انترنت') || specificSearch.contains('adsl') || specificSearch.contains('أرضي') || specificSearch.contains('ارضي') || specificSearch.contains('يمن نت')) {
      telecomOpName = 'الإنترنت الأرضي';
    } else if (specificSearch.contains('هاتف') || specificSearch.contains('ثابت') || specificSearch.contains('line')) {
      telecomOpName = 'الهاتف الثابت';
    } else if (textSearch.contains('انترنت') || textSearch.contains('adsl')) {
      telecomOpName = 'الإنترنت الأرضي';
    } else if (textSearch.contains('هاتف') || textSearch.contains('ثابت')) {
      telecomOpName = 'الهاتف الثابت';
    } else {
      telecomOpName = '${transaction['operatorName'] ?? transaction['serviceName'] ?? transaction['network'] ?? 'اتصالات'}'.trim();
    }

    String telecomCategoryName =
        '${transaction['packageCategory'] ?? transaction['packageName'] ?? transaction['category'] ?? transaction['itemType'] ?? transaction['cat'] ?? ''}'
            .trim();
    final isTelecomPackage = telecomCategoryName.contains('باقة') ||
        transaction['packageid'] != null ||
        transaction['offerid'] != null ||
        (telecomCategoryName.isNotEmpty && telecomCategoryName != 'رصيد');
    if (isTelecomPackage) {
      if (!telecomCategoryName.startsWith('تسديد باقة') && !telecomCategoryName.startsWith('باقة')) {
        telecomCategoryName = 'تسديد باقة $telecomCategoryName';
      }
    } else {
      telecomCategoryName = 'رصيد';
    }

    final gamesCategory =
        '${transaction['categoryName'] ?? transaction['itemType'] ?? transaction['category'] ?? ''}'
            .trim();

    final buffer = StringBuffer();
    buffer.writeln('القحوم لخدمة التسديد والتحويل');
    buffer.writeln('--------------------------------');
    buffer.writeln('سند تنفيذ عملية');

    if (cat == _TxCat.telecom) {
      buffer.writeln('رقم العملية: #$opId');
      buffer.writeln('الخدمة: $telecomOpName');
      buffer.writeln('الصنف: $telecomCategoryName');
      buffer.writeln('رقم الهاتف: ${phone.isNotEmpty ? phone : '-'}');
      buffer.writeln('المبلغ: $amountText ريال يمني');
      buffer.writeln('التاريخ: $date');
      buffer.writeln('الجاهزية: $readiness');
      buffer.writeln('ملاحظات: $notes');
    } else if (cat == _TxCat.networks) {
      buffer.writeln('رقم العملية: #$opId');
      buffer.writeln('الخدمة: شبكات الانترنت');
      buffer.writeln('الشبكة: ${networkName.isNotEmpty ? networkName : 'شبكة محلية'}');
      buffer.writeln('الفئة: ${networkCategory.isNotEmpty ? networkCategory : 'كرت شبكة'}');
      buffer.writeln('تاريخ العملية: $date');
      if (cardNumber.isNotEmpty) buffer.writeln('رقم الكرت: $cardNumber');
      buffer.writeln('المبلغ: $amountText ريال يمني');
      buffer.writeln('الجاهزية: $readiness');
      buffer.writeln('ملاحظات: $notes');
    } else if (cat == _TxCat.alwadi) {
      buffer.writeln('رقم العملية: #$opId');
      buffer.writeln('الخدمة: سداد منظومة الوادي');
      buffer.writeln(
        'اسم المشترك: ${alwadiSubName.isNotEmpty ? alwadiSubName : 'مشترك منظومة الوادي'}',
      );
      buffer.writeln('رقم الكرت: ${cardNumber.isNotEmpty ? cardNumber : (phone.isNotEmpty ? phone : '-')}');
      buffer.writeln('تاريخ العملية: $date');
      buffer.writeln('المبلغ: $amountText ريال يمني');
      buffer.writeln('الجاهزية: $readiness');
      buffer.writeln('ملاحظات: $notes');
    } else if (cat == _TxCat.electricity) {
      buffer.writeln('رقم العملية: #$opId');
      buffer.writeln('الخدمة: سداد الكهرباء');
      buffer.writeln(
        'اسم المشترك: ${waterElecSubName.isNotEmpty ? waterElecSubName : 'مشترك الكهرباء'}',
      );
      buffer.writeln('رقم المشترك: ${counterNumber.isNotEmpty ? counterNumber : (phone.isNotEmpty ? phone : '-')}');
      buffer.writeln('تاريخ العملية: $date');
      buffer.writeln('المبلغ: $amountText ريال يمني');
      buffer.writeln('الجاهزية: $readiness');
      buffer.writeln('ملاحظات: $notes');
    } else if (cat == _TxCat.water) {
      buffer.writeln('رقم العملية: #$opId');
      buffer.writeln('الخدمة: سداد الماء');
      buffer.writeln(
        'اسم المشترك: ${waterElecSubName.isNotEmpty ? waterElecSubName : 'مشترك المياه'}',
      );
      buffer.writeln('رقم الاتفاقية: ${agreementNumber.isNotEmpty ? agreementNumber : (phone.isNotEmpty ? phone : '-')}');
      buffer.writeln('تاريخ العملية: $date');
      buffer.writeln('المبلغ: $amountText ريال يمني');
      buffer.writeln('الجاهزية: $readiness');
      buffer.writeln('ملاحظات: $notes');
    } else if (cat == _TxCat.transferTo) {
      buffer.writeln('رقم العملية: #$opId');
      buffer.writeln('الخدمة: تحويل لمشترك');
      buffer.writeln('اسم المشترك: ${transferRecipient.isNotEmpty ? transferRecipient : (phone.isNotEmpty ? phone : 'مشترك')}');
      buffer.writeln('تاريخ العملية: $date');
      buffer.writeln('المبلغ: $amountText ريال يمني');
      buffer.writeln(
        'ملاحظات: ${'${transaction['notes'] ?? transaction['note'] ?? ''}'.trim().isNotEmpty ? '${transaction['notes'] ?? transaction['note']}'.trim() : 'تحويل رصيد لمشترك'}',
      );
    } else if (cat == _TxCat.pubg) {
      buffer.writeln('رقم العملية: #$opId');
      buffer.writeln('الخدمة: ببجي موبايل');
      buffer.writeln('الصنف: ${gamesCategory.isNotEmpty ? gamesCategory : 'شدات ببجي'}');
      if (phone.isNotEmpty || (transaction['playerId'] != null && '${transaction['playerId']}'.trim().isNotEmpty)) {
        buffer.writeln('رقم الهاتف: ${transaction['playerId'] ?? phone}');
      }
      buffer.writeln('تاريخ العملية: $date');
      buffer.writeln('المبلغ: $amountText ريال يمني');
      buffer.writeln('الجاهزية: $readiness');
      buffer.writeln('ملاحظات: $notes');
    } else if (cat == _TxCat.freefire) {
      buffer.writeln('رقم العملية: #$opId');
      buffer.writeln('الخدمة: فري فاير');
      buffer.writeln('الصنف: ${gamesCategory.isNotEmpty ? gamesCategory : 'جواهر فري فاير'}');
      if (phone.isNotEmpty || (transaction['playerId'] != null && '${transaction['playerId']}'.trim().isNotEmpty)) {
        buffer.writeln('رقم الهاتف: ${transaction['playerId'] ?? phone}');
      }
      buffer.writeln('تاريخ العملية: $date');
      buffer.writeln('المبلغ: $amountText ريال يمني');
      buffer.writeln('الجاهزية: $readiness');
      buffer.writeln('ملاحظات: $notes');
    } else if (cat == _TxCat.networkDeposit) {
      buffer.writeln('الخدمة: إيداع رصيد الشبكة');
      buffer.writeln('الفئة: ${networkCategory.isNotEmpty ? networkCategory : 'كرت شبكة'}');
      buffer.writeln('تاريخ العملية: $date');
      buffer.writeln('المبلغ: $amountText ريال يمني');
      buffer.writeln('الجاهزية: جاهز');
    } else if (cat == _TxCat.deposit) {
      buffer.writeln('رقم العملية: #$opId');
      buffer.writeln('الخدمة: تغذية الحساب');
      buffer.writeln('البنك: $bankName');
      buffer.writeln('تاريخ العملية: $date');
      buffer.writeln('المبلغ: $amountText ريال يمني');
      buffer.writeln('الجاهزية: $readiness');
      buffer.writeln('ملاحظات: $notes');
    } else {
      buffer.writeln('رقم العملية: #$opId');
      buffer.writeln('الخدمة: ${rawType.isNotEmpty ? rawType : 'سداد خدمة'}');
      buffer.writeln('تاريخ العملية: $date');
      buffer.writeln('المبلغ: $amountText ريال يمني');
      buffer.writeln('الجاهزية: $readiness');
      buffer.writeln('ملاحظات: $notes');
    }

    buffer.writeln('--------------------------------');
    buffer.writeln('شكراً لتعاملكم معنا');
    return buffer.toString().trim();
  }
}

class _TransactionInfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool emphasized;
  final Widget? trailing;

  const _TransactionInfoRow({
    required this.label,
    required this.value,
    this.emphasized = false,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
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
          const SizedBox(width: 14),
          Expanded(
            flex: 3,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Flexible(
                  child: Text(
                    value,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.left,
                    style: StarTheme.font(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: emphasized ? StarTheme.primaryBerry : StarTheme.textDark,
                    ),
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: 8),
                  trailing!,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
