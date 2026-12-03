import 'package:flutter/material.dart';
import '../theme/star_theme.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: true,
          title: Text(
            'سياسة الخصوصية',
            style: StarTheme.font(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: StarTheme.textDark,
            ),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_forward_ios_rounded, size: 20),
            color: StarTheme.textDark,
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: StarTheme.primaryLighter,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.privacy_tip_rounded,
                      color: Color.fromARGB(255, 20, 18, 19),
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'سياسة الخصوصية',
                          style: StarTheme.font(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: StarTheme.textDark,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'تطبيق وفاق للسداد الإلكتروني',
                          style: StarTheme.font(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: StarTheme.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Divider(height: 24, color: Color(0xFFE9EDF2)),
              _buildSectionCard(
                number: '1',
                title: 'مقدمة',
                content:
                    'نحن في تطبيق وفاق للسداد الإلكتروني نحترم خصوصية المستخدمين ونسعى إلى حماية بياناتهم الشخصية والمالية.\n\nتوضح هذه السياسة كيفية جمع البيانات واستخدامها ومعالجتها وحمايتها عند استخدام التطبيق وخدماته.\n\nباستخدامك للتطبيق، فإنك توافق على هذه السياسة والشروط والأحكام الواردة فيها.',
              ),
              _buildSectionCard(
                number: '2',
                title: 'البيانات التي نقوم بجمعها',
                content:
                    'قد نقوم بجمع ومعالجة البيانات التالية بحسب الخدمات التي تستخدمها:\n'
                    '• الاسم الشخصي.\n'
                    '• رقم الهاتف.\n'
                    '• البريد الإلكتروني، إن وجد.\n'
                    '• بيانات الحساب وتسجيل الدخول.\n'
                    '• رصيد المستخدم والمحفظة.\n'
                    '• تفاصيل عمليات الشحن والسداد والشراء.\n'
                    '• أرقام العمليات والمراجع وتواريخ المعاملات.\n'
                    '• بيانات الجهاز الضرورية لتشغيل التطبيق وحمايته.\n'
                    '• رمز الجهاز الخاص باستقبال الإشعارات.',
              ),
              _buildSectionCard(
                number: '3',
                title: 'صلاحيات الجهاز',
                content: 'قد يطلب التطبيق بعض الصلاحيات لتوفير وظائفه، ومنها:\n'
                    '• الكاميرا: لاستخدامها في مسح رموز QR أو تنفيذ الوظائف التي تتطلب التصوير.\n'
                    '• الإشعارات: لإرسال تنبيهات حول حالة العمليات والتحديثات المهمة.\n\n'
                    'لا يتم طلب الصلاحيات إلا عند الحاجة إلى الوظيفة المرتبطة بها، ويمكن للمستخدم التحكم في أذونات التطبيق من إعدادات جهازه.',
              ),
              _buildSectionCard(
                number: '4',
                title: 'استخدام البيانات',
                content: 'نستخدم البيانات للأغراض التالية:\n'
                    '• إنشاء حسابات المستخدمين وإدارتها.\n'
                    '• تنفيذ عمليات الشحن والسداد والشراء.\n'
                    '• عرض الأرصدة وسجل المعاملات.\n'
                    '• إرسال إشعارات حالة العمليات.\n'
                    '• حماية الحسابات من الاستخدام غير المصرح به.\n'
                    '• تحسين أداء التطبيق ومعالجة الأخطاء.\n'
                    '• تقديم الدعم الفني للمستخدمين.',
              ),
              _buildSectionCard(
                number: '5',
                title: 'حماية البيانات',
                content:
                    'نلتزم باتخاذ الإجراءات التقنية والتنظيمية المناسبة لحماية بيانات المستخدمين من الوصول غير المصرح به أو التعديل أو الفقدان.',
              ),
              _buildSectionCard(
                number: '6',
                title: 'مشاركة البيانات مع أطراف أخرى',
                content: 'لا نقوم ببيع البيانات الشخصية للمستخدمين.\n\n'
                    'قد تتم مشاركة البيانات الضرورية مع الجهات التي تقدم خدمات تشغيل التطبيق أو تنفيذ المعاملات، مثل:\n'
                    '• مزودي خدمات الشحن والسداد.\n'
                    '• الشبكات ومقدمي الخدمات الإلكترونية.\n'
                    '• مزودي خدمات البنية التحتية والتخزين.\n'
                    '• الجهات المختصة عند وجود التزام قانوني.\n\n'
                    'وتقتصر المشاركة على البيانات اللازمة لتقديم الخدمة أو الوفاء بالالتزامات القانونية.',
              ),
              _buildSectionCard(
                number: '7',
                title: 'المعاملات والأرصدة',
                content:
                    'تُسجل عمليات الشحن والشراء والسداد داخل النظام بهدف توثيق المعاملات ومراجعتها.\n\n'
                    'يتحمل المستخدم مسؤولية التأكد من صحة بيانات العمليات قبل تأكيدها.\n\n'
                    'وقد يتم الاحتفاظ بسجلات المعاملات للمدة اللازمة لأغراض المحاسبة والمراجعة وحل النزاعات ومنع الاحتيال.',
              ),
              _buildSectionCard(
                number: '8',
                title: 'مسؤولية المستخدم',
                content: 'يلتزم المستخدم بما يلي:\n'
                    '• تقديم بيانات صحيحة عند التسجيل.\n'
                    '• المحافظة على سرية بيانات تسجيل الدخول.\n'
                    '• عدم مشاركة الحساب مع أشخاص غير مصرح لهم.\n'
                    '• عدم استغلال التطبيق في أنشطة غير قانونية.\n'
                    '• عدم محاولة الوصول إلى حسابات أو بيانات مستخدمين آخرين.',
              ),
              _buildSectionCard(
                number: '9',
                title: 'الاحتفاظ بالبيانات وحذفها',
                content:
                    'نحتفظ ببيانات المستخدم طالما كانت هناك حاجة لتقديم الخدمات أو الوفاء بالالتزامات القانونية والتشغيلية.\n\n'
                    'يحق للمستخدم طلب حذف حسابه وبياناته الشخصية من خلال الوسائل المتاحة داخل التطبيق أو التواصل مع الدعم الفني.\n\n'
                    'عند استلام طلب الحذف والتحقق منه، تتم معالجة الطلب وحذف البيانات المرتبطة بالحساب، باستثناء البيانات التي يتطلب الاحتفاظ بها لأسباب قانونية أو أمنية مشروعة، مع توضيح ذلك للمستخدم.',
              ),
              _buildSectionCard(
                number: '10',
                title: 'حقوق المستخدم',
                content: 'يحق للمستخدم:\n'
                    '• طلب معرفة البيانات التي يحتفظ بها التطبيق.\n'
                    '• طلب تصحيح البيانات غير الصحيحة.\n'
                    '• طلب حذف حسابه وبياناته وفق الإجراءات المعمول بها.\n'
                    '• التحكم في أذونات التطبيق من إعدادات الجهاز.\n'
                    '• التواصل مع الدعم الفني بشأن خصوصيته وبياناته.',
              ),
              _buildSectionCard(
                number: '11',
                title: 'التعديلات على السياسة',
                content:
                    'نحتفظ بحق تحديث سياسة الخصوصية وشروط الاستخدام عند الحاجة.\n\n'
                    'وسيتم الإعلان عن التعديلات المهمة من خلال التطبيق أو وسائل التواصل الرسمية.',
              ),
              _buildSectionCard(
                number: '12',
                title: 'التواصل معنا',
                content:
                    'للاستفسارات المتعلقة بسياسة الخصوصية أو البيانات الشخصية أو طلبات حذف الحساب، يمكن التواصل مع فريق الدعم الفني لتطبيق وفاق للسداد الإلكتروني.',
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required String number,
    required String title,
    required String content,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 28,
                child: Text(
                  number.padLeft(2, '0'),
                  style: StarTheme.font(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: StarTheme.primaryBerry,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  title,
                  style: StarTheme.font(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: StarTheme.textDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          ..._buildPolicyContent(content),
          const SizedBox(height: 14),
          const Divider(height: 1, color: Color(0xFFE9EDF2)),
        ],
      ),
    );
  }

  List<Widget> _buildPolicyContent(String content) {
    final widgets = <Widget>[];
    var previousWasBlank = false;

    for (final rawLine in content.split('\n')) {
      final line = rawLine.trim();
      if (line.isEmpty) {
        if (widgets.isNotEmpty && !previousWasBlank) {
          widgets.add(const SizedBox(height: 7));
        }
        previousWasBlank = true;
        continue;
      }

      previousWasBlank = false;
      if (line.startsWith('•')) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Container(
                    width: 5,
                    height: 5,
                    decoration: const BoxDecoration(
                      color: Colors.black87,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    line.substring(1).trim(),
                    style: StarTheme.font(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF334155),
                      height: 1.55,
                    ),
                    textAlign: TextAlign.right,
                  ),
                ),
              ],
            ),
          ),
        );
      } else {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: Text(
              line,
              style: StarTheme.font(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF334155),
                height: 1.55,
              ),
              textAlign: TextAlign.right,
            ),
          ),
        );
      }
    }

    return widgets;
  }
}
