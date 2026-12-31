import 'package:flutter/material.dart';

import '../models/book.dart';
import '../providers/locale_provider.dart';
import '../widgets/availability_filter.dart';
import '../theme/app_colors.dart';

class SearchBarWidget extends StatelessWidget {
  final ValueChanged<String> onSearchChanged;
  final BookAvailability? selectedAvailability;
  final ValueChanged<BookAvailability?> onAvailabilityChanged;
  final LocaleProvider localeProvider;

  const SearchBarWidget({
    super.key,
    required this.onSearchChanged,
    required this.selectedAvailability,
    required this.onAvailabilityChanged,
    required this.localeProvider,
  });

  bool get isArabic => localeProvider.isArabic;

  String _t(String en, String ar) => isArabic ? ar : en;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 54,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.beige, width: 1),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.search_rounded,
                  color: AppColors.primary,
                  size: 23,
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: TextField(
                    onChanged: onSearchChanged,
                    decoration: InputDecoration(
                      hintText: _t('Search for books...', 'ابحث عن الكتب...'),
                      hintStyle: const TextStyle(
                        color: AppColors.greyText,
                        fontSize: 13,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        AvailabilityFilter(
          selectedAvailability: selectedAvailability,
          onAvailabilityChanged: onAvailabilityChanged,
          localeProvider: localeProvider,
        ),
      ],
    );
  }
}
