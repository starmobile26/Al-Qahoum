import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:myapp/services/auth_service.dart';
import 'package:myapp/services/local_network_service.dart';
import 'package:myapp/services/notification_service.dart';
import 'package:myapp/screens/network_withdrawals_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:myapp/theme/star_theme.dart';
import 'package:myapp/utils/yemen_locations.dart';
import 'package:myapp/utils/app_loading_overlay.dart';
import 'package:myapp/utils/app_toast.dart';

class AddNetworkScreen extends StatefulWidget {
  const AddNetworkScreen({super.key});

  @override
  State<AddNetworkScreen> createState() => _AddNetworkScreenState();
}

class _AddNetworkScreenState extends State<AddNetworkScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _networkNameController = TextEditingController();
  final _neighborhoodController = TextEditingController();

  String? _selectedGovernorate;
  String? _selectedCity;
  bool _isSubmitting = false;

  late TabController _dashboardTabController;
  String _cardFilter = 'all'; // 'all', 'available', 'sold'
  final _searchCardController = TextEditingController();
  String _searchCardQuery = '';

  @override
  void initState() {
    super.initState();
    _dashboardTabController = TabController(length: 4, vsync: this);
    final currentUid = AuthService.instance.currentUser?.uid;
    if (currentUid != null && currentUid.isNotEmpty) {
      unawaited(LocalNetworkService.instance
          .reconcileOwnerUncreditedSales(currentUid));
    }
    _searchCardController.addListener(() {
      if (mounted) {
        setState(() {
          _searchCardQuery = _searchCardController.text.trim();
        });
      }
    });
  }

  @override
  void dispose() {
    _networkNameController.dispose();
    _neighborhoodController.dispose();
    _searchCardController.dispose();
    _dashboardTabController.dispose();
    super.dispose();
  }

  Future<void> _notifyApprovalOnce(
      String uid, Map<String, dynamic> data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = 'notified_approval_${data['networkId'] ?? uid}';
      if (!(prefs.getBool(key) ?? false)) {
        await prefs.setBool(key, true);
        final netName = data['networkName'] ?? data['name'] ?? 'شبكتك';
        await NotificationService.instance.notifyNetworkApproved(
          uid,
          networkName: netName.toString(),
        );
      }
    } catch (_) {}
  }

  Future<void> _openLocationPicker({required bool isGovernorate}) async {
    final items = isGovernorate
        ? yemenGovernorates.keys.toList()
        : (_selectedGovernorate != null &&
                yemenGovernorates[_selectedGovernorate] != null
            ? yemenGovernorates[_selectedGovernorate]!.toSet().toList()
            : <String>[]);

    if (!isGovernorate && _selectedGovernorate == null) {
      AppToast.show(context, 'يرجى اختيار المحافظة أولاً', isError: true);
      return;
    }

    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _LocationPickerSheet(
        title: isGovernorate ? 'اختر المحافظة' : 'اختر المدينة',
        items: items,
        currentValue: isGovernorate ? _selectedGovernorate : _selectedCity,
      ),
    );

    if (selected != null && mounted) {
      setState(() {
        if (isGovernorate) {
          if (_selectedGovernorate != selected) {
            _selectedGovernorate = selected;
            _selectedCity = null;
          }
        } else {
          _selectedCity = selected;
        }
      });
    }
  }

  Future<void> _handleInitialSubmit(String uid) async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedGovernorate == null || _selectedCity == null) {
      AppToast.show(context, 'يرجى اختيار المحافظة والمدينة', isError: true);
      return;
    }

    final networkName = _networkNameController.text.trim();
    final governorate = _selectedGovernorate!;
    final city = _selectedCity!;
    final neighborhood = _neighborhoodController.text.trim();

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x99000000),
      builder: (ctx) => _NetworkConfirmationSheet(
        networkName: networkName,
        governorate: governorate,
        city: city,
        neighborhood: neighborhood,
        cost: '0 ر.ي (مجاناً)',
        onCancel: () => Navigator.pop(ctx, false),
        onConfirm: () => Navigator.pop(ctx, true),
      ),
    );

    if (confirmed == true && mounted) {
      setState(() => _isSubmitting = true);
      AppLoadingOverlay.show(context, message: 'جاري تقديم الطلب...');
      try {
        await LocalNetworkService.instance.submitNetworkRequest(
          uid: uid,
          networkName: networkName,
          governorate: governorate,
          city: city,
          neighborhood: neighborhood,
        );
        if (mounted) {
          AppLoadingOverlay.hide(context);
          setState(() => _isSubmitting = false);
          _showSuccessDialog();
        }
      } catch (e) {
        if (mounted) {
          AppLoadingOverlay.hide(context);
          setState(() => _isSubmitting = false);
          AppToast.show(context, 'حدث خطأ أثناء تقديم الطلب: $e', isError: true);
        }
      }
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Dialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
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
                    color: const Color(0xFF10B981).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(
                    Icons.check_circle_rounded,
                    color: Color(0xFF10B981),
                    size: 36,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'تم تأكيد طلبك بنجاح',
                  style: StarTheme.font(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: StarTheme.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'تم إرسال بيانات شبكتك للمراجعة. ستظهر الشبكة بحالة قيد الانتظار حتى تتم الموافقة عليها من الإدارة.',
                  textAlign: TextAlign.center,
                  style: StarTheme.font(
                    fontSize: 13,
                    color: StarTheme.textMuted,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: StarTheme.primaryBerry,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => Navigator.pop(ctx),
                    child: Text('حسناً',
                        style: StarTheme.font(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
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
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: StarTheme.textDark, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            'إدارة الشبكة',
            style: StarTheme.font(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: StarTheme.textDark,
            ),
          ),
        ),
        body: uid == null
            ? Center(
                child: Text(
                  'يرجى تسجيل الدخول أولاً',
                  style: StarTheme.font(color: StarTheme.textMuted),
                ),
              )
            : StreamBuilder<DocumentSnapshot<Map<String, dynamic>>?>(
                stream: LocalNetworkService.instance.watchMyNetwork(uid),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(
                          color: StarTheme.primaryBerry),
                    );
                  }

                  final data = snapshot.data?.data();
                  if (data == null) {
                    return _buildApplicationForm(uid);
                  }

                  final status =
                      data['status']?.toString().trim().toLowerCase() ??
                          'pending';
                  final isApproved = status == 'approved' ||
                      status == 'مقبول' ||
                      status == 'ناجحة' ||
                      status == 'موافق' ||
                      status == 'نشطة';

                  if (isApproved) {
                    _notifyApprovalOnce(uid, data);
                    return _buildDashboard(uid, data);
                  } else if (status == 'rejected' || status == 'مرفوض') {
                    return _buildRejectedState(data, uid);
                  } else {
                    return _buildPendingState(data);
                  }
                },
              ),
      ),
    );
  }

  Widget _buildApplicationForm(String uid) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [StarTheme.primaryBerry, Color(0xFF9F1239)],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: StarTheme.primaryBerry.withValues(alpha: 0.2),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.cell_tower_rounded,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'أضف شبكتك المحلية مجاناً',
                          style: StarTheme.font(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'اعرض كروت شبكتك لآلاف العملاء في منطقتك بكل سهولة وبدون أي رسوم اشتراك.',
                          style: StarTheme.font(
                            fontSize: 12,
                            color: Colors.white.withValues(alpha: 0.9),
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            Text(
              'معلومات الشبكة',
              style: StarTheme.font(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: StarTheme.textDark,
              ),
            ),
            const SizedBox(height: 12),

            _buildFieldLabel('اسم الشبكة *'),
            TextFormField(
              controller: _networkNameController,
              decoration: _inputDecoration(
                hint: 'مثال: شبكة النور اللاسلكية',
                icon: Icons.wifi_rounded,
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'يرجى كتابة اسم الشبكة'
                  : null,
            ),
            const SizedBox(height: 16),

            _buildFieldLabel('المحافظة *'),
            _buildSelectorTile(
              text: _selectedGovernorate ?? 'اختر المحافظة',
              isSelected: _selectedGovernorate != null,
              onTap: () => _openLocationPicker(isGovernorate: true),
              icon: Icons.map_outlined,
            ),
            const SizedBox(height: 16),

            _buildFieldLabel('المدينة / المديرية *'),
            _buildSelectorTile(
              text: _selectedCity ?? 'اختر المدينة',
              isSelected: _selectedCity != null,
              onTap: () => _openLocationPicker(isGovernorate: false),
              icon: Icons.location_city_rounded,
            ),
            const SizedBox(height: 16),

            _buildFieldLabel('الحي / الحارة (كتابة يدوية) *'),
            TextFormField(
              controller: _neighborhoodController,
              decoration: _inputDecoration(
                hint: 'اكتب الحي (مثال: حي السلام - جوار مسجد التقوى)',
                icon: Icons.signpost_outlined,
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'يرجى كتابة اسم الحي'
                  : null,
            ),
            const SizedBox(height: 32),

            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: StarTheme.primaryBerry,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed:
                    _isSubmitting ? null : () => _handleInitialSubmit(uid),
                child: Text(
                  'تقديم الطلب',
                  style: StarTheme.font(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildPendingState(Map<String, dynamic> data) {
    final networkName = data['networkName'] ?? data['name'] ?? 'الشبكة';
    final location = data['location'] ??
        '${data['governorate'] ?? ''} - ${data['city'] ?? ''} - ${data['neighborhood'] ?? ''}';
    final createdAt = data['createdAt'];
    String dateStr = 'اليوم';
    if (createdAt is Timestamp) {
      dateStr = DateFormat('hh:mm d/M/yyyy').format(createdAt.toDate());
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Column(
        children: [
          const SizedBox(height: 20),
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: const Color(0xFFFEF3C7),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFFDE68A), width: 2),
            ),
            child: const Icon(
              Icons.hourglass_top_rounded,
              color: Color(0xFFD97706),
              size: 40,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'طلبك قيد الانتظار',
            style: StarTheme.font(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: StarTheme.textDark,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'تم استلام طلب إضافة شبكتك بنجاح، ويقوم فريق الإدارة بمراجعته الآن. ستظهر لوحة التحكم مباشرة فور الموافقة.',
            textAlign: TextAlign.center,
            style: StarTheme.font(
              fontSize: 13,
              color: StarTheme.textMuted,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 28),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                _buildInfoRow('اسم الشبكة', networkName),
                const Divider(height: 20, color: Color(0xFFF1F5F9)),
                _buildInfoRow('الموقع', location),
                const Divider(height: 20, color: Color(0xFFF1F5F9)),
                _buildInfoRow('تاريخ التقديم', dateStr),
                const Divider(height: 20, color: Color(0xFFF1F5F9)),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('الحالة',
                        style: StarTheme.font(
                            fontSize: 13, color: StarTheme.textMuted)),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'قيد الانتظار ⏳',
                        style: StarTheme.font(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFFB45309),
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

  Widget _buildRejectedState(Map<String, dynamic> data, String uid) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.cancel_rounded, color: Colors.red, size: 64),
            const SizedBox(height: 16),
            Text(
              'تم رفض الطلب',
              style: StarTheme.font(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'عذراً، لم يتم قبول بيانات الشبكة. يمكنك إعادة التقديم بمعلومات صحيحة.',
              textAlign: TextAlign.center,
              style: StarTheme.font(color: StarTheme.textMuted),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () async {
                await FirebaseFirestore.instance
                    .collection('users')
                    .doc(uid)
                    .collection('local_networks')
                    .doc(uid)
                    .delete();
              },
              child: Text('إعادة التقديم الآن', style: StarTheme.font()),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboard(String uid, Map<String, dynamic> networkData) {
    final networkName =
        networkData['networkName'] ?? networkData['name'] ?? 'شبكتي';
    final location = networkData['location'] ??
        '${networkData['governorate'] ?? ''} - ${networkData['city'] ?? ''} - ${networkData['neighborhood'] ?? ''}';
    final categories = List<Map<String, dynamic>>.from(
      (networkData['categories'] as List? ?? [])
          .map((item) => Map<String, dynamic>.from(item as Map)),
    );
    final isSalesPaused = networkData['isSalesPaused'] == true;

    return StreamBuilder<Map<String, dynamic>>(
      stream: AuthService.instance.watchProfile(),
      builder: (context, userSnapshot) {
        final userProfile = userSnapshot.data ?? {};
        final double currentBalance =
            (userProfile['balance'] as num?)?.toDouble() ?? 0.0;

        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>?>(
          stream: LocalNetworkService.instance.watchNetworkCards(uid),
          builder: (context, cardsSnapshot) {
            final cardsData = cardsSnapshot.data?.data();
            final rawCards = cardsData?['cards'] as List? ?? [];
            final List<Map<String, dynamic>> cards = rawCards
                .map((c) => Map<String, dynamic>.from(c as Map))
                .toList();

            final availableCards = cards
                .where((c) => c['u'] != true && c['isUsed'] != true)
                .toList();
            final soldCards = cards
                .where((c) => c['u'] == true || c['isUsed'] == true)
                .toList();

            soldCards.sort((a, b) {
              final aDate = a['soldAt']?.toString() ?? '';
              final bDate = b['soldAt']?.toString() ?? '';
              return bDate.compareTo(aDate);
            });

            final num totalSalesAmount = soldCards.fold<num>(
              0,
              (acc, c) => acc + (((c['p'] ?? c['price']) as num? ?? 0) * 0.90),
            );

            return Column(
              children: [
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                  padding: const EdgeInsets.all(16),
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
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.25),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFB20443).withValues(alpha: 0.35),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.3)),
                            ),
                            child: const Icon(
                              Icons.cell_tower_rounded,
                              color: Colors.white,
                              size: 30,
                            ),
                          ),
                          const SizedBox(width: 14),

                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  networkName,
                                  style: StarTheme.font(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                    height: 1.2,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 5),
                                Row(
                                  children: [
                                    const Icon(Icons.location_on_rounded,
                                        size: 14, color: Colors.white70),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        location,
                                        style: StarTheme.font(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white
                                              .withValues(alpha: 0.9),
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () => _showEditNetworkInfoSheet(
                                  uid, networkName, location),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.22),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                      color:
                                          Colors.white.withValues(alpha: 0.35)),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.edit_rounded,
                                        color: Colors.white, size: 15),
                                    const SizedBox(width: 4),
                                    Text(
                                      'تعديل',
                                      style: StarTheme.font(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 14),
                      Container(
                        height: 1,
                        color: Colors.white.withValues(alpha: 0.15),
                      ),
                      const SizedBox(height: 10),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(
                                isSalesPaused
                                    ? Icons.pause_circle_filled_rounded
                                    : Icons.play_circle_fill_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                isSalesPaused
                                    ? 'البيع متوقف مؤقتاً (وضع الصيانة)'
                                    : 'مبيعات الكروت متاحة لجميع العملاء',
                                style: StarTheme.font(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                          Switch(
                            value: !isSalesPaused,
                            activeThumbColor: Colors.white,
                            activeTrackColor:
                                Colors.white.withValues(alpha: 0.35),
                            inactiveThumbColor: Colors.white70,
                            inactiveTrackColor:
                                Colors.white.withValues(alpha: 0.15),
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            onChanged: (val) async {
                              final shouldPause = !val;
                              await LocalNetworkService.instance
                                  .updateSalesStatus(uid, shouldPause);
                              if (context.mounted) {
                                AppToast.show(
                                  context,
                                  shouldPause
                                      ? 'تم إيقاف بيع الكروت مؤقتاً (وضع الصيانة)'
                                      : 'تم استئناف البيع بنجاح وأصبحت الشبكة متاحة للعملاء',
                                  isError: shouldPause,
                                );
                              }
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                  child: Row(
                    children: [
                      _buildExecutiveKpiCard(
                        title: 'سحب الرصيد',
                        value:
                            '${NumberFormat('#,###').format(currentBalance)} ر.ي',
                        icon: Icons.account_balance_wallet_rounded,
                        accentColor: const Color(0xFFD97706),
                        bgColor: const Color(0xFFFFFBEB),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => NetworkWithdrawalsScreen(
                                networkName: networkName,
                                totalSales: currentBalance,
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 8),
                      _buildExecutiveKpiCard(
                        title: 'الكروت المتاحة',
                        value: '${availableCards.length}',
                        icon: Icons.check_circle_rounded,
                        accentColor: const Color(0xFF059669),
                        bgColor: const Color(0xFFECFDF5),
                      ),
                      const SizedBox(width: 8),
                      _buildExecutiveKpiCard(
                        title: 'الكروت المباعة',
                        value: '${soldCards.length}',
                        icon: Icons.shopping_bag_rounded,
                        accentColor: const Color(0xFF2563EB),
                        bgColor: const Color(0xFFEFF6FF),
                      ),
                      const SizedBox(width: 8),
                      _buildExecutiveKpiCard(
                        title: 'فئات الشبكة',
                        value: '${categories.length}',
                        icon: Icons.layers_rounded,
                        accentColor: StarTheme.primaryBerry,
                        bgColor: const Color(0xFFFDF2F8),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0).withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: TabBar(
                    controller: _dashboardTabController,
                    indicator: BoxDecoration(
                      color: StarTheme.primaryBerry,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: StarTheme.primaryBerry.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    indicatorSize: TabBarIndicatorSize.tab,
                    labelColor: Colors.white,
                    unselectedLabelColor: const Color(0xFF475569),
                    labelStyle: StarTheme.font(
                        fontSize: 12.5, fontWeight: FontWeight.bold),
                    unselectedLabelStyle: StarTheme.font(
                        fontSize: 12, fontWeight: FontWeight.w600),
                    tabs: const [
                      Tab(
                        icon: Icon(Icons.confirmation_number_rounded, size: 17),
                        text: 'الكروت',
                      ),
                      Tab(
                        icon: Icon(Icons.category_rounded, size: 17),
                        text: 'الفئات',
                      ),
                      Tab(
                        icon: Icon(Icons.receipt_long_rounded, size: 17),
                        text: 'المبيعات',
                      ),
                      Tab(
                        icon: Icon(Icons.settings_rounded, size: 17),
                        text: 'الإعدادات',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),

                Expanded(
                  child: TabBarView(
                    controller: _dashboardTabController,
                    children: [
                      _buildCardsTab(uid, categories, cards,
                          availableCards.length, soldCards.length),
                      _buildCategoriesTab(uid, categories, cards),
                      _buildSalesLogTab(
                          soldCards, totalSalesAmount, categories),
                      _buildSettingsTab(uid, networkData, isSalesPaused),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildCardsTab(
    String uid,
    List<Map<String, dynamic>> categories,
    List<Map<String, dynamic>> cards,
    int availableCount,
    int soldCount,
  ) {
    final availableOnlyCards =
        cards.where((c) => c['u'] != true && c['isUsed'] != true).toList();

    List<Map<String, dynamic>> filteredCards = availableOnlyCards.where((c) {
      if (_cardFilter == 'all') return true;
      final catId = (c['cat'] ?? c['categoryId'] ?? '').toString();
      return catId == _cardFilter;
    }).toList();

    if (_searchCardQuery.isNotEmpty) {
      filteredCards = filteredCards.where((c) {
        final cardNo = (c['c'] ?? c['cardNo'] ?? '').toString();
        return cardNo.contains(_searchCardQuery);
      }).toList();
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Container(
          width: double.infinity,
          height: 52,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [StarTheme.primaryBerry, Color(0xFF9F1239)],
              begin: Alignment.centerRight,
              end: Alignment.centerLeft,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: StarTheme.primaryBerry.withValues(alpha: 0.3),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: categories.isEmpty
                  ? () {
                      AppToast.show(
                        context,
                        'يرجى إضافة فئة كروت أولاً قبل شحن الكروت',
                        isError: true,
                      );
                    }
                  : () => _showAddCardsSheet(uid, categories),
              borderRadius: BorderRadius.circular(16),
              child: Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.playlist_add_rounded,
                        color: Colors.white, size: 24),
                    const SizedBox(width: 8),
                    Text(
                      'شحن وتغذية كروت جديدة (لصق مجمّع)',
                      style: StarTheme.font(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),

        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: TextField(
            controller: _searchCardController,
            decoration: InputDecoration(
              hintText: 'ابحث برقم الكرت...',
              hintStyle:
                  StarTheme.font(fontSize: 13, color: const Color(0xFF94A3B8)),
              prefixIcon: const Icon(Icons.search_rounded,
                  color: Color(0xFF64748B), size: 20),
              suffixIcon: _searchCardQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () => _searchCardController.clear(),
                    )
                  : null,
              border: InputBorder.none,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
          ),
        ),
        const SizedBox(height: 10),

        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: [
              _buildFilterChip('الكل (${availableOnlyCards.length})', 'all'),
              const SizedBox(width: 8),
              ...categories.map((cat) {
                final catId = (cat['id'] ?? '').toString();
                final catName = (cat['name'] ?? 'فئة').toString();
                final countInCat = availableOnlyCards.where((c) {
                  final cCatId = (c['cat'] ?? c['categoryId'] ?? '').toString();
                  return cCatId == catId;
                }).length;
                return Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: _buildFilterChip('$catName ($countInCat)', catId),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 12),

        if (filteredCards.isEmpty)
          Container(
            padding: const EdgeInsets.all(32),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.inventory_2_outlined,
                  size: 44,
                  color: const Color(0xFF94A3B8),
                ),
                const SizedBox(height: 10),
                Text(
                  _searchCardQuery.isNotEmpty
                      ? 'لا توجد كروت مطابقة لبحثك'
                      : 'لا توجد كروت متاحة في هذه الفئة حالياً',
                  style: StarTheme.font(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: StarTheme.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'اضغط على زر "شحن وتغذية كروت جديدة" لإضافة دفعات كروت بكل سهولة.',
                  textAlign: TextAlign.center,
                  style:
                      StarTheme.font(fontSize: 12, color: StarTheme.textMuted),
                ),
              ],
            ),
          )
        else
          ...filteredCards.reversed.take(150).map((card) {
            final cardNo = (card['c'] ?? card['cardNo'] ?? '').toString();
            final catId = (card['cat'] ?? card['categoryId'] ?? '').toString();
            final isUsed = card['u'] == true || card['isUsed'] == true;
            final price = card['p'] ?? card['price'] ?? 0;
            final cat = categories.firstWhere(
              (c) => c['id'].toString() == catId,
              orElse: () => {'name': card['categoryName'] ?? 'فئة'},
            );
            final catName = cat['name']?.toString() ?? 'فئة';

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isUsed
                      ? const Color(0xFFE2E8F0)
                      : const Color(0xFFCBD5E1),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: isUsed
                          ? const Color(0xFFF1F5F9)
                          : const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      isUsed
                          ? Icons.check_circle_rounded
                          : Icons.wifi_protected_setup_rounded,
                      color: isUsed
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF059669),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              cardNo,
                              style: StarTheme.font(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: isUsed
                                    ? const Color(0xFF64748B)
                                    : StarTheme.textDark,
                                letterSpacing: 1.2,
                              ),
                            ),
                            const SizedBox(width: 8),
                            InkWell(
                              onTap: () {
                                Clipboard.setData(ClipboardData(text: cardNo));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('تم نسخ رقم الكرت: $cardNo',
                                        style: StarTheme.font()),
                                    duration: const Duration(seconds: 1),
                                  ),
                                );
                              },
                              borderRadius: BorderRadius.circular(6),
                              child: const Padding(
                                padding: EdgeInsets.all(3),
                                child: Icon(Icons.copy_rounded,
                                    size: 15, color: Color(0xFF94A3B8)),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                catName,
                                style: StarTheme.font(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF475569)),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '$price ر.ي',
                              style: StarTheme.font(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w900,
                                  color: StarTheme.primaryBerry),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: isUsed
                          ? const Color(0xFFF1F5F9)
                          : const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isUsed
                            ? const Color(0xFFE2E8F0)
                            : const Color(0xFFA7F3D0),
                      ),
                    ),
                    child: Text(
                      isUsed ? 'تم البيع' : 'جاهز للبيع',
                      style: StarTheme.font(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: isUsed
                            ? const Color(0xFF64748B)
                            : const Color(0xFF059669),
                      ),
                    ),
                  ),

                  if (!isUsed) ...[
                    const SizedBox(width: 6),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded,
                          color: Color(0xFFE11D48), size: 20),
                      tooltip: 'حذف الكرت',
                      onPressed: () => _confirmDeleteCard(uid, cardNo),
                    ),
                  ],
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildCategoriesTab(
    String uid,
    List<Map<String, dynamic>> categories,
    List<Map<String, dynamic>> cards,
  ) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'فئات كروت الشبكة والأسعار',
                  style: StarTheme.font(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: StarTheme.textDark,
                  ),
                ),
                Text(
                  'مستويات المخزون وحالة التوفر لكل فئة',
                  style: StarTheme.font(
                      fontSize: 11.5, color: StarTheme.textMuted),
                ),
              ],
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: StarTheme.primaryBerry,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              ),
              onPressed: () => _showAddCategorySheet(uid),
              icon: const Icon(Icons.add_rounded, size: 19),
              label: Text('إضافة فئة',
                  style: StarTheme.font(
                      fontSize: 13, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (categories.isEmpty)
          Container(
            padding: const EdgeInsets.all(32),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                const Icon(Icons.layers_clear_outlined,
                    size: 48, color: Color(0xFF94A3B8)),
                const SizedBox(height: 12),
                Text(
                  'لم تقم بإضافة أي فئة كروت حتى الآن',
                  style: StarTheme.font(
                      fontSize: 15,
                      color: StarTheme.textDark,
                      fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  'أضف الفئات وأسعارها (مثل أبو 100، أبو 200، أبو 500) لتتمكن من شحن الكروت وبيعها للعملاء.',
                  textAlign: TextAlign.center,
                  style: StarTheme.font(
                      fontSize: 12.5, color: StarTheme.textMuted, height: 1.4),
                ),
              ],
            ),
          )
        else
          ...categories.map((cat) {
            final catId = cat['id']?.toString() ?? '';
            final name = cat['name']?.toString() ?? '';
            final price = cat['price'] ?? 0;
            final validity = cat['validity']?.toString() ?? '';
            final notes = cat['notes']?.toString() ?? '';

            final availableForCat = cards.where((c) {
              final matchesCat =
                  (c['cat'] ?? c['categoryId'])?.toString() == catId;
              final isAvail = c['u'] != true && c['isUsed'] != true;
              return matchesCat && isAvail;
            }).length;

            final soldForCat = cards.where((c) {
              final matchesCat =
                  (c['cat'] ?? c['categoryId'])?.toString() == catId;
              final isSold = c['u'] == true || c['isUsed'] == true;
              return matchesCat && isSold;
            }).length;

            final isStockEmpty = availableForCat == 0;
            final isStockLow = availableForCat > 0 && availableForCat <= 5;

            final stockBadgeColor = isStockEmpty
                ? const Color(0xFFEF4444)
                : (isStockLow
                    ? const Color(0xFFF59E0B)
                    : const Color(0xFF10B981));
            final stockBadgeBg = isStockEmpty
                ? const Color(0xFFFEF2F2)
                : (isStockLow
                    ? const Color(0xFFFFFBEB)
                    : const Color(0xFFECFDF5));
            final stockBadgeText = isStockEmpty
                ? 'نفذ المخزون (0 كرت)'
                : (isStockLow
                    ? 'مخزون منخفض ($availableForCat كروت)'
                    : 'متوفر ($availableForCat كرت)');

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isStockEmpty
                      ? const Color(0xFFFECACA)
                      : const Color(0xFFE2E8F0),
                  width: isStockEmpty ? 1.4 : 1.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: StarTheme.primaryBerry.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                              color: StarTheme.primaryBerry
                                  .withValues(alpha: 0.2)),
                        ),
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '$price',
                                style: StarTheme.font(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: StarTheme.primaryBerry,
                                ),
                              ),
                              Text(
                                'ر.ي',
                                style: StarTheme.font(
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  color: StarTheme.primaryBerry,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),

                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    name,
                                    style: StarTheme.font(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900,
                                      color: StarTheme.textDark,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: stockBadgeBg,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                        color: stockBadgeColor.withValues(
                                            alpha: 0.4)),
                                  ),
                                  child: Text(
                                    stockBadgeText,
                                    style: StarTheme.font(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.bold,
                                      color: stockBadgeColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                if (validity.isNotEmpty) ...[
                                  Icon(Icons.timer_outlined,
                                      size: 14, color: Colors.grey[600]),
                                  const SizedBox(width: 4),
                                  Text(validity,
                                      style: StarTheme.font(
                                          fontSize: 12,
                                          color: StarTheme.textMuted)),
                                  const SizedBox(width: 10),
                                ],
                                if (notes.isNotEmpty)
                                  Flexible(
                                    child: Text(
                                      notes,
                                      style: StarTheme.font(
                                          fontSize: 11.5,
                                          color: const Color(0xFF64748B)),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit_rounded, color: StarTheme.primaryBerry, size: 20),
                            tooltip: 'تعديل الفئة',
                            onPressed: () => _showEditCategorySheet(uid, cat),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFE11D48), size: 20),
                            tooltip: 'حذف الفئة',
                            onPressed: () => _confirmDeleteCategory(uid, catId, name),
                          ),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),
                  Container(height: 1, color: const Color(0xFFF1F5F9)),
                  const SizedBox(height: 10),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.bar_chart_rounded,
                              size: 16, color: Colors.grey.shade500),
                          const SizedBox(width: 4),
                          Text(
                            'المباع: $soldForCat كرت',
                            style: StarTheme.font(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: StarTheme.textMuted),
                          ),
                        ],
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: StarTheme.primaryBerry,
                          side: const BorderSide(
                              color: StarTheme.primaryBerry, width: 1.2),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () => _showAddCardsSheet(uid, categories,
                            preselectedCatId: catId),
                        icon: const Icon(Icons.add_circle_outline_rounded,
                            size: 16),
                        label: Text('تغذية هذه الفئة',
                            style: StarTheme.font(
                                fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildSalesLogTab(
    List<Map<String, dynamic>> soldCards,
    num totalSalesAmount,
    List<Map<String, dynamic>> categories,
  ) {
    final Map<String, List<Map<String, dynamic>>> groupedByCategory = {};
    for (final card in soldCards) {
      final catId = (card['cat'] ?? card['categoryId'] ?? '').toString();
      final cat = categories.firstWhere(
        (c) => c['id'].toString() == catId,
        orElse: () => {'name': card['categoryName'] ?? 'فئة عامة'},
      );
      final catName =
          (card['categoryName'] ?? cat['name'] ?? 'فئة عامة').toString();
      groupedByCategory.putIfAbsent(catName, () => []).add(card);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F172A).withValues(alpha: 0.25),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'إجمالي مبيعات كروت الشبكة',
                    style: StarTheme.font(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: const Color.fromARGB(255, 242, 247, 255),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${NumberFormat('#,###').format(totalSalesAmount)} ر.ي',
                    style: StarTheme.font(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: const Color.fromARGB(255, 255, 251, 252),
                    ),
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border:
                      Border.all(color: Colors.white.withValues(alpha: 0.15)),
                ),
                child: Column(
                  children: [
                    Text(
                      '${soldCards.length}',
                      style: StarTheme.font(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'كرت مباع',
                      style: StarTheme.font(
                        fontSize: 11,
                        color: Colors.white.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        Text(
          'فئات الكروت المباعة (اضغط على الفئة للاستعراض)',
          style: StarTheme.font(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            color: StarTheme.textDark,
          ),
        ),
        const SizedBox(height: 10),

        if (soldCards.isEmpty)
          Container(
            padding: const EdgeInsets.all(32),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                const Icon(Icons.receipt_long_rounded,
                    size: 48, color: Color(0xFF94A3B8)),
                const SizedBox(height: 12),
                Text(
                  'لم يتم تسجيل أي عمليات بيع كروت حتى الآن',
                  style: StarTheme.font(
                      fontSize: 14.5,
                      fontWeight: FontWeight.bold,
                      color: StarTheme.textDark),
                ),
                const SizedBox(height: 4),
                Text(
                  'عندما يشتري أحد العملاء كرت من شبكتك، ستظهر تفاصيل العملية وسعر الكرت وتاريخ الشراء هنا مباشرة.',
                  textAlign: TextAlign.center,
                  style: StarTheme.font(
                      fontSize: 12, color: StarTheme.textMuted, height: 1.4),
                ),
              ],
            ),
          )
        else
          ...groupedByCategory.entries.map((entry) {
            final categoryName = entry.key;
            final categoryCards = entry.value;
            final num catTotal = categoryCards.fold<num>(
              0,
              (acc, c) => acc + (((c['p'] ?? c['price']) as num? ?? 0) * 0.90),
            );

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: ExpansionTile(
                  shape: const Border(),
                  collapsedShape: const Border(),
                  tilePadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  leading: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: StarTheme.primaryBerry.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Center(
                      child: Icon(Icons.style_rounded,
                          color: StarTheme.primaryBerry, size: 22),
                    ),
                  ),
                  title: Row(
                    children: [
                      Text(
                        categoryName,
                        style: StarTheme.font(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: StarTheme.textDark,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${categoryCards.length} مباع',
                          style: StarTheme.font(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF475569),
                          ),
                        ),
                      ),
                    ],
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'الإجمالي: ${NumberFormat('#,###').format(catTotal)} ر.ي',
                      style: StarTheme.font(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF059669),
                      ),
                    ),
                  ),
                  children: [
                    Container(
                      color: const Color(0xFFF8FAFC),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      child: Column(
                        children: categoryCards.map((card) {
                          final cardNo =
                              (card['c'] ?? card['cardNo'] ?? '').toString();
                          final originalPrice = card['p'] ?? card['price'] ?? 0;
                          final num originalPriceNum = originalPrice is num
                              ? originalPrice
                              : (num.tryParse('$originalPrice') ?? 0);
                          final num netPrice = originalPriceNum * 0.90;
                          final soldAtStr = card['soldAt']?.toString() ?? '';
                          String formattedDate = 'مؤخراً';
                          if (soldAtStr.isNotEmpty) {
                            try {
                              final d = DateTime.parse(soldAtStr);
                              formattedDate =
                                  DateFormat('yyyy-MM-dd | hh:mm a').format(d);
                            } catch (_) {}
                          }

                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border:
                                  Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.check_circle_rounded,
                                    color: Color(0xFF059669), size: 18),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Row(
                                            children: [
                                              Text(
                                                cardNo,
                                                style: StarTheme.font(
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w900,
                                                  color: StarTheme.textDark,
                                                  letterSpacing: 1.1,
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              InkWell(
                                                onTap: () {
                                                  Clipboard.setData(
                                                      ClipboardData(
                                                          text: cardNo));
                                                  ScaffoldMessenger.of(context)
                                                      .showSnackBar(
                                                    SnackBar(
                                                      content: Text(
                                                          'تم نسخ رقم الكرت: $cardNo',
                                                          style:
                                                              StarTheme.font()),
                                                      duration: const Duration(
                                                          seconds: 1),
                                                    ),
                                                  );
                                                },
                                                child: const Icon(
                                                    Icons.copy_rounded,
                                                    size: 14,
                                                    color: Color(0xFF94A3B8)),
                                              ),
                                            ],
                                          ),
                                          Text(
                                            '+${NumberFormat('#,###').format(netPrice)} ر.ي',
                                            style: StarTheme.font(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w900,
                                              color: const Color(0xFF059669),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        formattedDate,
                                        style: StarTheme.font(
                                          fontSize: 10.5,
                                          color: const Color(0xFF94A3B8),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildSettingsTab(
      String uid, Map<String, dynamic> networkData, bool isSalesPaused) {
    final networkName =
        networkData['networkName'] ?? networkData['name'] ?? 'شبكتي';
    final governorate = networkData['governorate'] ?? '';
    final city = networkData['city'] ?? '';
    final neighborhood = networkData['neighborhood'] ?? '';
    final ownerName = networkData['ownerName'] ?? '';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isSalesPaused
                              ? const Color(0xFFFFFBEB)
                              : const Color(0xFFECFDF5),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isSalesPaused
                              ? Icons.pause_rounded
                              : Icons.wifi_tethering_rounded,
                          color: isSalesPaused
                              ? const Color(0xFFD97706)
                              : const Color(0xFF059669),
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'حالة بيع الكروت للعملاء',
                        style: StarTheme.font(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: StarTheme.textDark),
                      ),
                    ],
                  ),
                  Switch(
                    value: !isSalesPaused,
                    activeThumbColor: const Color(0xFF10B981),
                    inactiveThumbColor: const Color(0xFFF59E0B),
                    onChanged: (val) async {
                      final shouldPause = !val;
                      await LocalNetworkService.instance
                          .updateSalesStatus(uid, shouldPause);
                      if (mounted) {
                        AppToast.show(
                          context,
                          shouldPause
                              ? 'تم إيقاف البيع وتفعيل وضع الصيانة'
                              : 'تم استئناف البيع للعملاء بنجاح',
                          isError: shouldPause,
                        );
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'يمكنك إيقاف بيع الكروت مؤقتاً عند إجراء صيانة لأجهزة البث أو تحديث الأسعار دون الحاجة لحذف الشبكة.',
                style: StarTheme.font(
                    fontSize: 12, color: StarTheme.textMuted, height: 1.4),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'معلومات الشبكة',
                style: StarTheme.font(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: StarTheme.textDark),
              ),
              const SizedBox(height: 12),
              _buildInfoRow('اسم الشبكة', networkName),
              const Divider(height: 18, color: Color(0xFFF1F5F9)),
              _buildInfoRow('المحافظة', governorate),
              const Divider(height: 18, color: Color(0xFFF1F5F9)),
              _buildInfoRow('المدينة / المديرية', city),
              const Divider(height: 18, color: Color(0xFFF1F5F9)),
              _buildInfoRow('الحي / الحارة', neighborhood),
              const Divider(height: 18, color: Color(0xFFF1F5F9)),
              _buildInfoRow('اسم المالك',
                  ownerName.isNotEmpty ? ownerName : 'مالك الشبكة'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildExecutiveKpiCard({
    required String title,
    required String value,
    required IconData icon,
    required Color accentColor,
    required Color bgColor,
    VoidCallback? onTap,
  }) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: onTap != null
                    ? accentColor.withValues(alpha: 0.35)
                    : const Color(0xFFE2E8F0),
                width: onTap != null ? 1.2 : 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: onTap != null
                      ? accentColor.withValues(alpha: 0.08)
                      : Colors.black.withValues(alpha: 0.02),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: bgColor,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: accentColor, size: 18),
                ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    value,
                    style: StarTheme.font(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: StarTheme.textDark,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: StarTheme.font(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: StarTheme.textMuted,
                        ),
                      ),
                      if (onTap != null) ...[
                        const SizedBox(width: 2),
                        Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 8,
                          color: accentColor,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _cardFilter == value;
    return InkWell(
      onTap: () {
        setState(() => _cardFilter = value);
      },
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? StarTheme.primaryBerry : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color:
                isSelected ? StarTheme.primaryBerry : const Color(0xFFCBD5E1),
          ),
        ),
        child: Text(
          label,
          style: StarTheme.font(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
            color: isSelected ? Colors.white : const Color(0xFF475569),
          ),
        ),
      ),
    );
  }

  void _confirmDeleteCard(String uid, String cardNo) {
    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('حذف الكرت',
              style: StarTheme.font(fontWeight: FontWeight.bold)),
          content: Text('هل أنت متأكد من حذف الكرت ($cardNo) من الشبكة؟',
              style: StarTheme.font()),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('إلغاء', style: StarTheme.font()),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFE11D48)),
              onPressed: () async {
                Navigator.pop(ctx);
                await LocalNetworkService.instance.deleteCard(uid, cardNo);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content: Text('تم حذف الكرت بنجاح',
                            style: StarTheme.font())),
                  );
                }
              },
              child: Text('حذف', style: StarTheme.font(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditNetworkInfoSheet(
      String uid, String currentName, String currentAddress) {
    final nameCtrl = TextEditingController(text: currentName);
    final addressCtrl = TextEditingController(text: currentAddress);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 16),
              Text('تعديل بيانات الشبكة',
                  style: StarTheme.font(
                      fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 14),
              Text('اسم الشبكة',
                  style: StarTheme.font(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: StarTheme.textDark)),
              const SizedBox(height: 6),
              TextField(
                controller: nameCtrl,
                decoration: _inputDecoration(hint: 'اسم الشبكة'),
              ),
              const SizedBox(height: 12),
              Text('العنوان / الحي / الموقع',
                  style: StarTheme.font(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: StarTheme.textDark)),
              const SizedBox(height: 6),
              TextField(
                controller: addressCtrl,
                decoration:
                    _inputDecoration(hint: 'مثال: المكلا - فوه - خلف المحطة'),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                      backgroundColor: StarTheme.primaryBerry),
                  onPressed: () async {
                    final newName = nameCtrl.text.trim();
                    final newAddress = addressCtrl.text.trim();
                    if (newName.isEmpty) {
                      AppToast.show(context, 'يرجى إدخال اسم الشبكة', isError: true);
                      return;
                    }
                    Navigator.pop(ctx);
                    try {
                      await LocalNetworkService.instance.updateNetworkInfo(
                        uid,
                        name: newName,
                        address: newAddress,
                      );
                      if (mounted) {
                        AppToast.show(context, 'تم تحديث بيانات الشبكة بنجاح');
                      }
                    } catch (e) {
                      if (mounted) {
                        AppToast.show(context, 'فشل تحديث البيانات: $e', isError: true);
                      }
                    }
                  },
                  child: Text('حفظ التعديلات',
                      style: StarTheme.font(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddCategorySheet(String uid) {
    final nameCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final validityCtrl = TextEditingController();
    final notesCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'إضافة فئة كرت جديدة',
                style:
                    StarTheme.font(fontSize: 17, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 14),
              _buildFieldLabel('اسم الفئة'),
              TextField(
                controller: nameCtrl,
                decoration: _inputDecoration(hint: 'فئة 100 ريال'),
              ),
              const SizedBox(height: 10),
              _buildFieldLabel('السعر بالريال *'),
              TextField(
                controller: priceCtrl,
                keyboardType: TextInputType.number,
                decoration: _inputDecoration(hint: '100'),
              ),
              const SizedBox(height: 10),
              _buildFieldLabel('فترة الصلاحية (مثال: ساعتين / يوم) *'),
              TextField(
                controller: validityCtrl,
                decoration: _inputDecoration(hint: 'مثال: 24 ساعة'),
              ),
              const SizedBox(height: 10),
              _buildFieldLabel('سعة التحميل *'),
              TextField(
                controller: notesCtrl,
                decoration: _inputDecoration(hint: 'مثال: 1 قيقا'),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: StarTheme.primaryBerry,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () async {
                    final name = nameCtrl.text.trim();
                    final price = num.tryParse(priceCtrl.text.trim()) ?? 0;
                    final validity = validityCtrl.text.trim();
                    final downloadCapacity = notesCtrl.text.trim();
                    if (name.isEmpty || price <= 0 || validity.isEmpty || downloadCapacity.isEmpty) {
                      AppToast.show(
                        context,
                        'يرجى ملء جميع الحقول (اسم الفئة، السعر، الصلاحية، وسعة التحميل)',
                        isError: true,
                      );
                      return;
                    }
                    Navigator.pop(ctx);
                    await LocalNetworkService.instance.addCategory(
                      uid,
                      name: name,
                      price: price,
                      validity: validity,
                      notes: downloadCapacity,
                    );
                  },
                  child: Text('حفظ الفئة',
                      style: StarTheme.font(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showEditCategorySheet(String uid, Map<String, dynamic> category) {
    final catId = (category['id'] ?? '').toString();
    final nameCtrl = TextEditingController(text: (category['name'] ?? '').toString());
    final priceCtrl = TextEditingController(text: (category['price'] ?? '').toString());
    final validityCtrl = TextEditingController(text: (category['validity'] ?? '').toString());
    final notesCtrl = TextEditingController(text: (category['notes'] ?? '').toString());

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'تعديل فئة الكرت',
                style: StarTheme.font(fontSize: 17, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 14),
              _buildFieldLabel('اسم الفئة'),
              TextField(
                controller: nameCtrl,
                decoration: _inputDecoration(hint: 'فئة 100 ريال'),
              ),
              const SizedBox(height: 10),
              _buildFieldLabel('السعر بالريال *'),
              TextField(
                controller: priceCtrl,
                keyboardType: TextInputType.number,
                decoration: _inputDecoration(hint: '100'),
              ),
              const SizedBox(height: 10),
              _buildFieldLabel('فترة الصلاحية (مثال: ساعتين / يوم) *'),
              TextField(
                controller: validityCtrl,
                decoration: _inputDecoration(hint: 'مثال: 24 ساعة'),
              ),
              const SizedBox(height: 10),
              _buildFieldLabel('سعة التحميل *'),
              TextField(
                controller: notesCtrl,
                decoration: _inputDecoration(hint: 'مثال: 1 قيقا'),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: StarTheme.primaryBerry,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () async {
                    final name = nameCtrl.text.trim();
                    final price = num.tryParse(priceCtrl.text.trim()) ?? 0;
                    final validity = validityCtrl.text.trim();
                    final downloadCapacity = notesCtrl.text.trim();
                    if (name.isEmpty || price <= 0 || validity.isEmpty || downloadCapacity.isEmpty) {
                      AppToast.show(
                        context,
                        'يرجى ملء جميع الحقول (اسم الفئة، السعر، الصلاحية، وسعة التحميل)',
                        isError: true,
                      );
                      return;
                    }
                    Navigator.pop(ctx);
                    await LocalNetworkService.instance.updateCategory(
                      uid,
                      categoryId: catId,
                      name: name,
                      price: price,
                      validity: validity,
                      notes: downloadCapacity,
                    );
                    if (mounted) {
                      AppToast.show(context, 'تم تحديث الفئة بنجاح');
                    }
                  },
                  child: Text('حفظ التعديلات', style: StarTheme.font(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDeleteCategory(String uid, String categoryId, String name) {
    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('حذف الفئة',
              style: StarTheme.font(fontWeight: FontWeight.bold)),
          content:
              Text('هل أنت متأكد من حذف ($name)؟', style: StarTheme.font()),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('إلغاء', style: StarTheme.font()),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFE11D48)),
              onPressed: () async {
                Navigator.pop(ctx);
                await LocalNetworkService.instance
                    .deleteCategory(uid, categoryId);
              },
              child: Text('تأكيد الحذف',
                  style: StarTheme.font(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddCardsSheet(String uid, List<Map<String, dynamic>> categories,
      {String? preselectedCatId}) {
    String selectedCatId = (preselectedCatId != null &&
            categories.any((c) => c['id'].toString() == preselectedCatId))
        ? preselectedCatId
        : categories.first['id'].toString();
    final cardsTextCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final currentCat = categories.firstWhere(
            (c) => c['id'].toString() == selectedCatId,
            orElse: () => categories.first,
          );

          return Directionality(
            textDirection: TextDirection.rtl,
            child: Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'شحن وإضافة كروت جديدة',
                    style: StarTheme.font(
                        fontSize: 17, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 14),
                  _buildFieldLabel('اختر الفئة المستهدفة *'),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedCatId,
                        isExpanded: true,
                        items: categories.map((c) {
                          return DropdownMenuItem<String>(
                            value: c['id'].toString(),
                            child: Text(
                              '${c['name']} (${c['price']} ر.ي)',
                              style: StarTheme.font(
                                  fontSize: 14, color: StarTheme.textDark),
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setSheetState(() => selectedCatId = val);
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _buildFieldLabel('أرقام الكروت (الصق كرت في كل سطر) *'),
                  TextField(
                    controller: cardsTextCtrl,
                    maxLines: 6,
                    decoration: _inputDecoration(
                      hint: '10293847\n19283746\n29384756\n...',
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: StarTheme.primaryBerry,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () async {
                        final rawText = cardsTextCtrl.text;
                        final lines = rawText
                            .split(RegExp(r'[\n\r]+'))
                            .map((s) => s.trim())
                            .where((s) => s.isNotEmpty)
                            .toList();

                        if (lines.isEmpty) {
                          AppToast.show(
                            context,
                            'يرجى إدخال أرقام الكروت أولاً',
                            isError: true,
                          );
                          return;
                        }

                        Navigator.pop(ctx);
                        AppLoadingOverlay.show(context,
                            message: 'جاري إضافة الكروت...');
                        final added =
                            await LocalNetworkService.instance.addCards(
                          uid,
                          categoryId: selectedCatId,
                          categoryName: currentCat['name']?.toString() ?? 'فئة',
                          price: currentCat['price'] as num? ?? 0,
                          cardNumbers: lines,
                        );
                        if (mounted) {
                          AppLoadingOverlay.hide(context);
                          AppToast.show(context, 'تمت إضافة $added كرت بنجاح!');
                        }
                      },
                      child: Text('إضافة الكروت للشبكة',
                          style: StarTheme.font(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildFieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        label,
        style: StarTheme.font(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: const Color(0xFF475569),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({required String hint, IconData? icon}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: StarTheme.font(fontSize: 13, color: const Color(0xFF94A3B8)),
      prefixIcon: icon != null
          ? Icon(icon, color: const Color(0xFF64748B), size: 20)
          : null,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: StarTheme.primaryBerry, width: 1.5),
      ),
    );
  }

  Widget _buildSelectorTile({
    required String text,
    required bool isSelected,
    required VoidCallback onTap,
    required IconData icon,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color:
                isSelected ? StarTheme.primaryBerry : const Color(0xFFE2E8F0),
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Icon(icon,
                color: isSelected
                    ? StarTheme.primaryBerry
                    : const Color(0xFF64748B),
                size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: StarTheme.font(
                  fontSize: 13.5,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  color:
                      isSelected ? StarTheme.textDark : const Color(0xFF94A3B8),
                ),
              ),
            ),
            const Icon(Icons.keyboard_arrow_down_rounded,
                color: Color(0xFF64748B)),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: StarTheme.font(fontSize: 13, color: StarTheme.textMuted)),
        Flexible(
          child: Text(
            value,
            style: StarTheme.font(
                fontSize: 13.5,
                fontWeight: FontWeight.bold,
                color: StarTheme.textDark),
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }
}

class _NetworkConfirmationSheet extends StatelessWidget {
  final String networkName;
  final String governorate;
  final String city;
  final String neighborhood;
  final String cost;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  const _NetworkConfirmationSheet({
    required this.networkName,
    required this.governorate,
    required this.city,
    required this.neighborhood,
    required this.cost,
    required this.onCancel,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        top: false,
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
            boxShadow: [
              BoxShadow(
                color: Color(0x26000000),
                blurRadius: 20,
                offset: Offset(0, -4),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: StarTheme.primaryBerry.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.cell_tower_rounded,
                  color: StarTheme.primaryBerry,
                  size: 32,
                ),
              ),
              const SizedBox(height: 12),

              Text(
                'تأكيد الطلب',
                style: StarTheme.font(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: StarTheme.textDark,
                ),
              ),
              const SizedBox(height: 18),

              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: [
                    _buildRow('اسم الشبكة', networkName),
                    const Divider(height: 18, color: Color(0xFFE2E8F0)),
                    _buildRow('المحافظة', governorate),
                    const Divider(height: 18, color: Color(0xFFE2E8F0)),
                    _buildRow('المدينة / المديرية', city),
                    const Divider(height: 18, color: Color(0xFFE2E8F0)),
                    _buildRow('الحي / الحارة', neighborhood),
                    const Divider(height: 18, color: Color(0xFFE2E8F0)),
                    _buildRow('التكلفة', cost, isHighlight: true),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: StarTheme.textDark,
                        minimumSize: const Size.fromHeight(50),
                        side: const BorderSide(color: Color(0xFFCBD5E1)),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: onCancel,
                      child: Text('إلغاء',
                          style: StarTheme.font(
                              fontWeight: FontWeight.bold, fontSize: 14)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: StarTheme.primaryBerry,
                        minimumSize: const Size.fromHeight(50),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: onConfirm,
                      child: Text('تأكيد الطلب',
                          style: StarTheme.font(
                              fontWeight: FontWeight.bold, fontSize: 14)),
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

  Widget _buildRow(String label, String value, {bool isHighlight = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: StarTheme.font(fontSize: 13, color: StarTheme.textMuted)),
        Flexible(
          child: Text(
            value,
            style: StarTheme.font(
              fontSize: isHighlight ? 14.5 : 13.5,
              fontWeight: FontWeight.bold,
              color: isHighlight ? const Color(0xFF059669) : StarTheme.textDark,
            ),
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }
}

class _LocationPickerSheet extends StatefulWidget {
  final String title;
  final List<String> items;
  final String? currentValue;

  const _LocationPickerSheet({
    required this.title,
    required this.items,
    this.currentValue,
  });

  @override
  State<_LocationPickerSheet> createState() => _LocationPickerSheetState();
}

class _LocationPickerSheetState extends State<_LocationPickerSheet> {
  final _searchController = TextEditingController();
  late List<String> _filtered;

  @override
  void initState() {
    super.initState();
    _filtered = widget.items;
    _searchController.addListener(_onSearch);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearch() {
    final query = _searchController.text.trim().toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filtered = widget.items;
      } else {
        _filtered =
            widget.items.where((i) => i.toLowerCase().contains(query)).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.7,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child: Column(
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                widget.title,
                style:
                    StarTheme.font(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'بحث...',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.builder(
                  itemCount: _filtered.length,
                  itemBuilder: (ctx, idx) {
                    final item = _filtered[idx];
                    final isSelected = item == widget.currentValue;
                    return ListTile(
                      title: Text(
                        item,
                        style: StarTheme.font(
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.normal,
                          color: isSelected
                              ? StarTheme.primaryBerry
                              : StarTheme.textDark,
                        ),
                      ),
                      trailing: isSelected
                          ? const Icon(Icons.check_rounded,
                              color: StarTheme.primaryBerry)
                          : null,
                      onTap: () => Navigator.pop(ctx, item),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
