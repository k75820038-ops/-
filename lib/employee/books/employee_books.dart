import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../services/api_client.dart';
import 'book_form_dialog.dart';

class EmployeeBook {
  EmployeeBook(this.title, this.author, {this.busy = false});

  String title;
  String author;
  final bool busy;
  bool deleted = false;
  Map<String, dynamic> details = {};
}

class EmployeeBooks extends StatefulWidget {
  const EmployeeBooks({
    super.key,
    required this.isArabic,
    required this.books,
    this.categories = const {},
  });

  final bool isArabic;
  final List<EmployeeBook> books;
  final Map<int, String> categories;

  @override
  State<EmployeeBooks> createState() => _EmployeeBooksState();
}

class _EmployeeBooksState extends State<EmployeeBooks> {
  final api = ApiClient.instance;
  String query = '';
  bool showDeleted = false;

  String tr(String en, String ar) => widget.isArabic ? ar : en;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> run(Future<void> Function() action) async {
    try {
      await action();
    } on DioException catch (e) {
      if (!mounted) return;
      final data = e.response?.data;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(data is Map ? '${data['message']}' : '${e.message}'),
      ));
    }
  }

  Future<void> load() => run(() async {
    final path = showDeleted ? '/dashboard/books/trashed' : '/dashboard/books';
    final response = await api.get('$path?per_page=100');
    final result = [
      for (final b in response.data['data'] as List)
        EmployeeBook('${b['title']}', '${b['author']}')
          ..deleted = showDeleted
          ..details = Map<String, dynamic>.from(b),
    ];
    if (!mounted) return;
    setState(() {
      widget.books
        ..clear()
        ..addAll(result);
    });
  });

  Future<void> edit([EmployeeBook? book]) async {
    var categories = <int, String>{};
    await run(() async {
      final response = await api.get('/home/categories');
      categories = {
        for (final c in response.data['data'] as List)
          int.parse('${c['id']}'): '${c['name']}',
      };
    });
    if (!mounted || categories.isEmpty) return;

    final data = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => BookFormDialog(
        isArabic: widget.isArabic,
        categories: categories,
        initial: book == null
            ? null
            : {
          ...book.details,
          'category_id': int.tryParse('${book.details['category_id']}'),
        },
      ),
    );
    if (data == null) return;

    final quantity = data.remove('quantity');

    await run(() async {
      if (book != null) {
        await api.put('/dashboard/books/${book.details['id']}', data: data);
        return;
      }
      final response = await api.post('/dashboard/books', data: data);
      if (quantity != null) {
        await api.post('/dashboard/book-copies', data: {
          'book_id': response.data['data']['id'],
          'quantity': quantity,
        });
      }
    });
    await load();
  }

  Future<void> remove(EmployeeBook book) async {
    await run(() => api.delete('/dashboard/books/${book.details['id']}'));
    await load();
  }

  Future<void> restore(EmployeeBook book) async {
    await run(
            () => api.patch('/dashboard/books/${book.details['id']}/restore'));
    await load();
  }

  Future<void> showDetails(EmployeeBook book) async {
    final d = book.details;
    List<dynamic> copies = [];

    await run(() async {
      final response =
      await api.get('/dashboard/books/${d['id']}/copies?per_page=100');
      copies = response.data['data'] as List;
    });
    if (!mounted) return;

    final rows = {
      tr('Author', 'المؤلف'): d['author'],
      tr('Category', 'التصنيف'): d['category']?['name'],
      tr('Price per day', 'سعر اليوم'): d['price'],
      tr('Publisher', 'دار النشر'): d['publisher'],
      tr('Year', 'سنة النشر'): d['publication_year'],
      tr('Pages', 'عدد الصفحات'): d['pages'],
      tr('Description', 'الوصف'): d['description'],
    };

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(book.title),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final row in rows.entries)
                  Text('${row.key}: ${row.value ?? '—'}'),
                const Divider(),
                Text(tr('Copies', 'النسخ')),
                for (final c in copies)
                  Text('${c['copy_code']}  •  ${c['status']}'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visible = widget.books.where((book) =>
        '${book.title} ${book.author}'
            .toLowerCase()
            .contains(query.toLowerCase()));

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        TextField(
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            labelText: tr('Search', 'بحث'),
          ),
          onChanged: (value) => setState(() => query = value),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          children: [
            FilledButton.icon(
              onPressed: () => edit(),
              icon: const Icon(Icons.add),
              label: Text(tr('Add book', 'إضافة كتاب')),
            ),
            FilterChip(
              label: Text(tr('Deleted', 'المحذوفة')),
              selected: showDeleted,
              onSelected: (value) {
                setState(() => showDeleted = value);
                load();
              },
            ),
          ],
        ),
        const SizedBox(height: 16),
        for (final book in visible)
          Card(
            child: ListTile(
              title: Text(book.title),
              isThreeLine: true,
              onTap: book.deleted ? null : () => showDetails(book),
              subtitle: Text(
                '${book.author}\n'
                    '${tr('Total', 'الكل')}: ${book.details['total_copies'] ?? 0}  •  '
                    '${tr('Available', 'متاحة')}: ${book.details['available_copies'] ?? 0}  •  '
                    '${tr('Reserved', 'محجوزة')}: ${book.details['reserved_copies'] ?? 0}  •  '
                    '${tr('Borrowed', 'معارة')}: ${book.details['borrowed_copies'] ?? 0}',
              ),
              trailing: book.deleted
                  ? IconButton(
                icon: const Icon(Icons.restore),
                onPressed: () => restore(book),
              )
                  : Wrap(
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => edit(book),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => remove(book),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}