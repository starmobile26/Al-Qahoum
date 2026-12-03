# 📋 توثيق مشروع القحوم للسداد الإلكتروني
> **آخر تحديث:** نوفمبر 2026  
> **الغرض:** توثيق شامل للمشروع ونقل السياق إلى بيئة ذكاء اصطناعي جديدة.

---

## ⚠️ تحذيرات مهمة للذكاء الاصطناعي (اقرأ أولاً!)

> [!CAUTION]
> **قبل أي تعديل، يجب قراءة هذه التحذيرات بالكامل. هذه القواعد مؤكدة من صاحب المشروع.**

### 🚫 لا تعدّل هذه الأشياء أبداً:

1. **ترتيب الأيقونات في حقول المبلغ:**  
   - أيقونة المال `attach_money` → **يمين الحقل دائماً** (suffix)  
   - أيقونة الإلغاء `cancel` → **يسار الحقل دائماً** (prefix)  
   - هذا عكس الاتجاه الافتراضي في Flutter (الواجهة عربية RTL)
   - **لا تقلب هذا الترتيب حتى لو بدا لك خطأ!**

2. **ترقيم العمليات (Pagination):**  
   - `watchTransactions()` يجب أن يُحمّل كل العمليات **دون حد**  
   - لا تضف `limit: 10` أو أي رقم محدد  
   - إذا رأيت معاملات بدون حد في الكود فهذا صحيح

3. **تسمية الإيداعات النقدية:**  
   - الصحيح: `'مبلغ تأمين بسداد نقداً'`  
   - الخطأ: `'إيداع عبر الكاش'` ← **لا تستخدم هذه!**

4. **متغير `cleanPhone` في `transfer_to_subscriber_screen.dart`:**  
   - يجب أن يكون `String cleanPhone =` وليس `final String cleanPhone =`  
   - يحتاج إعادة تعيين لاحقاً لرقم الهاتف الحقيقي من Firestore

5. **حساب السلفة (سلفة/Solfa):**  
   - يجب ضرب مبلغ 200 في سعر الصرف/النسبة  
   - لا تضيفه بشكل مسطح (flat)

6. **`OrderReviewDialog`:**  
   - جميع المعاملات (parameters) اختيارية مع قيم افتراضية — لا تحذف أي معامل
   - انظر: `lib/screens/Settings/order_review_dialog.dart`

7. **أرقام الهواتف في سجل التحويلات:**  
   - يجب حفظ رقم الهاتف الفعلي `7xxx` وليس رقم الحساب `15xxxxxxx`
   - يُجلب من Firestore بعد البحث عن المستخدم

---

## 1. نظرة عامة على المشروع

| الخاصية | القيمة |
|---------|--------|
| **اسم المشروع** | القحوم للسداد الإلكتروني |
| **اسم الحزمة** | `myapp` (في pubspec.yaml) |
| **الإصدار** | 1.0.0+1 |
| **السوق المستهدف** | اليمن |
| **العملة** | ريال يمني (ر.ي) |
| **اللغة** | عربية بالكامل (RTL) |
| **الخط** | Almarai |
| **Firebase Project** | `al-qahoum` |

---

## 2. مكونات المشروع

```
h:\AlQahoum\
├── lib/                        # تطبيق Flutter (العميل)
│   ├── main.dart               # نقطة الدخول
│   ├── data/                   # بيانات ثابتة (باقات الشبكات)
│   ├── providers/              # State Management (ThemeProvider)
│   ├── screens/                # شاشات التطبيق
│   │   ├── Yemeni Telecomm/    # شاشات شركات الاتصالات
│   │   └── Settings/           # مكونات مشتركة (dialogs, sheets)
│   ├── services/               # طبقة الخدمات
│   ├── theme/                  # star_theme.dart (الألوان والخطوط)
│   └── utils/                  # أدوات مساعدة
├── Control Panel/              # لوحة التحكم (Admin - HTML/JS)
│   ├── index.html
│   ├── js/
│   │   ├── app.js              # المتحكم الرئيسي
│   │   ├── firebase-service.js # خدمة Firebase للوحة
│   │   ├── auth.js             # مصادقة لوحة التحكم
│   │   ├── data.js             # بيانات ومنطق العمل
│   │   ├── provider-service.js # خدمة رصيد المزود
│   │   └── accounting.js       # المحاسبة
│   └── css/styles.css
└── pubspec.yaml
```

