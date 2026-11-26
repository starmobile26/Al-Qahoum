import 'package:flutter/material.dart';
import 'package:myapp/theme/star_theme.dart';

class ServicePlaceholderScreen extends StatelessWidget {
  final String title;
  final IconData icon;

  const ServicePlaceholderScreen({super.key, required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: StarTheme.scaffoldLightBg,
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
          title,
          style: StarTheme.font(
            fontSize: 19,
            fontWeight: FontWeight.w900,
            color: StarTheme.textDark,
          ),
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 72, color: StarTheme.primaryBerry),
              const SizedBox(height: 20),
              Text(title, style: Theme.of(context).textTheme.headlineSmall, textAlign: TextAlign.center),
              const SizedBox(height: 10),
              const Text('سيتم تنفيذ العملية من هذه الشاشة بعد ربط مزود الخدمة.', textAlign: TextAlign.center),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                label: const Text('العودة للرئيسية'),
                style: FilledButton.styleFrom(backgroundColor: StarTheme.primaryBerry),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
