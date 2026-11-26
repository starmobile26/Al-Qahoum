import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:myapp/screens/networks_screen.dart';
import 'package:myapp/screens/payment_services_screen.dart';
import 'package:myapp/screens/star_signup_screen.dart';
import 'package:myapp/services/star_mobile_api.dart';
import 'package:myapp/utils/arabic_text.dart';
import 'package:myapp/utils/arabic_amount_words.dart';
import 'package:myapp/utils/app_error_dialog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
  });



  test('repairs Arabic names decoded as Windows-1252', () {
    expect(repairMojibake('Ø¹Ø¨Ø¯Ø§Ù\u201eÙ\u201eÙ\u2021'), 'عبدالله');
    expect(repairMojibake('أحمد محمد'), 'أحمد محمد');
  });

  test('repairs and localizes network categories', () {
    final network = StarMobileNetwork.fromJson({
      'id': 'net-1',
      'name': 'Ø´Ø¨ÙƒØ©',
      'location': 'Ø³ÙŠØ¦ÙˆÙ†',
    });
    final cardClass = StarMobileCardClass.fromJson({
      'id': 'class-1',
      'name': 'Ø¨Ø§Ù‚Ø© Ø§Ù„Ø¥Ù†ØªØ±Ù†Øª',
      'price': 500,
      'dataLimit': '1 GB',
      'validity': '30 days',
    });

    expect(network.name, 'شبكة');
    expect(network.location, 'سيئون');
    expect(cardClass.name, 'باقة الإنترنت');
    expect(cardClass.dataLimit, '1 جيجابايت');
    expect(cardClass.validity, '30 أيام');
    expect(
        StarMobileCardClass.fromJson(cardClass.toJson()).name, cardClass.name);
  });

  test('writes payment amounts in Arabic words', () {
    expect(arabicYemeniRiyalAmountWords(100), 'مائة ريال يمني');
    expect(arabicYemeniRiyalAmountWords(3000), 'ثلاثة آلاف ريال يمني');
    expect(
      arabicYemeniRiyalAmountWords(2925),
      'ألفان و تسعمائة و خمسة و عشرون ريال يمني',
    );
  });

  test('network API uses bearer auth and documented request payloads',
      () async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final response = switch (body['action']) {
        'list_networks' => {
            'success': true,
            'data': [
              {
                'id': 'net-1',
                'name': 'شبكة تجريبية',
                'location': 'سيئون',
                'type': 'local',
              }
            ],
          },
        'list_classes' => {
            'success': true,
            'data': [
              {
                'id': 'class-1',
                'name': 'فئة تجريبية',
                'price': 500,
                'dataLimit': '1GB',
                'validity': 'يوم',
              }
            ],
          },
        'order' => {
            'success': true,
            'transactionId': 'TX-1',
            'data': {
              'cardNumber': '123456',
              'cardPassword': '654321',
              'price': 500,
            },
          },
        'lookup' => {
            'success': true,
            'data': {'subscriberName': 'مشترك تجريبي'},
          },
        _ => <String, dynamic>{'success': false},
      };
      return http.Response.bytes(
        utf8.encode(jsonEncode(response)),
        200,
        headers: const {'content-type': 'application/json; charset=utf-8'},
      );
    });
    final api = StarMobileApiService(client: client, apiKey: 'test-key');

    final networks = await api.fetchNetworks();
    final classes = await api.fetchClasses(networks.single.id);
    final order = await api.orderCard(
      networkId: networks.single.id,
      classId: classes.single.id,
    );
    final alwadi = await api.alwadiAction({
      'action': 'lookup',
      'number': '123456',
    });

    expect(networks.single.name, 'شبكة تجريبية');
    expect(classes.single.dataLimit, '1 جيجابايت');
    expect(order.cardNumber, '123456');
    expect(alwadi['success'], isTrue);
    expect(requests, hasLength(4));
    expect(
        requests.every(
            (request) => request.headers['Authorization'] == 'Bearer test-key'),
        isTrue);
    expect(jsonDecode(requests[1].body), {
      'action': 'list_classes',
      'networkId': 'net-1',
    });
    expect(jsonDecode(requests[2].body), {
      'action': 'order',
      'networkId': 'net-1',
      'classId': 'class-1',
    });
    expect(requests[3].url.path, '/api/external/v1/alwadi');
    expect(jsonDecode(requests[3].body), {
      'action': 'lookup',
      'number': '123456',
    });
  });

  testWidgets('shows saved networks in the favorites screen',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'star_mobile_favorite_networks_v1': [
        jsonEncode({
          'id': 'net-favorite',
          'name': 'شبكة المفضلة',
          'location': 'سيئون',
          'type': 'local',
        }),
      ],
    });

    await tester.pumpWidget(
      const MaterialApp(
        home: NetworksScreen(favoritesOnly: true),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('الشبكات المفضلة'), findsOneWidget);
    expect(find.text('شبكة المفضلة'), findsOneWidget);
    expect(find.text('سيئون'), findsOneWidget);

    final nameRect = tester.getRect(find.text('شبكة المفضلة'));
    final wifiRect = tester.getRect(find.byIcon(Icons.wifi_rounded));
    final favoriteRect = tester.getRect(find.byTooltip('إزالة من المفضلة'));
    expect(wifiRect.center.dx, greaterThan(nameRect.center.dx));
    expect(nameRect.center.dx, greaterThan(favoriteRect.center.dx));
    expect(wifiRect.left - nameRect.right, lessThanOrEqualTo(24));

    final wifiContainer = find
        .ancestor(
          of: find.byIcon(Icons.wifi_rounded),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Container &&
                widget.decoration is BoxDecoration &&
                (widget.decoration! as BoxDecoration).borderRadius ==
                    BorderRadius.circular(15),
          ),
        )
        .first;
    expect(tester.getSize(wifiContainer), const Size(50, 50));

    final favoriteButton = find.byTooltip('إزالة من المفضلة');
    final glassContainer = find
        .ancestor(
          of: favoriteButton,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Container &&
                widget.decoration is BoxDecoration &&
                (widget.decoration! as BoxDecoration).borderRadius ==
                    BorderRadius.circular(15),
          ),
        )
        .first;
    expect(tester.getSize(glassContainer), const Size(40, 40));
    final decoration =
        tester.widget<Container>(glassContainer).decoration! as BoxDecoration;
    expect(decoration.border, isA<Border>());
    expect(decoration.color, Colors.white.withValues(alpha: 0.16));
  });

  testWidgets('keeps cached networks visible when refresh fails',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'star_mobile_networks_cache_v1': [
        jsonEncode({
          'id': 'net-cached',
          'name': 'شبكة محفوظة',
          'location': 'تريم',
          'type': 'local',
        }),
      ],
      'star_mobile_networks_updated_v1':
          DateTime.now().subtract(const Duration(days: 2)).toIso8601String(),
    });

    await tester.pumpWidget(
      MaterialApp(home: NetworksScreen(api: _OfflineStarMobileApi())),
    );
    await tester.pumpAndSettle();

    expect(find.text('شبكة محفوظة'), findsOneWidget);
    expect(find.byTooltip('تحديث الشبكات من الخادم'), findsOneWidget);
    expect(find.textContaining('تعذر التحديث'), findsNothing);

    await tester.tap(find.byTooltip('تحديث الشبكات من الخادم'));
    await tester.pumpAndSettle();

    expect(find.text('شبكة محفوظة'), findsOneWidget);
  });

  testWidgets('does not refresh cached networks again within 24 hours',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'star_mobile_networks_cache_v1': [
        jsonEncode({
          'id': 'net-daily',
          'name': 'شبكة اليوم',
          'location': '',
          'type': 'local',
        }),
      ],
      'star_mobile_networks_updated_v1': DateTime.now().toIso8601String(),
    });
    final api = _CountingStarMobileApi();

    await tester.pumpWidget(
      MaterialApp(home: NetworksScreen(api: api)),
    );
    await tester.pumpAndSettle();

    expect(find.text('شبكة اليوم'), findsOneWidget);
    expect(api.networkFetchCount, 0);

    await tester.tap(find.byTooltip('تحديث الشبكات من الخادم'));
    await tester.pumpAndSettle();
    expect(api.networkFetchCount, 1);
  });

  testWidgets('shows cached network categories without internet',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'star_mobile_classes_cache_v1_net-offline': [
        jsonEncode({
          'id': 'class-cached',
          'name': 'فئة محفوظة',
          'price': 700,
          'dataLimit': '2 جيجابايت',
          'validity': 'أسبوع',
        }),
      ],
    });

    await tester.pumpWidget(
      MaterialApp(
        home: NetworkClassesScreen(
          network: const StarMobileNetwork(
            id: 'net-offline',
            name: 'شبكة محفوظة',
            location: '',
            type: 'local',
          ),
          api: _OfflineStarMobileApi(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('فئة محفوظة'), findsOneWidget);
    expect(find.text('2 جيجابايت'), findsOneWidget);
    expect(find.text('أسبوع'), findsOneWidget);
    expect(find.text('البيانات'), findsOneWidget);
    expect(find.text('الصلاحية'), findsOneWidget);
    expect(find.text('شراء الكرت'), findsOneWidget);
  });

  testWidgets('uses the network tile in categories and saves its favorite',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'star_mobile_classes_cache_v1_net-header': [
        jsonEncode({
          'id': 'class-header',
          'name': 'فئة محفوظة',
          'price': 500,
          'dataLimit': '1 جيجابايت',
          'validity': 'أسبوع',
        }),
      ],
    });

    await tester.pumpWidget(
      MaterialApp(
        home: NetworkClassesScreen(
          network: const StarMobileNetwork(
            id: 'net-header',
            name: 'شبكة الرأس',
            location: 'سيئون',
            type: 'local',
          ),
          api: _OfflineStarMobileApi(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final networkCard = find
        .ancestor(
          of: find.byIcon(Icons.wifi_rounded),
          matching: find.byType(Ink),
        )
        .first;
    expect(tester.getSize(networkCard).height, 90);
    expect(find.byTooltip('إضافة للمفضلة'), findsOneWidget);

    await tester.tap(find.byTooltip('إضافة للمفضلة'));
    await tester.pumpAndSettle();

    final storedFavorites = SharedPreferences.getInstance().then(
        (preferences) =>
            preferences.getStringList('star_mobile_favorite_networks_v1'));
    final saved = await storedFavorites;
    expect(saved, hasLength(1));
    expect(jsonDecode(saved!.single)['id'], 'net-header');
    expect(find.byTooltip('إزالة من المفضلة'), findsOneWidget);
  });

  testWidgets('shows an Arabic internet error when categories are not cached',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: NetworkClassesScreen(
          network: const StarMobileNetwork(
            id: 'net-no-cache',
            name: 'شبكة تجريبية',
            location: '',
            type: 'local',
          ),
          api: _OfflineStarMobileApi(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('خطأ'), findsOneWidget);
    expect(
      find.text('تعذر تحميل الفئات. تحقق من اتصالك بالإنترنت ثم أعد المحاولة.'),
      findsNWidgets(2),
    );
    expect(find.textContaining('غير متصل بالإنترنت'), findsNothing);

    await tester.tap(find.text('موافق'));
    await tester.pumpAndSettle();
  });

  testWidgets('confirms card purchase and shows a copyable receipt',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: NetworkClassesScreen(
          network: const StarMobileNetwork(
            id: 'net-buy',
            name: 'شبكة تجريبية',
            location: '',
            type: 'local',
          ),
          api: _PurchasingStarMobileApi(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('شراء الكرت'));
    await tester.pumpAndSettle();
    expect(find.text('تأكيد مدفوعات'), findsOneWidget);
    expect(find.text('مائة ريال يمني'), findsOneWidget);
    expect(find.text('الشبكة'), findsOneWidget);
    expect(find.text('الفئة'), findsOneWidget);

    await tester.tap(find.text('تأكيد الشراء'));
    await tester.pumpAndSettle();
    expect(find.text('تم شراء الكرت بنجاح'), findsOneWidget);
    expect(find.text('رقم العملية'), findsOneWidget);
    expect(find.text('تاريخ العملية'), findsOneWidget);
    expect(find.text('اسم الشبكة'), findsOneWidget);
    expect(find.text('رقم الكرت'), findsOneWidget);
    expect(find.text('123456'), findsOneWidget);
    expect(find.byType(SelectableText), findsNWidgets(2));
  });

  testWidgets('validates signup phone only after entry and cascades locations',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: StarSignupScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('يبدأ بـ7'), findsNothing);
    await tester.enterText(find.byType(TextField).at(1), '123456789');
    await tester.pump();
    expect(
      find.text('رقم الهاتف يجب أن يبدأ بـ7 ويتكون من 9 أرقام'),
      findsOneWidget,
    );
    expect(find.text('تأكيد كلمة المرور'), findsNothing);
    expect(find.text('مستخدم'), findsNothing);
    expect(find.text('مالك'), findsNothing);
    expect(find.text('اختر المديرية'), findsNothing);

    final governorateDropdown = find.byType(DropdownButtonFormField<String>);
    await tester.ensureVisible(governorateDropdown);
    await tester.tap(governorateDropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('أبين').last);
    await tester.pumpAndSettle();

    expect(find.text('اختر المديرية'), findsOneWidget);
    expect(find.text('رقم الهاتف يجب أن يبدأ بـ7 ويتكون من 9 أرقام'),
        findsOneWidget);
  });



  testWidgets('shows payment services as rows without removed services',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: PaymentServicesScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('منظومة الوادي'), findsOneWidget);
    expect(find.text('الكهرباء'), findsOneWidget);
    expect(find.text('المياه'), findsOneWidget);
    expect(find.text('تسديد رصيد'), findsNothing);
    expect(find.text('شبكة الصفاء'), findsNothing);
    expect(find.byType(SliverList), findsOneWidget);
    expect(find.byType(SliverGrid), findsNothing);
  });

  testWidgets('shows and dismisses the shared error dialog',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () =>
                    AppErrorDialog.show(context, 'تعذر إكمال العملية'),
                child: const Text('فتح الخطأ'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('فتح الخطأ'));
    await tester.pumpAndSettle();

    expect(find.text('خطأ'), findsOneWidget);
    expect(find.text('تعذر إكمال العملية'), findsOneWidget);
    expect(find.byType(Lottie), findsOneWidget);

    await tester.tap(find.text('موافق'));
    await tester.pumpAndSettle();

    expect(find.text('خطأ'), findsNothing);
  });

  testWidgets('translates English errors before showing the dialog',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () => AppErrorDialog.show(
                  context,
                  'SocketException: Failed host lookup',
                ),
                child: const Text('فتح الخطأ'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('فتح الخطأ'));
    await tester.pumpAndSettle();

    expect(
      find.text('تعذر الاتصال بالخادم. تحقق من اتصال الإنترنت وحاول مجدداً.'),
      findsOneWidget,
    );
    expect(find.textContaining('SocketException'), findsNothing);
  });
}