---

## 3. Stack التقني

### تطبيق Flutter
| التقنية | الإصدار | الغرض |
|---------|---------|-------|
| Flutter/Dart | SDK ≥3.3.0 | إطار العمل الأساسي |
| firebase_core | ^3.15.2 | Firebase |
| firebase_auth | ^5.6.2 | المصادقة |
| cloud_firestore | ^5.6.12 | قاعدة البيانات |
| firebase_messaging | ^15.2.4 | الإشعارات Push |
| provider | ^6.1.5 | إدارة الحالة |
| http | ^0.13.6 | طلبات API |
| shared_preferences | ^2.5.5 | تخزين محلي |
| crypto | ^3.0.3 | تشفير MD5 للـ SMS |
| pdf + printing | ^3.10.1 / ^5.10.0 | تقارير PDF |
| share_plus | ^10.1.4 | مشاركة |
| local_auth | ^2.3.0 | بصمة الإصبع/الوجه |
| mobile_scanner | ^7.4.2 | QR Code |
| intl | ^0.20.2 | تنسيق التاريخ |
| lottie | ^3.0.0 | انيميشن |

### لوحة التحكم
| التقنية | الغرض |
|---------|-------|
| HTML/CSS/JS (vanilla) | واجهة المستخدم |
| Firebase REST API | قراءة/كتابة Firestore |
| جلسة browser-local | حفظ حالة المصادقة |

---

## 4. هيكل Firebase (Firestore)

### مجموعة `users`
```
users/
  {uid}/
    ├── [document fields]:
    │   ├── accountNumber: "15xxxxxxx"   # رقم الحساب (15 + 7 أرقام)
    │   ├── phoneNumber: "7xxxxxxxx"     # رقم الهاتف
    │   ├── name / fullName: string
    │   ├── email: string                # phone@alqahoum.com
    │   ├── balance: double              # الرصيد الحالي
    │   ├── accountType: 'client'        # نوع الحساب
    │   └── ...
    └── transactions/
          history/                       # وثيقة واحدة لكل المستخدم
            list: [...]                  # مصفوفة compact_v1
```

### مجموعة `Lineage`
```
Lineage/
  app_config/            # إعدادات التطبيق العامة (تحديث إجباري، إلخ)
```

### مجموعة `Lineage/finance`
```
Lineage/
  finance/
    summary/             # ملخص مالي للوحة التحكم
```

### بنية سجل العملية (compact_v1)
```json
{
  "id": "string",           // معرف العملية
  "t": "string",            // نوع العملية (شحن/تحويلات/استلام/السداد)
  "a": number,              // المبلغ
  "pb": number,             // الرصيد قبل
  "nb": number,             // الرصيد بعد
  "d": "ISO_string",        // التاريخ (توقيت عدن +03:00)
  "s": "completed|pending", // الحالة
  "net": "string",          // الشبكة (يمن موبايل، يو، إلخ)
  "cat": "string",          // الصنف/الفئة
  "ph": "string",           // رقم الهاتف المستهدف
  "note": "string",         // ملاحظة
  "transid": "string"       // معرف عند مزود الخدمة
}
```

> [!IMPORTANT]
> **العمليات مخزنة كمصفوفة `list` داخل وثيقة واحدة `history`** — وليس كوثائق منفصلة في مجموعة. هذا تصميم متعمد لتقليل قراءات Firestore.

---

