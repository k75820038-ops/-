import '../models/borrow_order.dart';

/// Handles payment information and receipt submission.
/// Payment confirmation remains under Laravel administration control.
abstract class PaymentRepository {
  Future<BorrowOrder> fetchPaymentOrder(String orderId);

  Future<BorrowOrder> submitPayment({
    required String orderId,
    required String bankName,
    required String accountHolderName,
    required String recipientName,
    required String receiptImagePath,
  });

  /// Marks the payment period as expired.
  Future<BorrowOrder> expirePayment(String orderId);
}
