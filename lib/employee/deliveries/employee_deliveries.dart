import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../services/api_client.dart';
import '../requests/employee_requests.dart';

class EmployeeDeliveries extends StatefulWidget {
  const EmployeeDeliveries({
    super.key,
    required this.isArabic,
    required this.requests,
  });

  final bool isArabic;
  final List<BorrowRequest> requests;

  @override
  State<EmployeeDeliveries> createState() => _EmployeeDeliveriesState();
}

class _EmployeeDeliveriesState extends State<EmployeeDeliveries> {
  String tr(String en, String ar) => widget.isArabic ? ar : en;

  Future<void> deliver(BorrowRequest request, RequestItem item) async {
    try {
      await ApiClient.instance.patch(
        '/dashboard/orders/${request.id}/items/${item.itemId}/fulfillment',
        data: {'fulfillment_status': 'sent'},
      );
      if (mounted) setState(() => item.delivered = true);
    } on DioException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('${e.response?.data?['message'] ?? e.message}'),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = [
      for (final r in widget.requests)
        if (r.finished)
          for (final i in r.items)
            if (i.status == ItemStatus.accepted && !i.deleted) (r, i),
    ];

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        for (final (request, item) in rows)
          Card(
            child: ListTile(
              title: Text(item.title),
              subtitle: Text(
                '${request.id} - ${request.customer}\n'
                    '${request.paid ? tr('Payment confirmed', 'الدفع مؤكد') : tr('Awaiting payment', 'بانتظار تأكيد الدفع')}',
              ),
              isThreeLine: true,
              trailing: item.delivered
                  ? Text(tr('Delivered', 'تم التسليم'))
                  : FilledButton(
                onPressed: request.paid
                    ? () => deliver(request, item)
                    : null,
                child: Text(tr('Deliver', 'تسليم')),
              ),
            ),
          ),
      ],
    );
  }
}