## 5. شاشات التطبيق

### الشاشات الرئيسية

| الملف | الوظيفة |
|-------|---------|
| `star_home_screen.dart` | الصفحة الرئيسية، رصيد المستخدم، سجل العمليات |
| `star_login_screen.dart` | تسجيل الدخول |
| `star_signup_screen.dart` | التسجيل الجديد |
| `star_forgot_password_screen.dart` | استعادة كلمة المرور |
| `star_account_screen.dart` | ملف المستخدم |
| `recharge_screen.dart` | شاشة الشحن الموحدة (تُستدعى من كل شاشة) |
| `transfer_to_subscriber_screen.dart` | التحويل بين المشتركين |
| `payment_services_screen.dart` | خدمات السداد (كهرباء، ماء، إلخ) |
| `games_gallery_screen.dart` | شحن ألعاب |
| `report_detail_screens.dart` | تقارير الحركات والبيانات |
| `reports_screen.dart` | قائمة التقارير |
| `networks_screen.dart` | شبكات StarMobile |
| `network_withdrawals_screen.dart` | سحب رصيد الشبكة |
| `feed_account_screen.dart` | تغذية الحساب |
| `notifications_screen.dart` | الإشعارات |
| `about_app_screen.dart` | عن التطبيق |
| `about_us_screen.dart` | معلومات عن الشركة |
| `privacy_policy_screen.dart` | سياسة الخصوصية |
| `technical_support_screen.dart` | الدعم الفني |
| `device_management_screen.dart` | إدارة الأجهزة |
| `my_account_screen.dart` | إعدادات الحساب |
| `advanced_commissions_screen.dart` | العمولات المتقدمة |
| `add_network_screen.dart` | إضافة شبكة جديدة |
| `force_update_screen.dart` | شاشة التحديث الإجباري |

### شاشات الاتصالات اليمنية

| الملف | الشبكة | البادئات |
|-------|--------|---------|
| `yemen_mobile.dart` | يمن موبايل | 77x، 78x، 73x |
| `you.dart` | يو (YOU) | 71x |
| `spafone.dart` | سبأفون | 71x، 72x |
| `wy.dart` | واي (Y) | 70x |
| `aden_net.dart` | عدن نت | 79x |
| `yemen_g4.dart` | يمن 4G | 10x |
| `internet_and_telephone.dart` | إيمن نت + الهاتف الثابت | 05x، 08x، 01-07 |

> [!WARNING]
> **كل هذه الشاشات لها ترتيب أيقونات موحد:** أيقونة المال على اليمين، أيقونة الإلغاء على اليسار. لا تغيّر هذا!

### مكونات مشتركة (Settings/)

| الملف | الوظيفة |
|-------|---------|
| `order_review_dialog.dart` | نافذة مراجعة وتأكيد الطلب (مشتركة) |
| `recharge_payment_confirm_sheet.dart` | ورقة تأكيد الدفع |
| `recharge_payment_success_sheet.dart` | ورقة نجاح العملية |
| `solfa_floating_alert.dart` | تنبيه السلفة العائم |
| `telecom_cabinet_settings_dialog.dart` | إعدادات خزانة الاتصالات |
| `telecom_favorites_sheet.dart` | الأرقام المفضلة |
| `yemen_mobile_confirm_dialogs.dart` | حوارات تأكيد يمن موبايل |
| `fouri_popup_card.dart` | بطاقة عرض |

---

## 6. الخدمات (Services)

### `auth_service.dart` — الخدمة الرئيسية

```dart
AuthService.instance        // singleton
AuthService.instance.signIn(emailOrPhone:, password:)
AuthService.instance.signOut()
AuthService.instance.watchProfile()   // Stream<Map>
AuthService.instance.getProfile()     // Future<Map>
AuthService.instance.watchTransactions({int? limit})  // ⚠️ لا تضف limit!
AuthService.instance.recordTransaction(uid, txData)
```

