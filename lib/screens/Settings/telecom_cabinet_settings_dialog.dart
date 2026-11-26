import 'package:flutter/material.dart';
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
                                    border: Border.all(color: const Color(0xFFE2E8F0)),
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
                                        subtitle: 'تشغيل الصوت ( متسلف او غير متسلف)',
                                        icon: Icons.record_voice_over_outlined,
                                        value: currentSettings.loanSounds,
                                        primaryColor: primaryColor,
                                        onChanged: (val) async {
                                          final updated = currentSettings.copyWith(loanSounds: val);
                                          await CabinetLocalStorageService.saveSettings(updated);
                                          currentSettings = updated;
                                          onSettingsChanged(updated);
                                          setModalState(() {});
                                        },
                                      ),
                                      const Divider(height: 1, color: Color(0xFFE2E8F0)),
                                      _buildSettingsTile(
                                        title: 'تنبيهات التسديد',
                                        subtitle: 'تنبيه صوت نجاح عملية السداد',
                                        icon: Icons.attach_money,
                                        value: currentSettings.rechargeAlerts,
                                        primaryColor: primaryColor,
                                        onChanged: (val) async {
                                          final updated = currentSettings.copyWith(rechargeAlerts: val);
                                          await CabinetLocalStorageService.saveSettings(updated);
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
                                    border: Border.all(color: const Color(0xFFE2E8F0)),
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
                                        subtitle: 'عرض الارقام المقترحة للرقم الموجودة في المفضلة',
                                        icon: Icons.badge_outlined,
                                        value: currentSettings.suggestedNumbers,
                                        primaryColor: primaryColor,
                                        onChanged: (val) async {
                                          final updated = currentSettings.copyWith(suggestedNumbers: val);
                                          await CabinetLocalStorageService.saveSettings(updated);
                                          currentSettings = updated;
                                          onSettingsChanged(updated);
                                          setModalState(() {});
                                        },
                                      ),
                                      const Divider(height: 1, color: Color(0xFFE2E8F0)),
                                      _buildSettingsTile(
                                        title: 'اظهار الرصيد',
                                        subtitle: 'اجعل الرصيد داخل الكبينة ظاهر دائماً',
                                        icon: Icons.remove_red_eye_outlined,
                                        value: currentSettings.showBalance,
                                        primaryColor: primaryColor,
                                        onChanged: (val) async {
                                          final updated = currentSettings.copyWith(showBalance: val);
                                          await CabinetLocalStorageService.saveSettings(updated);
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
