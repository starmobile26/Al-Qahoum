import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:myapp/services/auth_service.dart';
import 'package:myapp/services/device_service.dart';
import 'package:myapp/theme/star_theme.dart';

class DeviceManagementScreen extends StatefulWidget {
  const DeviceManagementScreen({super.key});

  @override
  State<DeviceManagementScreen> createState() => _DeviceManagementScreenState();
}

class _DeviceManagementScreenState extends State<DeviceManagementScreen> {
  String? _currentDeviceId;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _initDevice();
  }

  Future<void> _initDevice() async {
    final id = await DeviceService.instance.getDeviceId();
    if (mounted) {
      setState(() => _currentDeviceId = id);
    }
    await DeviceService.instance.registerCurrentDevice();
  }

  Future<void> _confirmDeleteDevice(
    Map<String, dynamic> device, {
    required bool isCurrent,
    required String uid,
  }) async {
    final deviceId = device['deviceId'] as String? ?? '';
    final model = device['model'] as String? ?? 'الجهاز';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          backgroundColor: Colors.white,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE11D48).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(
                    Icons.phonelink_erase_rounded,
                    color: Color(0xFFE11D48),
                    size: 32,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  isCurrent ? 'حذف الجهاز الحالي' : 'حذف الجهاز',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: StarTheme.font(
                    fontSize: 18.5,
                    fontWeight: FontWeight.w800,
                    color: StarTheme.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  isCurrent
                      ? 'هل أنت متأكد من حذف هذا الجهاز؟ سيتم تسجيل الخروج وإلغاء الربط فوراً.'
                      : 'هل أنت متأكد من حذف ($model) من قائمة الأجهزة المصرح لها؟',
                  textAlign: TextAlign.center,
                  style: StarTheme.font(
                    fontSize: 13.5,
                    height: 1.5,
                    color: StarTheme.textMuted,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: StarTheme.textDark,
                          minimumSize: const Size.fromHeight(48),
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          side: const BorderSide(color: Color(0xFFE2E8F0)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'إلغاء',
                            maxLines: 1,
                            style: StarTheme.font(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFE11D48),
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(48),
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'تأكيد الحذف',
                            maxLines: 1,
                            style: StarTheme.font(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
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
      ),
    );

    if (confirmed == true && mounted) {
      setState(() => _isLoading = true);
      try {
        await DeviceService.instance.removeDevice(uid, deviceId);
        if (isCurrent) {
          await AuthService.instance.unbindCurrentDevice();
          if (mounted) {
            Navigator.of(context).popUntil((route) => route.isFirst);
          }
        } else {
          if (mounted) {
            setState(() => _isLoading = false);
          }
        }
      } catch (e) {
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'حدث خطأ أثناء حذف الجهاز: $e',
                style: StarTheme.font(),
                textAlign: TextAlign.center,
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _handleApproveDevice(String uid, String deviceId, String model) async {
    setState(() => _isLoading = true);
    try {
      await DeviceService.instance.approveDevice(uid, deviceId);
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'تمت الموافقة على جهاز ($model) بنجاح ويمكنه الآن تسجيل الدخول.',
              style: StarTheme.font(),
              textAlign: TextAlign.center,
            ),
            backgroundColor: const Color(0xFF059669),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'حدث خطأ أثناء اعتماد الجهاز: $e',
              style: StarTheme.font(),
              textAlign: TextAlign.center,
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _handleBlockDevice(String uid, String deviceId, String model) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          backgroundColor: Colors.white,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE11D48).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(
                    Icons.block_rounded,
                    color: Color(0xFFE11D48),
                    size: 32,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'حظر الجهاز',
                  textAlign: TextAlign.center,
                  style: StarTheme.font(
                    fontSize: 18.5,
                    fontWeight: FontWeight.w800,
                    color: StarTheme.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'هل أنت متأكد من حظر جهاز ($model)؟ لن يتمكن هذا الجهاز من تسجيل الدخول إلى حسابك نهائياً.',
                  textAlign: TextAlign.center,
                  style: StarTheme.font(
                    fontSize: 13.5,
                    height: 1.5,
                    color: StarTheme.textMuted,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: StarTheme.textDark,
                          minimumSize: const Size.fromHeight(48),
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          side: const BorderSide(color: Color(0xFFE2E8F0)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          'إلغاء',
                          style: StarTheme.font(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFE11D48),
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(48),
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          'تأكيد الحظر',
                          style: StarTheme.font(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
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

    if (confirmed == true && mounted) {
      setState(() => _isLoading = true);
      try {
        await DeviceService.instance.blockDevice(uid, deviceId);
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'تم حظر الجهاز بنجاح.',
                style: StarTheme.font(),
                textAlign: TextAlign.center,
              ),
              backgroundColor: const Color(0xFFE11D48),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'حدث خطأ أثناء حظر الجهاز: $e',
                style: StarTheme.font(),
                textAlign: TextAlign.center,
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = AuthService.instance.currentUser?.uid;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: StarTheme.textDark,
              size: 20,
            ),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            'إدارة الأجهزة',
            style: StarTheme.font(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: StarTheme.textDark,
            ),
          ),
        ),
        body: _isLoading
            ? const Center(
                child: CircularProgressIndicator(
                  color: StarTheme.primaryBerry,
                ),
              )
            : uid == null
                ? Center(
                    child: Text(
                      'يرجى تسجيل الدخول أولاً',
                      style: StarTheme.font(color: StarTheme.textMuted),
                    ),
                  )
                : StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                    stream: DeviceService.instance.getDevicesStream(uid),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting &&
                          !snapshot.hasData) {
                        return const Center(
                          child: CircularProgressIndicator(
                            color: StarTheme.primaryBerry,
                          ),
                        );
                      }

                      final data = snapshot.data?.data();
                      final rawList = data?['devices'];
                      final List<Map<String, dynamic>> devices = [];

                      if (rawList is List) {
                        for (final item in rawList) {
                          if (item is Map) {
                            devices.add(Map<String, dynamic>.from(item));
                          }
                        }
                      }

                      if (devices.isEmpty) {
                        return Center(
                          child: Text(
                            'لا توجد أجهزة مسجلة حالياً',
                            style: StarTheme.font(
                              color: StarTheme.textMuted,
                              fontSize: 14,
                            ),
                          ),
                        );
                      }

                      return ListView.separated(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 16,
                        ),
                        itemCount: devices.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 14),
                        itemBuilder: (context, index) {
                          final device = devices[index];
                          final deviceId = device['deviceId'] as String? ?? '';
                          final model = device['model'] as String? ?? 'جهاز جوال';
                          final os = device['os'] as String? ?? 'نظام التشغيل';
                          final lastLogin =
                              device['lastLogin'] as String? ?? 'غير محدد';
                          final requestedAt =
                              device['requestedAt'] as String? ?? lastLogin;
                          final isCurrent = deviceId == _currentDeviceId;
                          final isPrimary = device['isPrimary'] == true;
                          final status = (device['status'] as String?) ?? 'approved';
                          final isPending = status == 'pending';
                          final isBlocked = status == 'blocked';
                          final isApproved = status == 'approved';

                          Color borderColor;
                          Color shadowColor;
                          if (isCurrent) {
                            borderColor = StarTheme.primaryBerry.withValues(alpha: 0.35);
                            shadowColor = StarTheme.primaryBerry.withValues(alpha: 0.04);
                          } else if (isPending) {
                            borderColor = const Color(0xFFF59E0B).withValues(alpha: 0.5);
                            shadowColor = const Color(0xFFF59E0B).withValues(alpha: 0.05);
                          } else if (isBlocked) {
                            borderColor = const Color(0xFFE11D48).withValues(alpha: 0.3);
                            shadowColor = const Color(0xFFE11D48).withValues(alpha: 0.03);
                          } else {
                            borderColor = const Color(0xFFE2E8F0);
                            shadowColor = Colors.black.withValues(alpha: 0.02);
                          }

                          return Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: borderColor,
                                width: (isCurrent || isPending) ? 1.5 : 1.0,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: shadowColor,
                                  blurRadius: 12,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: 48,
                                      height: 48,
                                      decoration: BoxDecoration(
                                        color: isBlocked
                                            ? const Color(0xFFE11D48)
                                            : isPending
                                                ? const Color(0xFFF59E0B)
                                                : isCurrent
                                                    ? StarTheme.primaryBerry
                                                    : const Color(0xFF64748B),
                                        borderRadius:
                                            BorderRadius.circular(14),
                                      ),
                                      child: Icon(
                                        isBlocked
                                            ? Icons.block_rounded
                                            : isPending
                                                ? Icons.pending_actions_rounded
                                                : Icons.phone_android_rounded,
                                        color: Colors.white,
                                        size: 26,
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            model,
                                            style: StarTheme.font(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w900,
                                              color: StarTheme.textDark,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 5),
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 4,
                                            children: [
                                              if (isPrimary)
                                                Container(
                                                  padding: const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 2.5,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: StarTheme.primaryBerry.withValues(alpha: 0.1),
                                                    borderRadius:
                                                        BorderRadius.circular(6),
                                                  ),
                                                  child: Text(
                                                    'الجهاز الرئيسي',
                                                    style: StarTheme.font(
                                                      fontSize: 11,
                                                      fontWeight: FontWeight.w700,
                                                      color: StarTheme.primaryBerry,
                                                    ),
                                                  ),
                                                )
                                              else
                                                Container(
                                                  padding: const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 2.5,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: const Color(0xFFF1F5F9),
                                                    borderRadius:
                                                        BorderRadius.circular(6),
                                                  ),
                                                  child: Text(
                                                    isApproved
                                                        ? 'جهاز مصرح به'
                                                        : isPending
                                                            ? 'طلب اعتماد جديد'
                                                            : 'جهاز محظور',
                                                    style: StarTheme.font(
                                                      fontSize: 11,
                                                      fontWeight: FontWeight.w600,
                                                      color: const Color(0xFF475569),
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            os,
                                            style: StarTheme.font(
                                              fontSize: 12,
                                              color: StarTheme.textMuted,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isBlocked
                                            ? const Color(0xFFFFF1F2)
                                            : isPending
                                                ? const Color(0xFFFFFBEB)
                                                : const Color(0xFFECFDF5),
                                        borderRadius:
                                            BorderRadius.circular(10),
                                        border: Border.all(
                                          color: isBlocked
                                              ? const Color(0xFFFECDD3)
                                              : isPending
                                                  ? const Color(0xFFFDE68A)
                                                  : const Color(0xFFA7F3D0),
                                        ),
                                      ),
                                      child: Text(
                                        isBlocked
                                            ? 'محظور'
                                            : isPending
                                                ? 'قيد الاعتماد'
                                                : isCurrent
                                                    ? 'نشط حالياً'
                                                    : 'مصرح به',
                                        style: StarTheme.font(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.bold,
                                          color: isBlocked
                                              ? const Color(0xFFE11D48)
                                              : isPending
                                                  ? const Color(0xFFD97706)
                                                  : const Color(0xFF059669),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                const Divider(
                                    height: 1, color: Color(0xFFF1F5F9)),
                                const SizedBox(height: 10),

                                if (isPending) ...[
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    margin: const EdgeInsets.only(bottom: 10),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFFBEB),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: const Color(0xFFFEF3C7)),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.info_outline_rounded,
                                          size: 16,
                                          color: Color(0xFFD97706),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            'حاول هذا الجهاز الدخول لحسابك في $requestedAt. يرجى اختيار الإجراء المناسب:',
                                            style: StarTheme.font(
                                              fontSize: 11.5,
                                              height: 1.4,
                                              color: const Color(0xFF92400E),
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: ElevatedButton.icon(
                                          onPressed: () => _handleApproveDevice(
                                            uid,
                                            deviceId,
                                            model,
                                          ),
                                          icon: const Icon(
                                            Icons.check_circle_outline_rounded,
                                            size: 18,
                                            color: Colors.white,
                                          ),
                                          label: Text(
                                            'موافق',
                                            style: StarTheme.font(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w800,
                                              color: Colors.white,
                                            ),
                                          ),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: const Color(0xFF059669),
                                            foregroundColor: Colors.white,
                                            elevation: 0,
                                            padding: const EdgeInsets.symmetric(vertical: 10),
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: ElevatedButton.icon(
                                          onPressed: () => _handleBlockDevice(
                                            uid,
                                            deviceId,
                                            model,
                                          ),
                                          icon: const Icon(
                                            Icons.block_rounded,
                                            size: 18,
                                            color: Colors.white,
                                          ),
                                          label: Text(
                                            'حظر',
                                            style: StarTheme.font(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w800,
                                              color: Colors.white,
                                            ),
                                          ),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: const Color(0xFFE11D48),
                                            foregroundColor: Colors.white,
                                            elevation: 0,
                                            padding: const EdgeInsets.symmetric(vertical: 10),
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                ],

                                Row(
                                  children: [
                                    const Icon(
                                      Icons.access_time_rounded,
                                      size: 15,
                                      color: Color(0xFF94A3B8),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        isPending
                                            ? 'وقت محاولة الدخول: $requestedAt'
                                            : 'آخر تسجيل دخول: $lastLogin',
                                        style: StarTheme.font(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: const Color(0xFF64748B),
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    if (isBlocked) ...[
                                      InkWell(
                                        onTap: () => _handleApproveDevice(
                                          uid,
                                          deviceId,
                                          model,
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 5,
                                          ),
                                          margin: const EdgeInsets.only(left: 6),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFECFDF5),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            border: Border.all(
                                              color: const Color(0xFFA7F3D0),
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                Icons.lock_open_rounded,
                                                color: Color(0xFF059669),
                                                size: 14,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                'إلغاء الحظر',
                                                style: StarTheme.font(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.bold,
                                                  color: const Color(0xFF059669),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                    InkWell(
                                      onTap: () => _confirmDeleteDevice(
                                        device,
                                        isCurrent: isCurrent,
                                        uid: uid,
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFFF1F2),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          border: Border.all(
                                            color: const Color(0xFFFECDD3),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.delete_outline_rounded,
                                              color: Color(0xFFE11D48),
                                              size: 15,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              'حذف',
                                              style: StarTheme.font(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.bold,
                                                color: const Color(0xFFE11D48),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
      ),
    );
  }
}
