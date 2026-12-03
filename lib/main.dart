import 'package:myapp/screens/force_update_screen.dart';
import 'package:myapp/screens/maintenance_screen.dart';
import 'package:myapp/services/app_config_service.dart';
import 'package:myapp/data/banks_data.dart';
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:myapp/providers/theme_provider.dart';
import 'package:myapp/screens/star_home_screen.dart';
import 'package:myapp/screens/star_login_screen.dart';
import 'package:myapp/services/auth_service.dart';
import 'package:myapp/services/biometric_service.dart';
import 'package:myapp/services/notification_service.dart';
import 'package:intl/intl.dart';
import 'package:myapp/theme/star_theme.dart';

import 'package:myapp/utils/app_navigator.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(StarTheme.lightSystemUiOverlayStyle);
  DateFormat.useNativeDigitsByDefaultFor('ar', false);
  var firebaseReady = true;
  try {
    await Firebase.initializeApp();
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    AppConfigService.instance.startRealtimeListener();
    BanksData.instance.startRealtimeListener();
    unawaited(NotificationService.instance.initAll());
    unawaited(NotificationService.instance.requestNotificationPermission());
  } catch (_) {
    firebaseReady = false;
  }

  runApp(
    ChangeNotifierProvider(
      create: (_) => ThemeProvider(),
      child: StarMobileApp(firebaseReady: firebaseReady),
    ),
  );
}

class StarMobileApp extends StatelessWidget {
  final bool firebaseReady;
  const StarMobileApp({super.key, required this.firebaseReady});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, _) {
        return MaterialApp(
          navigatorKey: rootNavigatorKey,
          title: 'وفاق موبايل',
          debugShowCheckedModeBanner: false,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: StarTheme.lightTheme,
          darkTheme: StarTheme.darkTheme,
          themeMode: themeProvider.themeMode,
          builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
            value: themeProvider.isDarkMode
                ? StarTheme.darkSystemUiOverlayStyle
                : StarTheme.lightSystemUiOverlayStyle,
            child: child ?? const SizedBox.shrink(),
          ),
          home: firebaseReady ? const AppUpdateAndAuthGate() : const FirebaseSetupScreen(),
        );
      },
    );
  }
}

class MainScreen extends StatelessWidget {
  const MainScreen({super.key});

  @override
  Widget build(BuildContext context) => const StarHomeScreen();
}

class AppUpdateAndAuthGate extends StatefulWidget {
  const AppUpdateAndAuthGate({super.key});

  @override
  State<AppUpdateAndAuthGate> createState() => _AppUpdateAndAuthGateState();
}

class _AppUpdateAndAuthGateState extends State<AppUpdateAndAuthGate> {
  AppUpdateResult? _updateRequired;
  bool _isChecking = true;
  bool _dismissedOptionalUpdate = false;
  bool _isMaintenanceMode = AppConfigService.instance.isAllServicesDisabled;

  @override
  void initState() {
    super.initState();
    AppConfigService.updateNotifier.addListener(_onUpdateNotifier);
    AppConfigService.maintenanceNotifier.addListener(_onMaintenanceNotifier);
    _initUpdateCheck();
  }

  @override
  void dispose() {
    AppConfigService.updateNotifier.removeListener(_onUpdateNotifier);
    AppConfigService.maintenanceNotifier.removeListener(_onMaintenanceNotifier);
    super.dispose();
  }

  void _onMaintenanceNotifier() {
    final active = AppConfigService.maintenanceNotifier.value;
    if (!mounted) return;
    setState(() {
      _isMaintenanceMode = active;
      if (active) {
        rootNavigatorKey.currentState?.popUntil((route) => route.isFirst);
      }
    });
  }

  void _onUpdateNotifier() {
    final res = AppConfigService.updateNotifier.value;
    if (!mounted) return;
    setState(() {
      if (res != null && res.isRequired) {
        _updateRequired = res;
        rootNavigatorKey.currentState?.popUntil((route) => route.isFirst);
      } else {
        _updateRequired = null;
      }
      _isChecking = false;
    });
  }

