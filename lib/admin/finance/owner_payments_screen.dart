import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:library_app/services/api_client.dart';

class OwnerPaymentsScreen extends StatefulWidget {
  const OwnerPaymentsScreen({super.key});

  @override
  State<OwnerPaymentsScreen> createState() => _OwnerPaymentsScreenState();
}

class _OwnerPaymentsScreenState extends State<OwnerPaymentsScreen> {
  final api = ApiClient.instance;
  List<dynamic> orders = [];

  String tr(String en, String ar) =>
      Localizations.localeOf(context).languageCode == 'ar' ? ar : en;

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
    final response = await api.get('/dashboard/orders?per_page=50');
    final all = response.data['data']['data'] as List;
    if (!mounted) return;
    setState(() => orders = all
        .where((o) => o['payment']?['status'] == 'receipt_uploaded')
        .toList());
  });

  Future<void> showReceipt(dynamic id) => run(() async {
    final response = await api.dio.get<List<int>>(
      '/dashboard/orders/$id/receipt',
      options: Options(responseType: ResponseType.bytes),
    );
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => Dialog(
        child: InteractiveViewer(
          child: Image.memory(Uint8List.fromList(response.data!)),
        ),
      ),
    );
  });

  Future<void> confirm(dynamic id) async {
    await run(() => api.patch('/dashboard/payments/$id/confirm'));
    await load();
  }

  Future<void> reject(dynamic id) async {
    var reason = '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(tr('Rejection reason', 'سبب الرفض')),
        content: TextField(onChanged: (v) => reason = v.trim()),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(tr('Reject', 'رفض')),
          ),
        ],
      ),
    );
    if (ok != true || reason.isEmpty) return;
    await run(() => api.patch(
      '/dashboard/payments/$id/reject',
      data: {'rejection_reason': reason},
    ));
    await load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Payments', 'الدفعات')),
        actions: [
          IconButton(onPressed: load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          if (orders.isEmpty)
            Text(tr('No receipts waiting', 'لا توجد إيصالات بالانتظار')),
          for (final o in orders)
            Card(
              child: ListTile(
                title: Text('#${o['order_id']} - ${o['borrower']?['name']}'),
                subtitle: Text('${o['payment']?['amount'] ?? ''}'),
                trailing: Wrap(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.image_outlined),
                      onPressed: () => showReceipt(o['order_id']),
                    ),
                    IconButton(
                      icon: const Icon(Icons.check),
                      onPressed: () => confirm(o['order_id']),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => reject(o['order_id']),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}