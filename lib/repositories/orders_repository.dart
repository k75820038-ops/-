import '../models/borrow_order.dart';

/// Contract for borrowing-order operations.
abstract class OrdersRepository {
  Future<List<BorrowOrder>> fetchMyOrders();

  Future<BorrowOrder> fetchOrder(String orderId);

  /// Creates an order using the fields expected by Laravel.
  Future<BorrowOrder> createOrder({
    required String pickupLocation,
    required List<BorrowRequestItem> items,
  });

  Future<BorrowOrder> cancelOrder(String orderId);
}

/// Data for each requested book.
///
/// The additional book details are used by the local repository
/// to display complete orders. ApiOrdersRepository sends only
/// bookId and rentalDays to Laravel.
class BorrowRequestItem {
  final String bookId;
  final int rentalDays;

  // Optional display information for local testing.
  final String title;
  final String author;
  final String cover;
  final double price;

  const BorrowRequestItem({
    required this.bookId,
    required this.rentalDays,
    this.title = '',
    this.author = '',
    this.cover = '',
    this.price = 0,
  });
}