  Future<void> _initUpdateCheck() async {
    AppConfigService.instance.startRealtimeListener();
    await AppConfigService.instance.loadFromLocal();

    try {
      final liveResult = await AppConfigService.instance.checkAppUpdate().timeout(
        const Duration(seconds: 4),
        onTimeout: () {
          final current = AppConfigService.updateNotifier.value;
          if (current != null) return current;
          final cached = AppConfigService.instance.cachedConfig;
          if (cached != null) {
            return AppConfigService.instance.parseUpdateResult(cached);
          }
          return const AppUpdateResult(
            isRequired: false,
            latestVersion: AppConfigService.currentAppVersion,
            title: '',
            message: '',
            playStoreUrl: '',
          );
        },
      );
      if (mounted) {
        setState(() {
          _updateRequired = liveResult.isRequired ? liveResult : null;
          _isChecking = false;
        });
      }
    } catch (_) {
      if (mounted) {
        final cached = AppConfigService.instance.cachedConfig;
        if (cached != null) {
          final cachedRes = AppConfigService.instance.parseUpdateResult(cached);
          _updateRequired = cachedRes.isRequired ? cachedRes : null;
        } else {
          _updateRequired = null;
        }
        _isChecking = false;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isMaintenanceMode) {
      return MaintenanceScreen(
        message: AppConfigService.instance.maintenanceMessage,
      );
    }
    if (_updateRequired != null &&
        _updateRequired!.isRequired &&
        (_updateRequired!.isForceUpdate || !_dismissedOptionalUpdate)) {
      return ForceUpdateScreen(
        updateInfo: _updateRequired!,
        onClose: () => setState(() => _dismissedOptionalUpdate = true),
      );
    }
    if (_isChecking) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: CircularProgressIndicator(
            color: StarTheme.primaryBerry,
            strokeWidth: 3,
          ),
        ),
      );
    }
    return const AuthGate();
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<bool>(
      stream: AuthService.instance.authStateChanges,
      initialData: AuthService.instance.isLoggedIn,
      builder: (context, snapshot) {
        final isLoggedIn = snapshot.data ?? AuthService.instance.isLoggedIn;
        if (!isLoggedIn) {
          return const StarLoginScreen();
        }
        return const StarHomeScreen();
      },
    );
  }
}

class BiometricGate extends StatefulWidget {
  const BiometricGate({super.key});

  @override
  State<BiometricGate> createState() => _BiometricGateState();
}

class _BiometricGateState extends State<BiometricGate> {
  bool _checking = true;
  bool _unlocked = false;

  @override
  void initState() {
    super.initState();
    _unlock();
  }

  Future<void> _unlock() async {
    final enabled = await BiometricService.instance.isBiometricEnabled();
    if (!enabled) {
      if (mounted) {
        setState(() {
          _checking = false;
          _unlocked = true;
        });
      }
      return;
    }

    final canBio = await BiometricService.instance.canCheckBiometrics();
    if (!canBio) {
      if (mounted) {
        setState(() {
          _checking = false;
          _unlocked = true;
        });
      }
      return;
    }

    try {
      final ok = await BiometricService.instance.authenticate(
        reason:
            'يرجى تأكيد هويتك بالبصمة أو الوجه للدخول إلى تطبيق وفاق للسداد الإلكتروني',
      );
      if (mounted) {
        setState(() {
          _checking = false;
          _unlocked = ok;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_unlocked) return const StarHomeScreen();
    if (_checking) return const _LoadingScreen();

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: StarTheme.meshGradient,
        ),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.white.withValues(alpha: 0.2),
                          blurRadius: 24,
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Image.asset(
                        'assets/images/logo.jpg',
                        fit: BoxFit.cover,
                        cacheWidth: 200,
                        cacheHeight: 200,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'تطبيق وفاق موبايل مقفل',
                    style: StarTheme.font(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'يرجى المصادقة عبر بصمة الإصبع أو الوجه للمتابعة',
                    style: StarTheme.font(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.75),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 36),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        setState(() => _checking = true);
                        _unlock();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: StarTheme.primaryBlue,
                        elevation: 8,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(26),
                        ),
                      ),
                      icon: const Icon(Icons.fingerprint_rounded, size: 24),
                      label: Text(
                        'فتح بالبصمة / الوجه',
                        style: StarTheme.font(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: () async {
                      await AuthService.instance.signOut();
                    },
                    child: Text(
                      'تسجيل الخروج واستخدام حساب آخر',
                      style: StarTheme.font(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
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

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: StarTheme.meshGradient,
        ),
        child: const Center(
          child: CircularProgressIndicator(
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

class FirebaseSetupScreen extends StatelessWidget {
  const FirebaseSetupScreen({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'أضف إعداد Firebase للتطبيق عبر google-services.json و firebase_options.dart ثم أعد التشغيل.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
}
