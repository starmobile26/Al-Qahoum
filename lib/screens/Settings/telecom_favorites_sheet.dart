import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:myapp/services/cabinet_local_storage_service.dart';
import 'package:myapp/theme/star_theme.dart';

class TelecomFavoritesSheet {
  static void show(
    BuildContext context, {
    required Color primaryColor,
    required List<CabinetFavoriteItem> initialFavorites,
    required ValueChanged<String> onSelectPhone,
    required Future<void> Function() onFavoritesChanged,
    required String Function(String phone) getNetworkTitle,
    List<TextInputFormatter>? phoneInputFormatters,
  }) {
    String searchQuery = '';
    var localFavorites = List<CabinetFavoriteItem>.from(initialFavorites);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final filteredList = localFavorites.where((f) {
              if (searchQuery.trim().isEmpty) return true;
              final q = searchQuery.trim().toLowerCase();
              return f.name.toLowerCase().contains(q) || f.phone.contains(q);
            }).toList();

            return Directionality(
              textDirection: TextDirection.rtl,
              child: Container(
                height: MediaQuery.of(context).size.height * 0.85,
                decoration: const BoxDecoration(
                  color: Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                ),
                child: SafeArea(
                  child: Column(
                    children: [
                      const SizedBox(height: 10),
                      Container(
                        width: 44,
                        height: 4.5,
                        decoration: BoxDecoration(
                          color: const Color(0xFFCBD5E1),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(height: 14),

                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: primaryColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(Icons.people_alt_rounded, color: primaryColor, size: 22),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'العملاء والمفضلة',
                                    style: StarTheme.font(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900,
                                      color: const Color(0xFF1E293B),
                                    ),
                                  ),
                                  Text(
                                    '${localFavorites.length} عميل محفوظ في الكبينة',
                                    style: StarTheme.font(
                                      fontSize: 11,
                                      color: const Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ElevatedButton.icon(
                              onPressed: () {
                                showAdd(
                                  context,
                                  primaryColor: primaryColor,
                                  phoneInputFormatters: phoneInputFormatters,
                                  onSaved: () async {
                                    await onFavoritesChanged();
                                    final refreshed = await CabinetLocalStorageService.getFavorites();
                                    setModalState(() {
                                      localFavorites = refreshed;
                                    });
                                  },
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primaryColor,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                              ),
                              icon: const Icon(Icons.person_add_rounded, size: 16),
                              label: Text(
                                'إضافة عميل',
                                style: StarTheme.font(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: () => Navigator.pop(ctx),
                              child: Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: const Color(0xFFE2E8F0)),
                                ),
                                child: const Icon(Icons.close_rounded, color: Color(0xFF64748B), size: 18),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Container(
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black12,
                                blurRadius: 3,
                                offset: Offset(0, 1),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Row(
                            children: [
                              const Icon(Icons.search_rounded, color: Color(0xFF94A3B8), size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  textAlign: TextAlign.right,
                                  style: StarTheme.font(fontSize: 13, color: const Color(0xFF1E293B)),
                                  onChanged: (val) {
                                    setModalState(() {
                                      searchQuery = val;
                                    });
                                  },
                                  decoration: InputDecoration(
                                    border: InputBorder.none,
                                    isDense: true,
                                    hintText: 'ابحث باسم العميل أو رقم الهاتف...',
                                    hintStyle: StarTheme.font(fontSize: 12, color: const Color(0xFF94A3B8)),
                                  ),
                                ),
                              ),
                              if (searchQuery.isNotEmpty)
                                GestureDetector(
                                  onTap: () {
                                    setModalState(() {
                                      searchQuery = '';
                                    });
                                  },
                                  child: const Icon(Icons.clear, color: Color(0xFF94A3B8), size: 18),
                                ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 10),

                      Expanded(
                        child: filteredList.isEmpty
                            ? Center(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 24),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Container(
                                        width: 84,
                                        height: 84,
                                        decoration: BoxDecoration(
                                          color: primaryColor.withValues(alpha: 0.1),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          searchQuery.isEmpty ? Icons.people_outline_rounded : Icons.search_off_rounded,
                                          color: primaryColor,
                                          size: 42,
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      Text(
                                        searchQuery.isEmpty
                                            ? 'لا يوجد عملاء في المفضلة'
                                            : 'لا توجد نتائج مطابقة لبحثك',
                                        style: StarTheme.font(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w900,
                                          color: const Color(0xFF1E293B),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        searchQuery.isEmpty
                                            ? 'احفظ أرقام عملائك المعتمدين لتسديد رصيدهم وباقاتهم بلمسة واحدة'
                                            : 'تأكد من كتابة الاسم أو رقم الهاتف بالشكل الصحيح',
                                        textAlign: TextAlign.center,
                                        style: StarTheme.font(
                                          fontSize: 12,
                                          color: const Color(0xFF64748B),
                                        ),
                                      ),
                                      if (searchQuery.isEmpty) ...[
                                        const SizedBox(height: 20),
                                        ElevatedButton.icon(
                                          onPressed: () {
                                            showAdd(
                                              context,
                                              primaryColor: primaryColor,
                                              phoneInputFormatters: phoneInputFormatters,
                                              onSaved: () async {
                                                await onFavoritesChanged();
                                                final refreshed = await CabinetLocalStorageService.getFavorites();
                                                setModalState(() {
                                                  localFavorites = refreshed;
                                                });
                                              },
                                            );
                                          },
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: primaryColor,
                                            foregroundColor: Colors.white,
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(22),
                                            ),
                                            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 11),
                                          ),
                                          icon: const Icon(Icons.person_add_rounded, size: 18),
                                          label: Text(
                                            'إضافة أول عميل الآن',
                                            style: StarTheme.font(
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                                physics: const BouncingScrollPhysics(),
                                itemCount: filteredList.length,
                                separatorBuilder: (_, __) => const SizedBox(height: 8),
                                itemBuilder: (context, idx) {
                                  final item = filteredList[idx];
                                  final netTitle = getNetworkTitle(item.phone);

                                  return Container(
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: item.isPinned
                                            ? primaryColor.withValues(alpha: 0.35)
                                            : const Color(0xFFE2E8F0),
                                      ),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Colors.black12,
                                          blurRadius: 3,
                                          offset: Offset(0, 1),
                                        ),
                                      ],
                                    ),
                                    child: Material(
                                      color: Colors.transparent,
                                      borderRadius: BorderRadius.circular(16),
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(16),
                                        onTap: () {
                                          Navigator.pop(ctx);
                                          onSelectPhone(item.phone);
                                        },
                                        child: Padding(
                                          padding: const EdgeInsets.all(12),
                                          child: Row(
                                            children: [
                                              Container(
                                                width: 44,
                                                height: 44,
                                                decoration: BoxDecoration(
                                                  gradient: LinearGradient(
                                                    colors: [
                                                      primaryColor.withValues(alpha: 0.18),
                                                      primaryColor.withValues(alpha: 0.08),
                                                    ],
                                                  ),
                                                  shape: BoxShape.circle,
                                                  border: Border.all(
                                                    color: primaryColor.withValues(alpha: 0.25),
                                                  ),
                                                ),
                                                alignment: Alignment.center,
                                                child: Text(
                                                  item.name.trim().isNotEmpty
                                                      ? item.name.trim().characters.first
                                                      : 'ع',
                                                  style: StarTheme.font(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.w900,
                                                    color: primaryColor,
                                                  ),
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
                                                          item.name,
                                                          style: StarTheme.font(
                                                            fontSize: 14,
                                                            fontWeight: FontWeight.bold,
                                                            color: const Color(0xFF1E293B),
                                                          ),
                                                        ),
                                                        if (item.isPinned) ...[
                                                          const SizedBox(width: 6),
                                                          Container(
                                                            padding: const EdgeInsets.symmetric(
                                                                horizontal: 6, vertical: 1.5),
                                                            decoration: BoxDecoration(
                                                              color: primaryColor.withValues(alpha: 0.1),
                                                              borderRadius: BorderRadius.circular(6),
                                                            ),
                                                            child: Row(
                                                              mainAxisSize: MainAxisSize.min,
                                                              children: [
                                                                Icon(Icons.push_pin, size: 10, color: primaryColor),
                                                                const SizedBox(width: 2),
                                                                Text(
                                                                  'مثبت',
                                                                  style: StarTheme.font(
                                                                    fontSize: 9.5,
                                                                    fontWeight: FontWeight.bold,
                                                                    color: primaryColor,
                                                                  ),
                                                                ),
                                                              ],
                                                            ),
                                                          ),
                                                        ],
                                                      ],
                                                    ),
                                                    const SizedBox(height: 3),
                                                    Row(
                                                      children: [
                                                        Text(
                                                          item.phone,
                                                          style: StarTheme.font(
                                                            fontSize: 12,
                                                            fontWeight: FontWeight.w700,
                                                            color: const Color(0xFF64748B),
                                                          ),
                                                        ),
                                                        const SizedBox(width: 8),
                                                        Container(
                                                          padding: const EdgeInsets.symmetric(
                                                              horizontal: 6, vertical: 1.5),
                                                          decoration: BoxDecoration(
                                                            color: const Color(0xFFF1F5F9),
                                                            borderRadius: BorderRadius.circular(6),
                                                          ),
                                                          child: Text(
                                                            netTitle,
                                                            style: StarTheme.font(
                                                              fontSize: 10,
                                                              fontWeight: FontWeight.bold,
                                                              color: const Color(0xFF475569),
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ],
                                                ),
                                              ),

                                              IconButton(
                                                icon: Icon(
                                                  item.isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                                                  color: item.isPinned ? primaryColor : const Color(0xFF94A3B8),
                                                  size: 19,
                                                ),
                                                tooltip: item.isPinned ? 'إلغاء التثبيت' : 'تثبيت في القمة',
                                                onPressed: () async {
                                                  final updated = item.copyWith(isPinned: !item.isPinned);
                                                  await CabinetLocalStorageService.saveFavorite(updated);
                                                  await onFavoritesChanged();
                                                  final refreshed = await CabinetLocalStorageService.getFavorites();
                                                  setModalState(() {
                                                    localFavorites = refreshed;
                                                  });
                                                },
                                              ),
                                              IconButton(
                                                icon: const Icon(
                                                  Icons.delete_outline_rounded,
                                                  color: Color(0xFFEF4444),
                                                  size: 20,
                                                ),
                                                tooltip: 'حذف من المفضلة',
                                                onPressed: () async {
                                                  await CabinetLocalStorageService.deleteFavorite(item.id);
                                                  await onFavoritesChanged();
                                                  final refreshed = await CabinetLocalStorageService.getFavorites();
                                                  setModalState(() {
                                                    localFavorites = refreshed;
                                                  });
                                                },
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  static void showAdd(
    BuildContext context, {
    required Color primaryColor,
    required VoidCallback onSaved,
    List<TextInputFormatter>? phoneInputFormatters,
  }) {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    bool isPinned = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (addCtx) {
        return StatefulBuilder(
          builder: (context, setAddState) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom,
                ),
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                  ),
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
                  child: SafeArea(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            width: 44,
                            height: 4.5,
                            decoration: BoxDecoration(
                              color: const Color(0xFFCBD5E1),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),

                        Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: primaryColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(Icons.person_add_alt_1_rounded, color: primaryColor, size: 20),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'إضافة عميل جديد',
                                    style: StarTheme.font(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900,
                                      color: const Color(0xFF1E293B),
                                    ),
                                  ),
                                  Text(
                                    'حفظ بيانات العميل في كابينة السداد للوصول السريع',
                                    style: StarTheme.font(
                                      fontSize: 11,
                                      color: const Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            GestureDetector(
                              onTap: () => Navigator.pop(addCtx),
                              child: Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(Icons.close_rounded, size: 18, color: Color(0xFF64748B)),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 18),

                        Text(
                          'اسم العميل',
                          style: StarTheme.font(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF1E293B),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          height: 52,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFCBD5E1), width: 1.2),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          alignment: Alignment.center,
                          child: Row(
                            children: [
                              Icon(Icons.person_outline_rounded, color: primaryColor, size: 22),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  controller: nameController,
                                  textAlign: TextAlign.right,
                                  style: StarTheme.font(fontSize: 15, color: const Color(0xFF1E293B)),
                                  decoration: InputDecoration(
                                    border: InputBorder.none,
                                    isDense: true,
                                    hintText: 'ادخل اسم العميل',
                                    hintStyle: StarTheme.font(fontSize: 13.5, color: const Color(0xFF94A3B8)),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        Text(
                          'رقم الجوال',
                          style: StarTheme.font(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF1E293B),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          height: 52,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFCBD5E1), width: 1.2),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          alignment: Alignment.center,
                          child: Row(
                            children: [
                              Icon(Icons.phone_android_rounded, color: primaryColor, size: 22),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  controller: phoneController,
                                  keyboardType: TextInputType.phone,
                                  inputFormatters: phoneInputFormatters,
                                  textAlign: TextAlign.right,
                                  style: StarTheme.font(fontSize: 15, color: const Color(0xFF1E293B)),
                                  decoration: InputDecoration(
                                    border: InputBorder.none,
                                    isDense: true,
                                    hintText: 'ادخل رقم الجوال',
                                    hintStyle: StarTheme.font(fontSize: 13.5, color: const Color(0xFF94A3B8)),
                                  ),
                                ),
                              ),
                              InkWell(
                                onTap: () async {
                                  try {
                                    final status = await FlutterContacts.permissions
                                        .request(PermissionType.read);
                                    if (status == PermissionStatus.granted ||
                                        status == PermissionStatus.limited) {
                                      final contact = await FlutterContacts.native
                                          .showPicker(properties: {ContactProperty.phone});
                                      if (contact != null && contact.phones.isNotEmpty) {
                                        String raw = contact.phones.first.number;
                                        raw = raw.replaceAll(RegExp(r'[\s\-\(\)]'), '');
                                        if (raw.startsWith('+967')) raw = raw.substring(4);
                                        if (raw.startsWith('00967')) raw = raw.substring(5);
                                        if (raw.startsWith('0') && raw.length > 9) raw = raw.substring(1);
                                        final cName = contact.displayName?.trim() ?? '';
                                        setAddState(() {
                                          if (cName.isNotEmpty && nameController.text.isEmpty) {
                                            nameController.text = cName;
                                          }
                                          phoneController.text = raw;
                                        });
                                      }
                                    }
                                  } catch (_) {}
                                },
                                borderRadius: BorderRadius.circular(8),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 4),
                                  child: Icon(Icons.contacts_rounded, size: 26, color: primaryColor),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 14),

                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.push_pin_outlined, color: primaryColor, size: 20),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'تثبيت في قمة المفضلة',
                                      style: StarTheme.font(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: const Color(0xFF1E293B),
                                      ),
                                    ),
                                    Text(
                                      'يظهر دائماً في بداية المفضلة والأرقام المقترحة',
                                      style: StarTheme.font(
                                        fontSize: 11,
                                        color: const Color(0xFF64748B),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Switch(
                                value: isPinned,
                                activeThumbColor: primaryColor,
                                onChanged: (val) {
                                  setAddState(() {
                                    isPinned = val;
                                  });
                                },
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 20),

                        Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: ElevatedButton.icon(
                                onPressed: () async {
                                  final name = nameController.text.trim();
                                  final phone = phoneController.text.trim();
                                  if (name.isEmpty || phone.isEmpty) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'يرجى إدخال اسم العميل ورقم الهاتف',
                                          style: StarTheme.font(),
                                        ),
                                      ),
                                    );
                                    return;
                                  }

                                  final newItem = CabinetFavoriteItem(
                                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                                    name: name,
                                    phone: phone,
                                    isPinned: isPinned,
                                  );

                                  await CabinetLocalStorageService.saveFavorite(newItem);
                                  onSaved();
                                  if (addCtx.mounted) {
                                    Navigator.pop(addCtx);
                                  }
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: primaryColor,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  padding: const EdgeInsets.symmetric(vertical: 13),
                                ),
                                icon: const Icon(Icons.check_circle_rounded, size: 18),
                                label: Text(
                                  'حفظ العميل',
                                  style: StarTheme.font(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => Navigator.pop(addCtx),
                                style: OutlinedButton.styleFrom(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  side: const BorderSide(color: Color(0xFFCBD5E1)),
                                  padding: const EdgeInsets.symmetric(vertical: 13),
                                ),
                                child: Text(
                                  'إلغاء',
                                  style: StarTheme.font(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF64748B),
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
          },
        );
      },
    );
  }
}
