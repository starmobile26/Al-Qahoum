import 'package:flutter/material.dart';
import '../theme/star_theme.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0.5,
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
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      StarTheme.primaryBerry,
                      Color(0xFF8B104E),
                    ],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: StarTheme.primaryBerry.withValues(alpha: 0.25),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.privacy_tip_rounded,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'سياسة الخصوصية وشروط وأحكام الاستخدام',
                      style: StarTheme.font(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'تطبيق القحوم للسداد الإلكتروني',
                      style: StarTheme.font(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              _buildSectionCard(
                number: '1',
                title: 'مقدمة',
                content:
                    'نحن في تطبيق القحوم للسداد الإلكتروني نحترم خصوصية المستخدمين ونسعى إلى حماية بياناتهم الشخصية والمالية.\n\nتوضح هذه السياسة كيفية جمع البيانات واستخدامها ومعالجتها وحمايتها عند استخدام التطبيق وخدماته.\n\nباستخدامك للتطبيق، فإنك توافق على هذه السياسة والشروط والأحكام الواردة فيها.',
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
                content:
                    'قد يطلب التطبيق بعض الصلاحيات لتوفير وظائفه، ومنها:\n'
                    '• جهات الاتصال: لاستخدامها في تسهيل اختيار أرقام الهواتف عند تنفيذ عمليات الشحن، إذا كانت هذه الميزة متاحة.\n'
                    '• الكاميرا: لاستخدامها في مسح رموز QR أو تنفيذ الوظائف التي تتطلب التصوير.\n'
                    '• الإشعارات: لإرسال تنبيهات حول حالة العمليات والتحديثات المهمة.\n\n'
                    'لا يتم طلب الصلاحيات إلا عند الحاجة إلى الوظيفة المرتبطة بها، ويمكن للمستخدم التحكم في أذونات التطبيق من إعدادات جهازه.',
              ),

              _buildSectionCard(
                number: '4',
                title: 'استخدام البيانات',
                content:
                    'نستخدم البيانات للأغراض التالية:\n'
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
                content:
                    'لا نقوم ببيع البيانات الشخصية للمستخدمين.\n\n'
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
                content:
                    'يلتزم المستخدم بما يلي:\n'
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
                content:
                    'يحق للمستخدم:\n'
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
                    'للاستفسارات المتعلقة بسياسة الخصوصية أو البيانات الشخصية أو طلبات حذف الحساب، يمكن التواصل مع فريق الدعم الفني لتطبيق القحوم للسداد الإلكتروني.',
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
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEDF2F7), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: StarTheme.primaryLighter,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Text(
                  number,
                  style: StarTheme.font(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: StarTheme.primaryBerry,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: StarTheme.font(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: StarTheme.textDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            content,
            style: StarTheme.font(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF475569),
              height: 1.7,
            ),
            textAlign: TextAlign.justify,
          ),
        ],
      ),
    );
  }
}

