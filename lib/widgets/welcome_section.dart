import 'package:flutter/material.dart';

import '../providers/locale_provider.dart';
import '../theme/app_colors.dart';

class WelcomeSection extends StatelessWidget {
  final LocaleProvider localeProvider;

  const WelcomeSection({super.key, required this.localeProvider});

  bool get isArabic => localeProvider.isArabic;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 195,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        image: const DecorationImage(
          image: AssetImage('assets/images/library.png'),
          fit: BoxFit.cover,
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              AppColors.primary.withOpacity(0.85),
              AppColors.primary.withOpacity(0.15),
            ],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              isArabic ? 'أهلاً بك في المكتبة' : 'Welcome to the Library',
              style: const TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: AppColors.white,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              isArabic ? 'اقرأ · اكتشف · تعلّم' : 'Read · Discover · Learn',
              style: const TextStyle(fontSize: 14, color: AppColors.white),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.secondary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                isArabic ? 'استكشف الكتب  ←' : 'Explore Books  →',
                style: const TextStyle(
                  color: AppColors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