**قاعدة بيانات Email:**  
إذا أدخل المستخدم رقم هاتف: `phone@alqahoum.com`  
إذا أدخل رقم حساب `15xxxxxxx`: يبحث في Firestore عن الـ email المقابل

**الوضع الأوفلاين:**  
يخزن آخر profile في `SharedPreferences` ويعمل بدون إنترنت (قراءة فقط)

### `telecom_api_service.dart` — API الاتصالات

```
Endpoint: https://star26.vercel.app/api/telecom
API Key: star_27cwiz9sw1ehc7t38svv9am
```

**`TelecomResponse` fields:**
- `resultCode`: '0' نجاح, '1' معلق, '-1' فشل
- `balance`: رصيد الهاتف
- `mobileType`: نوع الخط
- `availableCredit`: الرصيد المتاح
- `solfa`: السلفة المتاحة (200 ر.ي)
- `remainAmount`: المبلغ المتبقي

### `sms_gateway_client.dart` — بوابة SMS

```
Endpoint: https://alqahoum2.vercel.app/api/sms-gateway
رقم الإدارة (Offline): 771042329
```

**رمز الأوفلاين:** يُولّد عبر MD5 مُعطى بـ timestamp وبيانات العملية:
```
##@{md5hash}@{timestamp}@{phone}@{amount}@{service}@{isPackage}@{isNorth}
```

### `app_config_service.dart` — إعدادات التطبيق

```
Firestore path: Lineage/app_config
```
- يراقب التحديثات في الوقت الفعلي
- يخزن آخر إعداد محلياً
- يُدير التحديث الإجباري (`isRequired`, `isForceUpdate`)
- الإصدار الحالي: `1.0.0`

### `star_mobile_api.dart` — شبكات StarMobile

```
API Key: star_27cwiz9sw1ehc7t38svv9am
```
- خدمة شبكات الكروت (StarMobile)
- يُدير `StarMobileNetwork` و `StarMobileCardClass`

### `star_receipt_service.dart` — الإيصالات
- يطبع إيصالات العمليات
- يشارك الإيصالات

### `notification_service.dart` — الإشعارات
- Firebase Messaging (Push)
- Local notifications

### `biometric_service.dart` — البصمة
- بصمة الإصبع والوجه
- حماية التطبيق عند الإغلاق

### `device_service.dart` — إدارة الأجهزة
- معرّف الجهاز الفريد
- تتبع أجهزة الحساب

---

## 7. بنية لوحة التحكم (Control Panel)

### الملفات الرئيسية

| الملف | الوظيفة |
|-------|---------|
| `index.html` | الصفحة الوحيدة (SPA) |
| `js/app.js` | `AppController` — المتحكم الرئيسي |
| `js/firebase-service.js` | `FirebaseService` — تكامل Firebase |
| `js/auth.js` | `AuthManager` — مصادقة المسؤول |
| `js/data.js` | `AccountingEngine` — المنطق المحاسبي |
| `js/accounting.js` | دوال المحاسبة |
| `js/provider-service.js` | `ProviderService` — رصيد المزود |

### وظائف لوحة التحكم

- **عرض أرصدة العملاء** (من Firestore مباشرة)
- **إيداع رصيد للعملاء** (يكتب لـ Firestore)
- **سحب رصيد العملاء**
- **عرض سجل العمليات** لكل عميل
- **ملخص مالي** (رصيد المزود، رصيد العملاء، البنوك)
- **إدارة حسابات البنوك**
- **الإشعارات للعملاء**

> [!NOTE]
> لوحة التحكم تتصل بـ Firebase مباشرة عبر REST API (بدون SDK Flutter).  
> تستخدم: `https://firestore.googleapis.com/v1/projects/al-qahoum/databases/(default)/documents`

### كاش لوحة التحكم
- `alqahoum_cached_customers_v2`: بيانات العملاء (5 دقائق)
- `alqahoum_cached_finance_summary`: الملخص المالي

