import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../services/api_client.dart';

class EmployeeCategories extends StatefulWidget {
  const EmployeeCategories({super.key, required this.isArabic});

  final bool isArabic;

  @override
  State<EmployeeCategories> createState() => _EmployeeCategoriesState();
}

class _EmployeeCategoriesState extends State<EmployeeCategories> {
  final api = ApiClient.instance;
  List<dynamic> categories = [];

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
    final response = await api.get('/home/categories');
    if (mounted) {
      setState(() => categories = response.data['data'] as List);
    }
  });

  Future<void> edit([dynamic category]) async {
    var name = '${category?['name'] ?? ''}';

    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(category == null
            ? tr('Add category', 'إضافة تصنيف')
            : tr('Rename category', 'تعديل التصنيف')),
        content: TextFormField(
          initialValue: name,
          autofocus: true,
          onChanged: (value) => name = value.trim(),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(tr('Save', 'حفظ')),
          ),
        ],
      ),
    );

    if (ok != true || name.isEmpty) return;

    await run(() => category == null
        ? api.post('/dashboard/categories', data: {'name': name})
        : api.put('/dashboard/categories/${category['id']}',
        data: {'name': name}));
    await load();
  }

  Future<void> remove(dynamic id) async {
    await run(() => api.delete('/dashboard/categories/$id'));
    await load();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: FilledButton.icon(
            onPressed: () => edit(),
            icon: const Icon(Icons.add),
            label: Text(tr('Add category', 'إضافة تصنيف')),
          ),
        ),
        const SizedBox(height: 16),
        for (final category in categories)
          Card(
            child: ListTile(
              title: Text('${category['name']}'),
              trailing: Wrap(
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => edit(category),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => remove(category['id']),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}