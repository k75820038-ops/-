import 'package:dio/dio.dart';

import '../models/borrow_order.dart';
import '../services/api_client.dart';
import 'api_orders_repository.dart';
import 'payment_repository.dart';

class ApiPaymentRepository implements PaymentRepository {
  final _orders = ApiOrdersRepository();

  @override
  Future<BorrowOrder> fetchPaymentOrder(String orderId) =>
      _orders.fetchOrder(orderId);

  @override
  Future<BorrowOrder> submitPayment({
    required String orderId,
    required String bankName,
    required String accountHolderName,
    required String recipientName,
    required String receiptImagePath,
  }) async {
    final form = FormData.fromMap({
      'bank_name': bankName.trim(),
      'account_holder_name': accountHolderName.trim(),
      'recipient_name': recipientName.trim(),
      'receipt': await MultipartFile.fromFile(receiptImagePath),
    });

    await ApiClient.instance.post(
      '/home/orders/$orderId/upload-receipt',
      data: form,
    );
    return _orders.fetchOrder(orderId);
  }

  // انتهاء المهلة بيقرره السيرفر
  @override
  Future<BorrowOrder> expirePayment(String orderId) =>
      _orders.fetchOrder(orderId);
}