class _OfflineStarMobileApi extends StarMobileApiService {
  @override
  Future<List<StarMobileNetwork>> fetchNetworks() async {
    throw const StarMobileApiException('غير متصل بالإنترنت');
  }

  @override
  Future<List<StarMobileCardClass>> fetchClasses(String networkId) async {
    throw const StarMobileApiException('غير متصل بالإنترنت');
  }
}

class _CountingStarMobileApi extends StarMobileApiService {
  int networkFetchCount = 0;

  @override
  Future<List<StarMobileNetwork>> fetchNetworks() async {
    networkFetchCount++;
    return const [
      StarMobileNetwork(
        id: 'net-daily',
        name: 'شبكة اليوم',
        location: '',
        type: 'local',
      ),
    ];
  }
}

class _PurchasingStarMobileApi extends StarMobileApiService {
  @override
  Future<List<StarMobileCardClass>> fetchClasses(String networkId) async =>
      const [
        StarMobileCardClass(
          id: 'class-buy',
          name: 'باقة تجريبية',
          price: 100,
          dataLimit: '1 جيجابايت',
          validity: 'أسبوع',
        ),
      ];

  @override
  Future<StarMobileCardOrder> orderCard({
    required String networkId,
    required String classId,
    String? transId,
    String? backUrl,
  }) async =>
      const StarMobileCardOrder(
        transactionId: 'TX-100',
        cardNumber: '123456',
        cardPassword: '654321',
        price: 100,
      );
}
