import 'package:flutter/material.dart';

import '../models/book.dart';
import '../providers/locale_provider.dart';
import '../theme/app_colors.dart';

class AvailabilityFilter extends StatelessWidget {
  final BookAvailability? selectedAvailability;
  final ValueChanged<BookAvailability?> onAvailabilityChanged;
  final LocaleProvider localeProvider;

  const AvailabilityFilter({
    super.key,
    required this.selectedAvailability,
    required this.onAvailabilityChanged,
    required this.localeProvider,
  });

  bool get isArabic => localeProvider.isArabic;

  String _t(String en, String ar) => isArabic ? ar : en;

  static const List<String> filters = ['All Books', 'Available', 'Borrowed'];

  BookAvailability? _getAvailability(String filter) {
    switch (filter) {
      case 'Available':
        return BookAvailability.available;
      case 'Borrowed':
        return BookAvailability.borrowed;
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 54,
      width: 54,
      decoration: BoxDecoration(
        color: AppColors.secondary,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.secondary.withOpacity(0.16),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: PopupMenuButton<String>(
        tooltip: _t('Filter books', 'تصفية الكتب'),
        padding: EdgeInsets.zero,
        icon: const Icon(Icons.tune_rounded, color: AppColors.white, size: 22),
        color: AppColors.card,
        elevation: 5,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        onSelected: (value) {
          onAvailabilityChanged(_getAvailability(value));
        },
        itemBuilder: (context) {
          return filters.map((filter) {
            return PopupMenuItem<String>(
              value: filter,
              child: Text(
                filter == 'All Books'
                    ? _t('All Books', 'كل الكتب')
                    : filter == 'Available'
                    ? _t('Available', 'متوفر')
                    : _t('Borrowed', 'مُعار'),
                style: const TextStyle(color: AppColors.primary, fontSize: 14),
              ),
            );
          }).toList();
        },
      ),
    );
  }
}
