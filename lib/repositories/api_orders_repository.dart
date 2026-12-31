import '../models/borrow_order.dart';
import '../services/api_client.dart';
import 'orders_repository.dart';

class ApiOrdersRepository implements OrdersRepository {
  final _api = ApiClient.instance;
  static final itemIds = <String, String>{};
  static final returnRequested = <String>{};

  @override
  Future<List<BorrowOrder>> fetchMyOrders() async {
    final response = await _api.get('/home/orders');
    return [
      for (final json in response.data['data']['orders'] as List)
        _fromServer(json),
    ];
  }
  @override
  Future<BorrowOrder> fetchOrder(String orderId) async {
    final response = await _api.get('/home/orders/$orderId');
    return _fromServer(response.data['data']);
  }

  @override
  Future<BorrowOrder> createOrder({
    required String pickupLocation,
    required List<BorrowRequestItem> items,
  }) async {
    final response = await _api.post('/home/orders', data: {
      'pickup_location': pickupLocation,
      'items': [
        for (final i in items)
          {'book_id': i.bookId, 'rental_days': i.rentalDays},
      ],
    });
    return BorrowOrder(
      id: response.data['data']['order_id'].toString(),
      createdAt: DateTime.now(),
      pickupAddress: pickupLocation,
      borrowingDate: DateTime.now(),
      items: const [],

    );
  }

  @override
  Future<BorrowOrder> cancelOrder(String orderId) async {
    final order = await fetchOrder(orderId);
    await _api.patch('/home/orders/$orderId/cancel');
    return order.copyWith(status: BorrowOrderStatus.cancelled);
  }

  DateTime? _date(dynamic value) =>
      value == null ? null : DateTime.tryParse(value.toString());

  BorrowOrder _fromServer(dynamic json) {
    final raw = json['items'] as List;
    for (final i in raw) {
      final key = '${json['order_id']}:${i['book_id']}';
      itemIds[key] = '${i['item_id']}';
      if (i['return_requested_at'] != null) returnRequested.add(key);
    }
    final created = _date(json['created_at']) ?? DateTime.now();

    BorrowApprovalStatus approval(dynamic s) => switch (s) {
      'approved' => BorrowApprovalStatus.approved,
      'rejected' => BorrowApprovalStatus.rejected,
      _ => BorrowApprovalStatus.pending,
    };

    final items = [
      for (final i in raw)
        BorrowOrderItem(
          bookId: i['book_id'].toString(),
          title: (i['book_title'] ?? '').toString(),
          author: (i['book_author'] ?? '').toString(),
          cover: '',
          price: double.tryParse('${i['price_per_day']}') ?? 0,
          rentalDays: int.tryParse('${i['rental_days']}') ?? 1,
          approvalStatus: approval(i['approval_status']),
          actualPickupDate: _date(i['actual_pickup_date']),
          dueReturnDate: _date(i['due_return_date']),
          actualReturnDate: _date(i['actual_return_date']),
        ),
    ];

    bool any(BorrowApprovalStatus s) => items.any((i) => i.approvalStatus == s);
    final payment = json['payment_info'] ?? {};

    return BorrowOrder(
      id: json['order_id'].toString(),
      createdAt: created,
      pickupAddress: (json['pickup_location'] ?? '').toString(),
      borrowingDate: created,
      items: items,
      approvalStatus: any(BorrowApprovalStatus.pending)
          ? BorrowApprovalStatus.pending
          : any(BorrowApprovalStatus.approved)
          ? BorrowApprovalStatus.approved
          : BorrowApprovalStatus.rejected,
      status: raw.any((i) => i['approval_status'] == 'approved') &&
              raw
                  .where((i) => i['approval_status'] == 'approved')
                  .every((i) => i['actual_return_date'] != null)
          ? BorrowOrderStatus.returned
          : raw.any((i) => i['actual_pickup_date'] != null)
              ? BorrowOrderStatus.received
              : raw.any((i) => i['fulfillment_status'] == 'sent')
                  ? BorrowOrderStatus.shipped
                  : BorrowOrderStatus.preparing,
      paymentStatus: switch (payment['payment_status']) {
        'receipt_uploaded' => BorrowPaymentStatus.receiptUploaded,
        'paid' => BorrowPaymentStatus.paid,
        'expired' => BorrowPaymentStatus.expired,
        _ => BorrowPaymentStatus.pending,
      },
      paymentExpired: payment['payment_expired'] == true,
      remainingPaymentSeconds:
      int.tryParse('${payment['remaining_payment_seconds']}') ?? 0,
      paymentAmount: double.tryParse('${json['total_amount']}') ?? 0,
    );
  }
}