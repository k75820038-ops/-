import 'package:flutter/material.dart';

import '../services/api_client.dart';

class ReadingHistoryScreen extends StatefulWidget {
  const ReadingHistoryScreen({super.key});

  @override
  State<ReadingHistoryScreen> createState() => _ReadingHistoryScreenState();
}

class _ReadingHistoryScreenState extends State<ReadingHistoryScreen> {
  late final Future<List<dynamic>> history = load();

  Future<List<dynamic>> load() async {
    final response =
    await ApiClient.instance.get('/home/profile/reading-history?per_page=100');
    return response.data['data'] as List;
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    String tr(String en, String ar) => isArabic ? ar : en;

    return Scaffold(
      appBar: AppBar(title: Text(tr('Reading History', 'سجل القراءة'))),
      body: FutureBuilder<List<dynamic>>(
        future: history,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text(tr('Could not load history', 'تعذّر تحميل السجل')),
            );
          }
          final items = snapshot.data;
          if (items == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (items.isEmpty) {
            return Center(
              child: Text(tr('No returned books yet', 'لا توجد كتب مرجعة بعد')),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              for (final item in items)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.menu_book_outlined),
                    title: Text('${item['title']}'),
                    subtitle: Text(
                      '${item['author']}\n'
                          '${tr('Returned', 'رجع')}: ${item['returned_at'] ?? '—'}',
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}