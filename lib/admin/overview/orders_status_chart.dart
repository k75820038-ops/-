import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:library_app/theme/app_colors.dart';

import 'recent_orders_table.dart';

class OrdersStatusChart extends StatelessWidget {
  const OrdersStatusChart({super.key, required this.orders});

  final List<RecentOrder> orders;

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    String tr(String en, String ar) => isArabic ? ar : en;

    final statuses = {
      'preparing': tr('Preparing', 'قيد التحضير'),
      'shipped': tr('Dispatched', 'مرسلة'),
      'received': tr('Received', 'مستلمة'),
      'rejected': tr('Rejected', 'مرفوضة'),
    };
    final keys = statuses.keys.toList();
    const colors = [
      Color(0xFFC89B6D), // قيد التحضير: رملي
      Color(0xFF8A8A5C), // مرسلة: زيتي
      AppColors.primary, // مستلمة: بني غامق
      AppColors.terracotta, // مرفوضة: ترابي محمر
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('Orders by status', 'الطلبات حسب الحالة'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 20),
            if (orders.isEmpty)
              Center(child: Text(tr('No orders yet', 'لا توجد طلبات')))
            else ...[
              SizedBox(
                height: 240,
                child: PieChart(
                  PieChartData(
                    sectionsSpace: 2,
                    centerSpaceRadius: 50, // خليها 0 إذا بدك دائرة كاملة
                    sections: [
                      for (var i = 0; i < keys.length; i++)
                        if (orders.any((o) => o.status == keys[i]))
                          PieChartSectionData(
                            value: orders
                                .where((o) => o.status == keys[i])
                                .length
                                .toDouble(),
                            title:
                            '${orders.where((o) => o.status == keys[i]).length}',
                            color: colors[i],
                            radius: 60,
                            titleStyle: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 16,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < keys.length; i++)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.circle, size: 12, color: colors[i]),
                        const SizedBox(width: 6),
                        Text(statuses[keys[i]]!),
                      ],
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}