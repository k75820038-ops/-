import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:library_app/services/api_client.dart';

class EmployeesScreen extends StatefulWidget {
  const EmployeesScreen({super.key});

  @override
  State<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends State<EmployeesScreen> {
  final api = ApiClient.instance;
  List<dynamic> employees = [];

  String tr(String en, String ar) =>
      Localizations.localeOf(context).languageCode == 'ar' ? ar : en;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() => run(() async {
    final response = await api.get('/owner/employees');
    if (mounted) setState(() => employees = response.data['data'] as List);
  });

  // بينفذ الطلب وبيعرض رسالة السيرفر إذا فشل
  Future<void> run(Future<void> Function() action) async {
    try {
      await action();
    } on DioException catch (e) {
      if (!mounted) return;
      final data = e.response?.data;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(data is Map
            ? '${data['message']}'
            : tr('Cannot reach the server', 'ما قدرنا نوصل للسيرفر')),
      ));
    }
  }

  Future<Map<String, String>?> ask(String title, Map<String, String> fields) {
    final values = <String, String>{};
    return showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Column(
            children: [
              for (final f in fields.entries)
                TextField(
                  decoration: InputDecoration(labelText: f.value),
                  onChanged: (v) => values[f.key] = v.trim(),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(tr('Cancel', 'إلغاء')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, values),
            child: Text(tr('Save', 'حفظ')),
          ),
        ],
      ),
    );
  }

  Future<void> add() async {
    final data = await ask(tr('New employee', 'موظف جديد'), {
      'name': tr('Name', 'الاسم'),
      'phone': tr('Phone', 'رقم الهاتف'),
      'age': tr('Age', 'العمر'),
      'address': tr('Address', 'العنوان'),
    });
    if (data == null) return;
    await run(() => api.post('/owner/employees', data: data));
    await load();
  }

  Future<void> promote() async {
    final data = await ask(tr('Promote a customer', 'ترقية زبون'), {
      'phone': tr('Phone', 'رقم الهاتف'),
    });
    if (data == null) return;
    await run(() => api.post('/owner/employees/promote', data: data));
    await load();
  }

  Future<void> remove(dynamic id) async {
    await run(() => api.delete('/owner/employees/$id'));
    await load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Employees', 'الموظفين'))),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Wrap(
            spacing: 12,
            children: [
              FilledButton.icon(
                onPressed: add,
                icon: const Icon(Icons.person_add),
                label: Text(tr('New employee', 'موظف جديد')),
              ),
              OutlinedButton(
                onPressed: promote,
                child: Text(tr('Promote a customer', 'ترقية زبون')),
              ),
              IconButton(onPressed: load, icon: const Icon(Icons.refresh)),
            ],
          ),
          const SizedBox(height: 16),
          for (final e in employees)
            Card(
              child: ListTile(
                title: Text('${e['name']}'),
                subtitle: Text('${e['phone']}'),
                trailing: IconButton(
                  icon: const Icon(Icons.person_remove),
                  onPressed: () => remove(e['id']),
                ),
              ),
            ),
        ],
      ),
    );
  }
}