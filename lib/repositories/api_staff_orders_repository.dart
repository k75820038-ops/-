import '../employee/requests/employee_requests.dart';
import '../services/api_client.dart';

class ApiStaffOrdersRepository {
  Future<List<BorrowRequest>> fetch() async {
    final api = ApiClient.instance;
    final response = await api.get('/dashboard/orders?per_page=50');
    final result = [
      for (final o in response.data['data']['data'] as List) _order(o),
    ];

    final trash = await api.get('/dashboard/orders/trashed?per_page=50');

    for (final o in trash.data['data']['data'] as List) {
      final deleted = _order(o);
      for (final item in deleted.items) {
        item.deleted = true;
      }

      final index = result.indexWhere((r) => r.id == deleted.id);
      if (index == -1) {
        result.add(deleted);
      } else {
        result[index].items.addAll(deleted.items);
      }
    }

    return result;
  }

  BorrowRequest _order(dynamic o) {
    final items = [
      for (final i in o['items'] as List)
        RequestItem('${i['book']['title']}')
          ..itemId = int.parse('${i['item_id']}')
          ..status = switch (i['approval_status']) {
            'approved' => ItemStatus.accepted,
            'rejected' => ItemStatus.rejected,
            _ => ItemStatus.pending,
          }
          ..reason = '${i['rejection_reason'] ?? ''}'
          ..delivered = i['actual_pickup_date'] != null
          ..returnRequested = i['return_requested_at'] != null
          ..dueDate = DateTime.tryParse('${i['due_return_date']}')
          ..returnedAt = DateTime.tryParse('${i['actual_return_date']}'),
    ];

    return BorrowRequest(
      '${o['order_id']}',
      '${o['borrower']?['name'] ?? ''}',
      items,
    )
      ..finished = o['processing_status'] != 'processing'
      ..paid = o['payment']?['status'] == 'paid';
  }
}