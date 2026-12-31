import 'package:flutter/material.dart';
import 'package:library_app/services/api_client.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  late Future<Map<String, dynamic>> stats = load();

  Future<Map<String, dynamic>> load() async {
    final response = await ApiClient.instance.get('/owner/statistics');
    return Map<String, dynamic>.from(response.data['data']);
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    String tr(String en, String ar) => isArabic ? ar : en;

    Widget line(String label, Object? value) =>
        ListTile(title: Text(label), trailing: Text('${value ?? 0}'));

    return FutureBuilder<Map<String, dynamic>>(
      future: stats,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: TextButton(
              onPressed: () => setState(() {
                stats = load();
              }),
              child: Text(tr('Retry', 'إعادة المحاولة')),
            ),
          );
        }
        final data = snapshot.data;
        if (data == null) {
          return const Center(child: CircularProgressIndicator());
        }
        final t = data['totals'];

        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text('${data['from']}  →  ${data['to']}'),
            Card(
              child: Column(
                children: [
                  line(tr('Income', 'الدخل'), '${t['income']} ل.س'),
                  line(tr('Orders', 'الطلبات'), t['orders']),
                  line(tr('Borrowed books', 'الكتب المستعارة'),
                      t['borrowed_books']),
                  line(tr('Overdue books', 'الكتب المتأخرة'),
                      t['overdue_books']),
                  line(tr('Books', 'الكتب'), t['books']),
                  line(tr('Customers', 'الزبائن'), t['customers']),
                  line(tr('Employees', 'الموظفين'), t['employees']),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(tr('Most requested books', 'أكتر الكتب طلباً')),
            Card(
              child: Column(
                children: [
                  for (final book in data['top_books'] as List)
                    line('${book['title']}', book['times']),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