---

## 8. قواعد العمل الحرجة

### حساب الصافي (Net Amount)

| الشبكة | الصيغة |
|--------|--------|
| يو (YOU) | `صافي = مبلغ ÷ 1.205` |
| باقي الشبكات | حقل منفصل للصافي |

### حساب السلفة (سلفة/Solfa)

```
سلفة يمن موبايل = 200 × نسبة الشبكة
```
> ⚠️ **لا** تضيف 200 مباشرة — اضربها في السعر/النسبة

### أنواع العمليات (`t` / `transactionType`)

| القيمة | المعنى |
|--------|--------|
| `'شحن'` | شحن هاتف بشبكة |
| `'تحويلات'` | تحويل لمشترك آخر (إرسال) |
| `'استلام'` | استلام تحويل (وارد) |
| `'السداد'` | سداد فاتورة (ماء/كهرباء/ألعاب) |
| `'إيداع'` | إيداع رصيد |
| `'سحب'` | سحب رصيد |

### نصوص البيان في التقارير (`formatReportStatementNote`)

```dart
// في report_detail_screens.dart
String formatReportStatementNote(Map tx) {
  final note = tx['note'] ?? '';
  final type = tx['t'] ?? tx['transactionType'] ?? '';
  
  if (note.contains('إيداع عبر الكاش') || note.contains('نقداً'))
    return 'مبلغ تأمين بسداد نقداً';
  
  if (type == 'تحويلات')  // صادر
    return 'تحويل إلى المشترك [name] ([phone])';
  
  if (type == 'استلام')   // وارد  
    return 'تحويل من المشترك [name] ([phone])';
  
  return note; // افتراضي
}
```

### `OrderReviewDialog.show()` — الاستخدام الصحيح

```dart
OrderReviewDialog.show(
  context,
  serviceName: 'اسم الخدمة',
  categoryName: 'الصنف',
  targetValue: 'رقم الهاتف',
  amount: '1000',
  rateDisplay: '10%',
  totalCost: 1100.0,
  // --- معاملات اختيارية (لا تحذف بل خصصها حسب السياق) ---
  title: 'تأكيد الطلب',
  serviceHeader: 'الخدمة',
  categoryHeader: 'الصنف',       // للكهرباء/الماء: 'الاسم'
  targetHeader: 'رقم الهاتف',    // للألعاب: 'رقم اللاعب'
  amountHeader: 'المبلغ',
  rateHeader: 'النسبة',
  costHeader: 'التكلفة',
  accentColor: StarTheme.primaryBerry,
  onConfirm: () { /* ... */ },
  onClose: () { /* ... */ },
);
```

---

## 9. نظام الألوان والثيم

### `StarTheme` (lib/theme/star_theme.dart)

| الثابت | اللون | الاستخدام |
|--------|-------|---------|
| `primaryBerry` | `#B20443` | اللون الأساسي |
| `primaryBlue` | `#B20443` | alias للتوافق (نفس اللون!) |
| `primaryDark` | `#7A002C` | الظلال |
| `primaryDeep` | `#52001D` | أعمق |
| `accentRose` | `#FF4D88` | التمييز |
| `textDark` | `#0F172A` | النصوص |
| `textMuted` | `#64748B` | النصوص الثانوية |
| `scaffoldLightBg` | `#F9F6FF` | خلفية الشاشات |

> [!NOTE]
> `primaryBlue` و `primaryBerry` هما **نفس اللون** `#B20443`. هذا مقصود للتوافق.

**التدرج الرئيسي (`meshGradient`):**
```
#D4145A → #B20443 → #8A0033 → #52001D (من أعلى لأسفل)
```

---

## 10. تدفق المصادقة

