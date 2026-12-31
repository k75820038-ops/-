import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:library_app/theme/app_colors.dart';

class MoneyChart extends StatelessWidget {
  const MoneyChart({super.key, required this.revenue});

  final Map<String, double> revenue; // الشهر -> الدخل المؤكد

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final months = revenue.keys.toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isArabic ? 'رصيد المحفظة' : 'Wallet balance',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 240,
              child: revenue.isEmpty
                  ? Center(
                child: Text(isArabic ? 'لا توجد بيانات' : 'No data yet'),
              )
                  : LineChart(
                LineChartData(
                  minY: 0,
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(),
                    rightTitles: const AxisTitles(),
                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: true, reservedSize: 48,maxIncluded: false,),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 32,
                        interval: 1, // اسم واحد لكل شهر
                        getTitlesWidget: (value, meta) => Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(months[value.toInt()]),
                        ),
                      ),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: [
                        for (var i = 0; i < months.length; i++)
                          FlSpot(i.toDouble(), revenue[months[i]]!),
                      ],
                      isCurved: false, // خطوط حادة متل التداول
                      color: AppColors.terracotta,
                      barWidth: 3,
                      dotData: const FlDotData(show: true),
                      belowBarData: BarAreaData(
                        show: true,
                        color: AppColors.terracotta.withValues(alpha: 0.15),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}