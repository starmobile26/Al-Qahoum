import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:myapp/services/cabinet_local_storage_service.dart';
import 'package:myapp/theme/star_theme.dart';

class TelecomCabinetSettingsDialog {
  static void show(
    BuildContext context, {
    required CabinetSettings settings,
    required Color primaryColor,
    required ValueChanged<CabinetSettings> onSettingsChanged,
  }) {
    var currentSettings = settings;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: Container(
                margin: const EdgeInsets.only(top: 60),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.grey[300],
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Center(
                          child: Text(
                            'إعدادات الكبينة',
                            textAlign: TextAlign.center,
                            style: StarTheme.font(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: const Color(0xFF1E293B),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Expanded(
                          child: SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Center(
                                  child: Text(
                                    'الأصوات',
                                    style: StarTheme.font(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900,
                                      color: const Color(0xFF1E293B),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                        color: const Color(0xFFE2E8F0)),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Colors.black12,
                                        blurRadius: 4,
                                        offset: Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    children: [
                                      _buildSettingsTile(
                                        title: 'اصوات فحص السلفة',
                                        subtitle:
                                            'تشغيل الصوت ( متسلف او غير متسلف)',
                                        icon: Icons.record_voice_over_outlined,
                                        value: currentSettings.loanSounds,
                                        primaryColor: primaryColor,
                                        onChanged: (val) async {
                                          final updated = currentSettings
                                              .copyWith(loanSounds: val);
                                          await CabinetLocalStorageService
                                              .saveSettings(updated);
                                          currentSettings = updated;
                                          onSettingsChanged(updated);
                                          setModalState(() {});
                                        },
                                      ),
                                      const Divider(
                                          height: 1, color: Color(0xFFE2E8F0)),
                                      _buildSettingsTile(
                                        title: 'تنبيهات التسديد',
                                        subtitle: 'تنبيه صوت نجاح عملية السداد',
                                        icon: Icons.attach_money,
                                        value: currentSettings.rechargeAlerts,
                                        primaryColor: primaryColor,
                                        onChanged: (val) async {
                                          final updated = currentSettings
                                              .copyWith(rechargeAlerts: val);
                                          await CabinetLocalStorageService
                                              .saveSettings(updated);
                                          currentSettings = updated;
                                          onSettingsChanged(updated);
                                          setModalState(() {});
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 18),
                                Center(
                                  child: Text(
                                    'إعدادات اخرى',
                                    style: StarTheme.font(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900,
                                      color: const Color(0xFF1E293B),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                        color: const Color(0xFFE2E8F0)),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Colors.black12,
                                        blurRadius: 4,
                                        offset: Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    children: [
                                      _buildSettingsTile(
                                        title: 'الارقام المقترحة',
                                        subtitle:
                                            'عرض الارقام المقترحة للرقم الموجودة في المفضلة',
                                        icon: Icons.badge_outlined,
                                        value: currentSettings.suggestedNumbers,
                                        primaryColor: primaryColor,
                                        onChanged: (val) async {
                                          final updated = currentSettings
                                              .copyWith(suggestedNumbers: val);
                                          await CabinetLocalStorageService
                                              .saveSettings(updated);
                                          currentSettings = updated;
                                          onSettingsChanged(updated);
                                          setModalState(() {});
                                        },
                                      ),
                                      const Divider(
                                          height: 1, color: Color(0xFFE2E8F0)),
                                      _buildSettingsTile(
                                        title: 'اظهار الرصيد',
                                        subtitle:
                                            'اجعل الرصيد داخل الكبينة ظاهر دائماً',
                                        icon: Icons.remove_red_eye_outlined,
                                        value: currentSettings.showBalance,
                                        primaryColor: primaryColor,
                                        onChanged: (val) async {
                                          final updated = currentSettings
                                              .copyWith(showBalance: val);
                                          await CabinetLocalStorageService
                                              .saveSettings(updated);
                                          currentSettings = updated;
                                          onSettingsChanged(updated);
                                          setModalState(() {});
                                        },
                                      ),
                                      const Divider(
                                          height: 1, color: Color(0xFFE2E8F0)),
                                      _buildSettingsTile(
                                        title: 'العملية الاخيرة للرقم',
                                        subtitle:
                                            'اظهار العملية الاخيرة للرقم في نافذة تأكيد الطلب',
                                        icon:
                                            Icons.notifications_active_outlined,
                                        value: currentSettings.lastTransaction,
                                        primaryColor: primaryColor,
                                        onChanged: (val) async {
                                          final updated = currentSettings
                                              .copyWith(lastTransaction: val);
                                          currentSettings = updated;
                                          setModalState(() {});
                                          onSettingsChanged(updated);
                                          await CabinetLocalStorageService
                                              .saveSettings(updated);
                                        },
                                      ),
                                      const Divider(
                                          height: 1, color: Color(0xFFE2E8F0)),
                                      _buildSettingsTile(
                                        title:
                                            'تنبيهي بسعر العملية قبل التنفيذ',
                                        subtitle:
                                            'حدد أقصى مبلغ لتنبيهك عند تجاوزه',
                                        icon: Icons.warning_amber_rounded,
                                        value: currentSettings.priceAlert &&
                                            currentSettings.priceAlertLimit > 0,
                                        primaryColor: primaryColor,
                                        onChanged: (enabled) async {
                                          if (!enabled) {
                                            final updated =
                                                currentSettings.copyWith(
                                              priceAlert: false,
                                            );
                                            await CabinetLocalStorageService
                                                .saveSettings(updated);
                                            currentSettings = updated;
                                            onSettingsChanged(updated);
                                            setModalState(() {});
                                            return;
                                          }

                                          final limit =
                                              await _showPriceAlertLimitDialog(
                                            context,
                                            initialLimit:
                                                currentSettings.priceAlertLimit,
                                            primaryColor: primaryColor,
                                          );
                                          if (limit == null || limit <= 0) {
                                            return;
                                          }
                                          final updated =
                                              currentSettings.copyWith(
                                            priceAlert: true,
                                            priceAlertLimit: limit,
                                          );
                                          await CabinetLocalStorageService
                                              .saveSettings(updated);
                                          currentSettings = updated;
                                          onSettingsChanged(updated);
                                          setModalState(() {});
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                              ],
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: () => Navigator.pop(ctx),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Text(
                              'اغلاق',
                              style: StarTheme.font(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFFE53935),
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
          },
        );
      },
    );
  }

  static Future<double?> _showPriceAlertLimitDialog(
    BuildContext context, {
    required double initialLimit,
    required Color primaryColor,
  }) async {
    return showDialog<double>(
      context: context,
      builder: (_) => _PriceAlertLimitDialog(
        initialLimit: initialLimit,
        primaryColor: primaryColor,
      ),
    );
  }

  static Widget _buildSettingsTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool value,
    required Color primaryColor,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        textDirection: TextDirection.rtl,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  textAlign: TextAlign.right,
                  style: StarTheme.font(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  textAlign: TextAlign.right,
                  style: StarTheme.font(
                    fontSize: 11,
                    color: const Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Transform.scale(
            scale: 0.95,
            child: Switch(
              value: value,
              activeThumbColor: Colors.white,
              activeTrackColor: primaryColor,
              inactiveThumbColor: Colors.white,
              inactiveTrackColor: const Color(0xFFCBD5E1),
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}

class _PriceAlertLimitDialog extends StatefulWidget {
  final double initialLimit;
  final Color primaryColor;

  const _PriceAlertLimitDialog({
    required this.initialLimit,
    required this.primaryColor,
  });

  @override
  State<_PriceAlertLimitDialog> createState() => _PriceAlertLimitDialogState();
}

class _PriceAlertLimitDialogState extends State<_PriceAlertLimitDialog> {
  late final TextEditingController _controller;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.initialLimit > 0
          ? widget.initialLimit.toStringAsFixed(0)
          : '',
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    FocusManager.instance.primaryFocus?.unfocus();
    final limit = double.tryParse(_controller.text.trim());
    if (limit == null || limit <= 0) {
      setState(() => _errorText = 'يرجى إدخال مبلغ صحيح أكبر من صفر');
      return;
    }
    Navigator.of(context).pop(limit);
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: const [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 20,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.warning_amber_rounded,
                  color: Color(0xFFF59E0B),
                  size: 30,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'إعدادات التنبيه',
                style: StarTheme.font(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  color: StarTheme.textDark,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'حدد أقصى مبلغ للتنبيه قبل تنفيذ العملية',
                textAlign: TextAlign.center,
                style: StarTheme.font(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: StarTheme.textMuted,
                ),
              ),
              const SizedBox(height: 18),
              TextField(
                controller: _controller,
                autofocus: true,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                  LengthLimitingTextInputFormatter(7),
                ],
                textAlign: TextAlign.center,
                textDirection: TextDirection.ltr,
                style: StarTheme.font(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: StarTheme.textDark,
                ),
                onChanged: (_) {
                  if (_errorText != null) {
                    setState(() => _errorText = null);
                  }
                },
                onSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  labelText: 'المبلغ الأقصى',
                  hintText: 'أدخل الحد الأعلى',
                  errorText: _errorText,
                  suffixText: 'ر.ي',
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide:
                        BorderSide(color: widget.primaryColor, width: 1.6),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: FilledButton(
                        onPressed: _submit,
                        style: FilledButton.styleFrom(
                          backgroundColor: widget.primaryColor,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          'حفظ',
                          style: StarTheme.font(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton(
                        onPressed: () {
                          FocusManager.instance.primaryFocus?.unfocus();
                          Navigator.of(context).pop();
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: StarTheme.textDark,
                          side: const BorderSide(
                            color: Color(0xFFCBD5E1),
                            width: 1.2,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          'إلغاء',
                          style: StarTheme.font(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: StarTheme.textDark,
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
    );
  }
}
