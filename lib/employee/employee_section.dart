import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';

class EmployeeSection {
  final IconData icon;
  final String titleAr;
  final String titleEn;

  const EmployeeSection({
    required this.icon,
    required this.titleAr,
    required this.titleEn,
  });
}

const List<EmployeeSection> sections = [
  EmployeeSection(
    icon: Icons.dashboard_outlined,
    titleAr: 'الرئيسية',
    titleEn: 'Overview',
  ),
  EmployeeSection(
    icon: Icons.menu_book_outlined,
    titleAr: 'إدارة الكتب',
    titleEn: 'Books',
  ),
  EmployeeSection(
    icon: Icons.copy_outlined,
    titleAr: 'إدارة النسخ',
    titleEn: 'Copies',
  ),
  EmployeeSection(
    icon: Icons.category_outlined,
    titleAr: 'التصنيفات',
    titleEn: 'Categories',
  ),
  EmployeeSection(
    icon: Icons.receipt_long_outlined,
    titleAr: 'طلبات الاستعارة',
    titleEn: 'Borrow Requests',
  ),
  EmployeeSection(
    icon: Icons.local_shipping_outlined,
    titleAr: 'تسليم الكتب',
    titleEn: 'Deliveries',
  ),
  EmployeeSection(
    icon: Icons.assignment_return_outlined,
    titleAr: 'إرجاع الكتب',
    titleEn: 'Returns',
  ),
];