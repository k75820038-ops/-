import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../services/api_client.dart';
import '../requests/employee_requests.dart';

class EmployeeReturns extends StatefulWidget {
  const EmployeeReturns({
    super.key,
    required this.isArabic,
    required this.requests,
  });

  final bool isArabic;
  final List<BorrowRequest> requests;

  @override
  State<EmployeeReturns> createState() => _EmployeeReturnsState();
}

class _EmployeeReturnsState extends State<EmployeeReturns> {
  String query = '';

  String tr(String en, String ar) => widget.isArabic ? ar : en;

  String date(DateTime? d) =>
      d == null ? '—' : '${d.year}-${d.month}-${d.day}';

  Future<void> confirm(BorrowRequest request, RequestItem item) async {
    try {
      await ApiClient.instance.patch(
        '/dashboard/orders/${request.id}/items/${item.itemId}/confirm-return',
      );
      if (mounted) setState(() => item.returnedAt = DateTime.now());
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
        if (r.customer.toLowerCase().contains(query.trim().toLowerCase()))
          for (final i in r.items)
            if (i.delivered) (r, i),
    ];

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        TextField(
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            labelText: tr('Search by customer', 'بحث باسم الزبون'),
          ),
          onChanged: (value) => setState(() => query = value),
        ),
        const SizedBox(height: 16),
        for (final (request, item) in rows)
          Card(
            child: ListTile(
              title: Text('${item.title} - ${request.customer}'),
              subtitle: Text(
                item.returnedAt != null
                    ? '${tr('Returned', 'رجع')}: ${date(item.returnedAt)}'
                    : '${tr('Due', 'موعد الإرجاع')}: ${date(item.dueDate)}',
              ),
    trailing: item.returnedAt != null
    ? const Icon(Icons.check_circle_outline)
        : item.returnRequested
    ? FilledButton(
    onPressed: () => confirm(request, item),
    child: Text(tr('Confirm return', 'تأكيد الإرجاع')),
    )
        : Text(tr('With borrower', 'عند الزبون')),
              ),
            ),

      ],
    );
  }
}