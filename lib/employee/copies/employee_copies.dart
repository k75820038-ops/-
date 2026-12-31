import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../services/api_client.dart';

class EmployeeCopies extends StatefulWidget {
  const EmployeeCopies({super.key, required this.isArabic});

  final bool isArabic;

  @override
  State<EmployeeCopies> createState() => _EmployeeCopiesState();
}

class _EmployeeCopiesState extends State<EmployeeCopies> {
  final api = ApiClient.instance;
  List<dynamic> books = [];
  List<dynamic> copies = [];
  int? bookId;
  bool showDeleted = false;

  String tr(String en, String ar) => widget.isArabic ? ar : en;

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

  Future<void> loadBooks() => run(() async {
    final response = await api.get('/dashboard/books?per_page=100');
    if (mounted) setState(() => books = response.data['data'] as List);
  });

  Future<void> loadCopies() async {
    setState(() => copies = []);
    if (!showDeleted && bookId == null) return;

    await run(() async {
      final path = showDeleted
          ? '/dashboard/book-copies/trashed'
          : '/dashboard/books/$bookId/copies';
      final response = await api.get('$path?per_page=100');
      if (mounted) setState(() => copies = response.data['data'] as List);
    });
  }

  Future<void> findByCode(String code) => run(() async {
    if (code.trim().isEmpty) return loadCopies();
    final response = await api.get(
      '/dashboard/book-copies/code/${Uri.encodeComponent(code.trim())}',
    );
    if (mounted) {
      setState(() {
        showDeleted = false;
        copies = [response.data['data']];
      });
    }
  });

  Future<void> add() async {
    await run(() => api.post('/dashboard/book-copies',
        data: {'book_id': bookId, 'quantity': 1}));
    await loadCopies();
  }

  Future<void> removeOrRestore(dynamic id) async {
    await run(() => showDeleted
        ? api.patch('/dashboard/book-copies/$id/restore')
        : api.delete('/dashboard/book-copies/$id'));
    await loadCopies();
  }

  @override
  void initState() {
    super.initState();
    loadBooks();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        TextField(
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            labelText: tr('Search by code (press Enter)', 'بحث بالرمز (اكبس Enter)'),
          ),
          onSubmitted: findByCode,
        ),
        const SizedBox(height: 12),
        DropdownButton<int>(
          isExpanded: true,
          value: bookId,
          hint: Text(tr('Choose a book', 'اختر الكتاب')),
          onTap: loadBooks,
          items: [
            for (final b in books)
              DropdownMenuItem(
                value: int.parse('${b['id']}'),
                child: Text('${b['title']}'),
              ),
          ],
          onChanged: (value) {
            setState(() {
              bookId = value;
              showDeleted = false;
            });
            loadCopies();
          },
        ),
        Wrap(
          spacing: 12,
          children: [
            FilledButton.icon(
              onPressed: bookId == null || showDeleted ? null : add,
              icon: const Icon(Icons.add),
              label: Text(tr('Add copy', 'إضافة نسخة')),
            ),
            FilterChip(
              label: Text(tr('Deleted', 'المحذوفة')),
              selected: showDeleted,
              onSelected: (value) {
                setState(() => showDeleted = value);
                loadCopies();
              },
            ),
          ],
        ),
        const SizedBox(height: 16),
        for (final copy in copies)
          Card(
            child: ListTile(
              title: Text('${copy['copy_code']}'),
              subtitle: Text('${copy['status']}'),
              trailing: IconButton(
                icon: Icon(
                  showDeleted ? Icons.restore : Icons.delete_outline,
                ),
                onPressed: () => removeOrRestore(copy['id']),
              ),
            ),
          ),
      ],
    );
  }
}