```
التطبيق يبدأ
    ↓
Firebase.initializeApp()
    ↓
AppConfigService.startRealtimeListener()   ← يراقب Lineage/app_config
    ↓
AppUpdateAndAuthGate
    ├── تحديث إجباري؟ → ForceUpdateScreen
    └── لا → AuthGate
            ├── مسجّل دخول؟ → StarHomeScreen
            └── لا → StarLoginScreen
                        ↓
                   signIn(phone/account, password)
                        ↓
                   phone@alqahoum.com (إذا ليس email)
                        ↓
                   FirebaseAuth.signInWithEmailAndPassword
```

---

## 11. تدفق الشحن الكامل

```
المستخدم يختار شبكة اتصالات
    ↓
شاشة الشبكة (yemen_mobile.dart / you.dart / ...)
    ↓
يدخل رقم الهاتف + المبلغ
    ↓
OrderReviewDialog.show() ← مراجعة الطلب
    ↓
onConfirm()
    ↓
TelecomApiService.recharge(phone, amount, network)
    ↓
POST https://star26.vercel.app/api/telecom
    ↓
نجح؟
├── نعم → recordTransaction() في Firestore
│         ↓ تحديث balance
│         ↓ SmsGatewayClient.send() (رسالة تأكيد)
│         ↓ RechargePaymentSuccessSheet
└── لا → رسالة خطأ
```

---

## 12. تدفق التحويل بين المشتركين

```
transfer_to_subscriber_screen.dart
    ↓
المستخدم يدخل رقم المستلم (رقم هاتف أو حساب)
    ↓
البحث في Firestore عن المستخدم
    ↓
جلب الاسم والهاتف الفعلي (7xxx) ← مهم!
    ↓
OrderReviewDialog.show()
    ↓
onConfirm()
    ↓
تحديث رصيد المرسل (خصم)
تحديث رصيد المستلم (إضافة)
    ↓
recordTransaction() للمرسل (نوع: 'تحويلات')
recordTransaction() للمستلم (نوع: 'استلام')
    ↓
SmsGatewayClient.send() لكليهما
    ↓
ورقة نجاح مع رقم الهاتف الفعلي (7xxx)
```

---

## 13. البيانات الثابتة (data/)

| الملف | المحتوى |
|-------|---------|
| `aden_net_packages.dart` | باقات عدن نت |
| `internet_packages.dart` | باقات إيمن نت / الإنترنت |
| `sabafon_packages.dart` | باقات سبأفون |
| `why_packages.dart` | باقات واي (Y) |
| `yemen_4g_packages.dart` | باقات يمن 4G |
| `yemen_mobile_packages.dart` | باقات يمن موبايل |
| `you_packages.dart` | باقات يو (YOU) |
| `banks_data.dart` | بيانات البنوك (من Firestore) |

---

## 14. الـ Webhook / API الخارجية

| الخدمة | الـ Endpoint | الغرض |
|--------|------------|-------|
| Telecom API | `https://star26.vercel.app/api/telecom` | شحن/استعلام الشبكات |
| SMS Gateway | `https://alqahoum2.vercel.app/api/sms-gateway` | إرسال رسائل |
| Firebase Firestore REST | `https://firestore.googleapis.com/v1/projects/al-qahoum/...` | لوحة التحكم |

---

## 15. الإعدادات المطلوبة للبيئة الجديدة

> [!IMPORTANT]
> هذه الملفات **غير موجودة في Git** ويجب إعدادها يدوياً:

1. **`android/app/google-services.json`** — Firebase config لـ Android
2. **`lib/firebase_options.dart`** — Firebase options لـ Flutter (مولّد بـ `flutterfire configure`)

### أوامر الإعداد:
```bash
# 1. تثبيت الحزم
flutter pub get

# 2. تحليل الكود
flutter analyze

# 3. بناء APK
flutter build apk --release

# 4. تشغيل لوحة التحكم (محلياً)
cd "Control Panel"
start-server.bat
# أو: python -m http.server 8080
```

---

