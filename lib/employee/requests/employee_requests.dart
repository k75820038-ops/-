import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../../services/api_client.dart';


enum ItemStatus { pending, accepted, rejected }

class RequestItem {
  RequestItem(this.title);
  int itemId = 0;
  final String title;
  ItemStatus status = ItemStatus.pending;
  String reason = '';
  bool deleted = false;
  bool delivered = false;
  bool returnRequested = false;
  DateTime? dueDate;
  DateTime? returnedAt;
}

class BorrowRequest {
  BorrowRequest(this.id, this.customer, this.items);

  final String id;
  final String customer;
  final List<RequestItem> items;
  bool finished = false;
  bool paid = false;
}

class EmployeeRequests extends StatefulWidget {
  const EmployeeRequests({super.key, required this.isArabic,
    required this.requests,});

  final bool isArabic;
  final List<BorrowRequest> requests;
  @override
  State<EmployeeRequests> createState() => _EmployeeRequestsState();
}

class _EmployeeRequestsState extends State<EmployeeRequests> {
  bool showDeleted = false;
  int filter = 0;

  String tr(String en, String ar) => widget.isArabic ? ar : en;

  // مرحلة الطلب: رقمها هو رقم الفلتر
  int stage(BorrowRequest r) {
    if (!r.finished) return 0;
    final accepted = r.items.where((i) => i.status == ItemStatus.accepted && !i.deleted)
        .toList();
    if (accepted.isEmpty) return 5;
    if (!r.paid) return 1;
    if (accepted.any((i) => !i.delivered)) return 2;
    if (accepted.any((i) => i.returnedAt == null)) return 3;
    return 4;
  }

  Future<void> reject(BorrowRequest request, RequestItem item) async {
    var reason = '';
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(tr('Rejection reason', 'سبب الرفض')),
        content: TextField(
          autofocus: true,
          onChanged: (value) => reason = value,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(tr('Cancel', 'إلغاء')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, reason.trim()),
            child: Text(tr('Reject', 'رفض')),
          ),
        ],
      ),
    );

    // السبب إجباري
    if (!mounted || result == null || result.isEmpty) return;

    await send(
      '${request.id}/items/${item.itemId}/reject',
          () {
        item.status = ItemStatus.rejected;
        item.reason = result;
      },
      data: {'rejection_reason': result},
    );
  }

  // بيبعت للسيرفر، وما بيغيّر الشاشة إلا إذا نجح
  Future<void> send(String path, VoidCallback apply,
      {Object? data, bool remove = false}) async {
    try {
      final url = '/dashboard/orders/$path';
      if (remove) {
        await ApiClient.instance.delete(url);
      } else {
        await ApiClient.instance.patch(url, data: data);
      }
      if (mounted) setState(apply);
    }
    on DioException catch (e) {
      if (!mounted) return;
      final body = e.response?.data;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(body is Map
            ? '${body['message']}'
            : tr('Cannot reach the server', 'ما قدرنا نوصل للسيرفر')),
      ));
    }
  }

  String statusText(RequestItem item) => switch (item.status) {
    ItemStatus.pending => tr('Pending', 'بانتظار المعالجة'),
    ItemStatus.accepted => tr('Accepted', 'مقبول'),
    ItemStatus.rejected => '${tr('Rejected', 'مرفوض')}: ${item.reason}',
  };

  Widget itemTile(BorrowRequest request, RequestItem item) {
    return ListTile(
      title: Text(item.title),
      subtitle: Text(statusText(item)),
      trailing: request.finished
          ? null
          : item.deleted
          ? IconButton(
        icon: const Icon(Icons.restore),
        onPressed: () => send(
          '${request.id}/items/${item.itemId}/restore',
              () => item.deleted = false,
        ),
      )
          : Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (item.status == ItemStatus.pending)...[
             IconButton(
            icon: const Icon(Icons.check),
            onPressed: () => send(
              '${request.id}/items/${item.itemId}/approve',
                  () {
                item.status = ItemStatus.accepted;
                item.reason = '';
              },
            ),
          ),
              IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => reject(request, item),
          ),],
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => send(
              '${request.id}/items/${item.itemId}',
                  () => item.deleted = true,
              remove: true,
            ),
          ),
        ],
      ),
    );
  }

  Widget requestCard(BorrowRequest request) {
    final items =
    request.items.where((i) => i.deleted == showDeleted).toList();
    final active = request.items.where((i) => !i.deleted).toList();
    final ready = active.isNotEmpty &&
        active.every((i) => i.status != ItemStatus.pending);

    return Card(
      child: ExpansionTile(
        key: ValueKey('${request.id}-$showDeleted'),
        title: Text('${request.id} - ${request.customer}'),
        subtitle: Text([
          tr('New', 'جديد'),
          tr('Awaiting payment', 'بانتظار الدفع'),
          tr('To deliver', 'للتسليم'),
          tr('Borrowed', 'معار'),
          tr('Returned', 'مرجع'),
          tr('Rejected', 'مرفوض'),
        ][stage(request)]),
        children: [
          for (final item in items) itemTile(request, item),
          if (!showDeleted && !request.finished)
            Padding(
              padding: const EdgeInsets.all(12),
              child: FilledButton(
                onPressed: ready
                    ? () => send(
                  '${request.id}/finish-processing',
                      () => request.finished = true,
                )
                    : null,
                child: Text(tr('Finish processing', 'إنهاء المعالجة')),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final labels = [
      tr('New', 'جديدة'),
      tr('Awaiting payment', 'بانتظار الدفع'),
      tr('To deliver', 'للتسليم'),
      tr('Borrowed', 'معارة'),
      tr('Returned', 'مرجعة'),
      tr('Rejected', 'مرفوضة'),
    ];

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < labels.length; i++)
              ChoiceChip(
                label: Text(labels[i]),
                selected: !showDeleted && filter == i,
                onSelected: (_) => setState(() {
                  filter = i;
                  showDeleted = false;
                }),
              ),
            FilterChip(
              label: Text(tr('Deleted', 'المحذوفة')),
              selected: showDeleted,
              onSelected: (value) => setState(() => showDeleted = value),
            ),
          ],
        ),
        const SizedBox(height: 16),
        for (final request in widget.requests)
          if (showDeleted
              ? request.items.any((i) => i.deleted)
              : stage(request) == filter &&
              request.items.any((i) => !i.deleted))
            requestCard(request),
      ],
    );
  }
}