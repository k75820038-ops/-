import 'package:flutter/material.dart';

class DailyReport {
  const DailyReport({
    required this.employee,
    required this.date,
    required this.startedAt,
    required this.endedAt,
    required this.received,
    required this.returned,
    required this.approved,
    this.rejected = const [],
  });

  final String employee, date, startedAt, endedAt;
  final int received, returned, approved;
  final List<({String book, String reason})> rejected;
}

class DailyReportsScreen extends StatelessWidget {
  const DailyReportsScreen({super.key, required this.reports});

  final List<DailyReport> reports;

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    String tr(String en, String ar) => isArabic ? ar : en;

    return Scaffold(
      appBar: AppBar(title: Text(tr('Daily reports', 'التقارير اليومية'))),
      body: reports.isEmpty
          ? Center(child: Text(tr('No reports yet', 'لا توجد تقارير')))
          : ListView(
        padding: const EdgeInsets.all(24),
        children: [
          for (final r in reports)
            Card(
              child: ExpansionTile(
                title: Text('${r.employee} - ${r.date}'),
                subtitle: Text(
                  '${tr('From', 'من')} ${r.startedAt} '
                      '${tr('to', 'إلى')} ${r.endedAt}',
                ),
                children: [
                  ListTile(
                    title: Text(
                      '${tr('Received', 'الواردة')}: ${r.received}\n'
                          '${tr('Returned', 'المرجعة')}: ${r.returned}\n'
                          '${tr('Approved', 'المقبولة')}: ${r.approved}\n'
                          '${tr('Rejected', 'المرفوضة')}: ${r.rejected.length}',
                    ),
                  ),
                  for (final item in r.rejected)
                    ListTile(
                      leading: const Icon(Icons.close),
                      title: Text(item.book),
                      subtitle: Text(item.reason),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}