## 16. مشاكل شائعة وحلولها

| المشكلة | السبب | الحل |
|---------|-------|------|
| `assignment_to_final_local` في `cleanPhone` | تعريف `final` خاطئ | استخدم `String cleanPhone =` بدلاً من `final` |
| `referenced_before_declaration` في `recipientPhone` | تعارض اسم متغير داخلي | سمّ المتغير الداخلي `fetchedRecipientPhone` |
| `edit_file` يفشل باستمرار | مسافات بيضاء مختلفة في الملف | استخدم Python script لاستبدال النص مباشرة |
| تحليل `flutter analyze` ينتهي بانتهاء الوقت | الملفات كثيرة | حلّل كل ملف منفرداً |
| `watchTransactions` يُرجع 10 فقط | قديم: كان بـ `limit=10` | الصحيح: `watchTransactions()` بدون limit |
| أيقونات الحقول معكوسة | تعارض RTL/LTR | المال يمين، الإلغاء يسار — ثابت لا يتغير |

---

## 17. المصطلحات المستخدمة في الكود

| عربي | Dart | معنى |
|------|------|------|
| شحن | `'شحن'` | Recharge |
| تحويل | `'تحويلات'` | Transfer out |
| استلام | `'استلام'` | Transfer in |
| السداد | `'السداد'` | Bill payment |
| إيداع | `'إيداع'` | Deposit |
| سحب | `'سحب'` | Withdrawal |
| سلفة | `solfa` | Advance/loan (200 ر.ي) |
| صافي | `net` | Net amount after discount |
| خزانة | `cabinet` | Local storage for favorites |
| مزود | `provider` | Telecom API provider |
| مشترك | `subscriber` | Customer/subscriber |
| عدن نت | `adenNet` | AdenNet telecom |
| إيمن نت | `emenNet` | EmenNet telecom |
| هاتف ثابت | `hatif` | Landline telephone |

---

## 18. ملاحظات للتطوير المستقبلي

> [!TIP]
> - عند إضافة شبكة اتصالات جديدة، اتبع نفس نمط `yemen_mobile.dart`
> - الحقل `net` في الـ transaction يجب أن يكون بالعربية (اسم الشبكة)
> - اختبر دائماً بـ `flutter analyze` قبل اعتبار أي تعديل مكتملاً
> - جميع الواجهات RTL — لا تستخدم `left/right` بل `start/end`

> [!WARNING]
> - لا تغيّر مسار Firestore `users/{uid}/transactions/history` — هذا ثابت
> - لا تغيّر صيغة `compact_v1` للـ transactions إلا بعد migration كاملة
> - رقم الحساب يجب أن يبدأ بـ `15` ويكون 9 أرقام كاملاً

---

## 19. تاريخ التعديلات الأخيرة (نوفمبر 2026)

| التاريخ | التعديل |
|---------|---------|
| نوف 2026 | عكس ترتيب أيقونات حقل المبلغ في جميع شاشات الاتصالات الست |
| نوف 2026 | إصلاح `transfer_to_subscriber_screen.dart` (cleanPhone, recipientPhone) |
| نوف 2026 | إزالة أزرار طباعة/مشاركة من ورقة نجاح التحويل |
| نوف 2026 | تحميل كل العمليات دون حد في `watchTransactions()` |
| نوف 2026 | تنسيق البيان في التقارير (`formatReportStatementNote`) |
| نوف 2026 | إصلاح رأس خدمات الكهرباء/الماء في `payment_services_screen.dart` |
| نوف 2026 | تسمية الإيداع النقدي: 'مبلغ تأمين بسداد نقداً' في لوحة التحكم |
| نوف 2026 | إصلاح `recharge_screen.dart` (targetHeader، categoryName لعدن نت) |

---

*تم إنشاء هذا الملف تلقائياً من سياق المحادثة بين صاحب المشروع وأداة الذكاء الاصطناعي.*
