import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:myapp/services/auth_service.dart';
import 'package:myapp/services/notification_service.dart';
import 'package:myapp/theme/star_theme.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  static const List<String> _arabicDays = [
    'الإثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final uid = AuthService.instance.currentUser?.uid;
      if (uid != null) {
        NotificationService.instance.markAllAsRead(uid);
      }
    });
  }

  String _formatArabicDayDate(DateTime dt) {
    final dayName = _arabicDays[dt.weekday - 1];
    final dateStr = DateFormat('yyyy-MM-dd').format(dt);
    return '$dayName $dateStr';
  }

  String _formatDateGroupKey(DateTime dt) {
    return DateFormat('yyyy-MM-dd').format(dt);
  }

  String _formatTime(DateTime dt) {
    return DateFormat('HH:mm:ss').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    final uid = AuthService.instance.currentUser?.uid;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF1F5F9),
        appBar: AppBar(
          backgroundColor: StarTheme.primaryBerry,
          elevation: 0,
          centerTitle: true,
          systemOverlayStyle: const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.light,
            statusBarBrightness: Brightness.dark,
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: Colors.white, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            'إشعاراتي',
            style: StarTheme.font(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
        ),
        body: uid == null
            ? Center(
                child: Text('يرجى تسجيل الدخول لعرض الإشعارات',
                    style: StarTheme.font(color: StarTheme.textMuted)),
              )
            : _buildUnifiedNotificationsStream(uid),
      ),
    );
  }

  Widget _buildUnifiedNotificationsStream(String uid) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>?>(
      stream: NotificationService.instance.watchPersonalNotifications(uid),
      builder: (context, personalSnap) {
        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>?>(
          stream: NotificationService.instance.watchGeneralNotifications(),
          builder: (context, generalSnap) {
            if (personalSnap.connectionState == ConnectionState.waiting &&
                !personalSnap.hasData &&
                generalSnap.connectionState == ConnectionState.waiting &&
                !generalSnap.hasData) {
              return const Center(
                child: CircularProgressIndicator(color: StarTheme.primaryBerry),
              );
            }

            final List<Map<String, dynamic>> combined = [];

            final pData = personalSnap.data?.data();
            final pRaw = pData?['notifications'] as List? ?? [];
            for (final item in pRaw) {
              if (item is Map) {
                final m = Map<String, dynamic>.from(item);
                m['isPersonal'] = true;
                combined.add(m);
              }
            }

            final gData = generalSnap.data?.data();
            final gRaw = gData?['announcements'] as List? ?? [];
            for (final item in gRaw) {
              if (item is Map) {
                final m = Map<String, dynamic>.from(item);
                m['isPersonal'] = false;
                combined.add(m);
              }
            }
            if (gRaw.isEmpty &&
                gData != null &&
                gData['title'] != null &&
                gData['title'].toString().trim().isNotEmpty) {
              combined.add({
                'id': gData['id'] ?? 'ann_latest',
                'title': gData['title'],
                'body': gData['body'] ?? '',
                'createdAt': gData['updatedAt']?.toString() ??
                    gData['createdAt']?.toString() ??
                    DateTime.now().toIso8601String(),
                'isPersonal': false,
              });
            }

            if (combined.isEmpty) {
              return _buildEmptyState('لا توجد لديك إشعارات حالياً.');
            }

            combined.sort((a, b) {
              final da = DateTime.tryParse('${a['createdAt'] ?? a['date'] ?? ''}') ??
                  DateTime.fromMillisecondsSinceEpoch(0);
              final db = DateTime.tryParse('${b['createdAt'] ?? b['date'] ?? ''}') ??
                  DateTime.fromMillisecondsSinceEpoch(0);
              return db.compareTo(da);
            });

            final Map<String, List<Map<String, dynamic>>> grouped = {};
            final Map<String, DateTime> groupDateObj = {};

            for (final notif in combined) {
              final dt = DateTime.tryParse('${notif['createdAt'] ?? notif['date'] ?? ''}') ??
                  DateTime.now();
              final key = _formatDateGroupKey(dt);
              grouped.putIfAbsent(key, () => []).add(notif);
              groupDateObj.putIfAbsent(key, () => dt);
            }

            final groupKeys = grouped.keys.toList();

            return ListView.builder(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              itemCount: groupKeys.length,
              itemBuilder: (context, gIndex) {
                final dateKey = groupKeys[gIndex];
                final notifsInGroup = grouped[dateKey]!;
                final groupDt = groupDateObj[dateKey] ?? DateTime.now();
                final dayDateHeader = _formatArabicDayDate(groupDt);

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      margin: EdgeInsets.only(top: gIndex == 0 ? 0 : 16, bottom: 12),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      decoration: BoxDecoration(
                        color: StarTheme.primaryBerry,
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [
                          BoxShadow(
                            color: StarTheme.primaryBerry.withValues(alpha: 0.25),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            dayDateHeader,
                            style: StarTheme.font(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.calendar_month_rounded,
                            size: 18,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),

                    ...notifsInGroup.map((notif) {
                      final title = notif['title']?.toString() ?? 'إشعار';
                      final body = notif['body']?.toString() ?? '';
                      final dt = DateTime.tryParse('${notif['createdAt'] ?? notif['date'] ?? ''}') ??
                          DateTime.now();
                      final timeStr = _formatTime(dt);

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: const Color(0xFFE2E8F0),
                            width: 1.0,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.025),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        title,
                                        style: StarTheme.font(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w900,
                                          color: StarTheme.textDark,
                                        ),
                                      ),
                                      if (body.trim().isNotEmpty) ...[
                                        const SizedBox(height: 6),
                                        Text(
                                          body,
                                          style: StarTheme.font(
                                            fontSize: 12.5,
                                            color: const Color(0xFF334155),
                                            height: 1.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),

                              Container(
                                width: 1,
                                color: const Color(0xFFF1F5F9),
                              ),

                              Container(
                                width: 88,
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
                                decoration: const BoxDecoration(
                                  color: Color(0xFFFAFAFA),
                                  borderRadius: BorderRadius.horizontal(
                                    left: Radius.circular(16),
                                  ),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.access_time_rounded,
                                      size: 20,
                                      color: StarTheme.primaryBerry,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      timeStr,
                                      style: StarTheme.font(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: StarTheme.textDark,
                                        letterSpacing: 0.3,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildEmptyState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Icon(
                Icons.notifications_off_outlined,
                size: 34,
                color: Color(0xFF94A3B8),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: StarTheme.font(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: StarTheme.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
