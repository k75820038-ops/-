import 'package:flutter/material.dart';

import '../providers/locale_provider.dart';
import '../services/api_client.dart';
import '../theme/app_colors.dart';

class CategoriesSection extends StatefulWidget {
  final String selectedCategory;
  final ValueChanged<String> onCategorySelected;
  final LocaleProvider localeProvider;

  const CategoriesSection({
    super.key,
    required this.selectedCategory,
    required this.onCategorySelected,
    required this.localeProvider,
  });

  @override
  State<CategoriesSection> createState() => _CategoriesSectionState();
}

class _CategoriesSectionState extends State<CategoriesSection> {
  List<String> categories = ['All'];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final response = await ApiClient.instance.get('/home/categories');
      final names = [
        for (final item in response.data['data'] as List)
          item['name'].toString(),
      ];
      if (mounted) setState(() => categories = ['All', ...names]);
    } catch (_) {
      // إذا فشل التحميل بيضل خيار "الكل" بس
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (context, index) => const SizedBox(width: 9),
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected = widget.selectedCategory == category;

          return GestureDetector(
            onTap: () => widget.onCategorySelected(category),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.lightBrown : AppColors.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isSelected ? AppColors.lightBrown : AppColors.beige,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                category == 'All' && widget.localeProvider.isArabic
                    ? 'الكل'
                    : category,
                style: TextStyle(
                  color: isSelected ? AppColors.white : AppColors.primary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}