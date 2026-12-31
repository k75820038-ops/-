enum BorrowOrderStatus { preparing, shipped, received, returned, cancelled }

enum BorrowPaymentStatus { pending, receiptUploaded, paid, expired }

enum BorrowApprovalStatus { pending, approved, rejected }

const Object _unset = Object();

DateTime _parseDate(dynamic value, {DateTime? fallback}) {
  if (value is DateTime) return value;
  if (value is String && value.isNotEmpty) {
    return DateTime.parse(value);
  }
  return fallback ?? DateTime.now();
}

double _parseDouble(dynamic value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0;
  return 0;
}

int _parseInt(dynamic value) {
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

BorrowPaymentStatus _parsePaymentStatus(dynamic value) {
  switch (value?.toString()) {
    case 'pending':
    case 'unpaid':
      return BorrowPaymentStatus.pending;
    case 'receipt_uploaded':
    case 'receiptUploaded':
    case 'pendingVerification':
      return BorrowPaymentStatus.receiptUploaded;
    case 'paid':
      return BorrowPaymentStatus.paid;
    case 'expired':
      return BorrowPaymentStatus.expired;
    default:
      return BorrowPaymentStatus.pending;
  }
}

BorrowApprovalStatus _parseApprovalStatus(dynamic value) {
  switch (value?.toString()) {
    case 'approved':
      return BorrowApprovalStatus.approved;
    case 'rejected':
      return BorrowApprovalStatus.rejected;
    default:
      return BorrowApprovalStatus.pending;
  }
}

BorrowOrderStatus _parseOrderStatus(dynamic value) {
  switch (value?.toString()) {
    case 'shipped':
      return BorrowOrderStatus.shipped;
    case 'received':
      return BorrowOrderStatus.received;
    case 'cancelled':
      return BorrowOrderStatus.cancelled;
    default:
      return BorrowOrderStatus.preparing;
  }
}

class BorrowOrderItem {
  final String bookId;
  final String title;
  final String author;
  final String cover;
  final double price;
  final int rentalDays;

  final BorrowApprovalStatus approvalStatus;
  final DateTime? actualPickupDate;
  final DateTime? dueReturnDate;

  // Kept for compatibility with existing local data.
  final DateTime? returnDate;
  final DateTime? actualReturnDate;

  const BorrowOrderItem({
    required this.bookId,
    required this.title,
    required this.author,
    required this.cover,
    required this.price,
    this.rentalDays = 1,
    this.approvalStatus = BorrowApprovalStatus.pending,
    this.actualPickupDate,
    this.dueReturnDate,
    this.returnDate,
    this.actualReturnDate,
  });

  int lateDaysAt(DateTime referenceDate) {
    final dueDate = dueReturnDate ?? returnDate;
    if (dueDate == null) return 0;

    final effectiveReturnDate = actualReturnDate ?? referenceDate;
    final dueDay = DateTime(dueDate.year, dueDate.month, dueDate.day);
    final comparisonDay = DateTime(
      effectiveReturnDate.year,
      effectiveReturnDate.month,
      effectiveReturnDate.day,
    );

    final difference = comparisonDay.difference(dueDay).inDays;
    return difference > 0 ? difference : 0;
  }

  int get lateDays => lateDaysAt(DateTime.now());

  double fineAmount(double dailyFineAmount) {
    if (!dailyFineAmount.isFinite || dailyFineAmount < 0) {
      throw ArgumentError('Invalid daily fine amount.');
    }
    return lateDays * dailyFineAmount;
  }

  BorrowOrderItem copyWith({
    Object? actualReturnDate = _unset,
    Object? returnDate = _unset,
    BorrowApprovalStatus? approvalStatus,
    Object? actualPickupDate = _unset,
    Object? dueReturnDate = _unset,
    double? price,
  }) {
    return BorrowOrderItem(
      bookId: bookId,
      title: title,
      author: author,
      cover: cover,
      price: price ?? this.price,
      rentalDays: rentalDays,
      approvalStatus: approvalStatus ?? this.approvalStatus,
      actualPickupDate: identical(actualPickupDate, _unset)
          ? this.actualPickupDate
          : actualPickupDate as DateTime?,
      dueReturnDate: identical(dueReturnDate, _unset)
          ? this.dueReturnDate
          : dueReturnDate as DateTime?,
      returnDate: identical(returnDate, _unset)
          ? this.returnDate
          : returnDate as DateTime?,
      actualReturnDate: identical(actualReturnDate, _unset)
          ? this.actualReturnDate
          : actualReturnDate as DateTime?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'bookId': bookId,
      'title': title,
      'author': author,
      'cover': cover,
      'price': price,
      'rentalDays': rentalDays,
      'approvalStatus': approvalStatus.name,
      'actualPickupDate': actualPickupDate?.toIso8601String(),
      'dueReturnDate': dueReturnDate?.toIso8601String(),
      'returnDate': returnDate?.toIso8601String(),
      'actualReturnDate': actualReturnDate?.toIso8601String(),
    };
  }

  factory BorrowOrderItem.fromJson(Map<String, dynamic> json) {
    return BorrowOrderItem(
      bookId: (json['book_id'] ?? json['bookId'] ?? '').toString(),
      title: (json['title'] ?? json['name'] ?? '').toString(),
      author: (json['author'] ?? '').toString(),
      cover: (json['cover'] ?? json['cover_image'] ?? '').toString(),
      price: _parseDouble(json['total_price'] ?? json['price']),
      rentalDays: _parseInt(json['rental_days'] ?? json['rentalDays']) == 0
          ? 1
          : _parseInt(json['rental_days'] ?? json['rentalDays']),
      approvalStatus: _parseApprovalStatus(
        json['approval_status'] ?? json['approvalStatus'],
      ),
      actualPickupDate:
          (json['actual_pickup_date'] ?? json['actualPickupDate']) == null
          ? null
          : _parseDate(json['actual_pickup_date'] ?? json['actualPickupDate']),
      dueReturnDate: (json['due_return_date'] ?? json['dueReturnDate']) == null
          ? null
          : _parseDate(json['due_return_date'] ?? json['dueReturnDate']),
      returnDate: json['returnDate'] == null
          ? null
          : _parseDate(json['returnDate']),
      actualReturnDate: json['actualReturnDate'] == null
          ? null
          : _parseDate(json['actualReturnDate']),
    );
  }
}

class BorrowOrder {
  final String id;
  final DateTime createdAt;
  final String pickupAddress;
  final DateTime borrowingDate;
  final List<BorrowOrderItem> items;

  final BorrowOrderStatus status;
  final BorrowPaymentStatus paymentStatus;
  final BorrowApprovalStatus approvalStatus;

  final double paymentAmount;
  final int remainingPaymentSeconds;
  final bool paymentExpired;

  final DateTime? actualPickupDate;
  final DateTime? dueReturnDate;

  final Map<String, dynamic>? libraryBankInfo;

  final String? transferBankName;
  final String? senderAccountName;
  final String? recipientName;
  final DateTime? transferDate;
  final String? transactionNumber;
  final String? receiptImagePath;
  final DateTime? paymentSubmittedAt;

  BorrowOrder({
    required this.id,
    required this.createdAt,
    required this.pickupAddress,
    required this.borrowingDate,
    required List<BorrowOrderItem> items,
    this.status = BorrowOrderStatus.preparing,
    this.paymentStatus = BorrowPaymentStatus.pending,
    this.approvalStatus = BorrowApprovalStatus.pending,
    this.paymentAmount = 0,
    this.remainingPaymentSeconds = 0,
    this.paymentExpired = false,
    this.actualPickupDate,
    this.dueReturnDate,
    this.libraryBankInfo,
    this.transferBankName,
    this.senderAccountName,
    this.recipientName,
    this.transferDate,
    this.transactionNumber,
    this.receiptImagePath,
    this.paymentSubmittedAt,
  }) : items = List.unmodifiable(items);

  List<BorrowOrderItem> get approvedItems => items
      .where((item) => item.approvalStatus == BorrowApprovalStatus.approved)
      .toList();

  /// Estimated price before manager approval.
  double get estimatedTotalPrice {
    return items.fold(
      0.0,
      (total, item) => total + (item.price * item.rentalDays),
    );
  }

  /// Final payable price after approval.
  double get totalPrice => paymentAmount > 0
      ? paymentAmount
      : approvedItems.fold(
          0.0,
          (total, item) => total + (item.price * item.rentalDays),
        );

  int get unreturnedBooksCount =>
      items.where((item) => item.actualReturnDate == null).length;

  bool get allBooksReturned => items.isNotEmpty && unreturnedBooksCount == 0;

  BorrowOrder registerBookReturn(String bookId, DateTime actualReturnDate) {
    final index = items.indexWhere((item) => item.bookId == bookId);

    if (index == -1) {
      throw ArgumentError('Book not found in this order: $bookId');
    }

    if (items[index].actualReturnDate != null) {
      throw StateError('This book has already been returned.');
    }

    final updatedItems = List<BorrowOrderItem>.of(items);
    updatedItems[index] = updatedItems[index].copyWith(
      actualReturnDate: actualReturnDate,
    );

    return copyWith(items: updatedItems);
  }

  BorrowOrder copyWith({
    List<BorrowOrderItem>? items,
    BorrowOrderStatus? status,
    BorrowPaymentStatus? paymentStatus,
    BorrowApprovalStatus? approvalStatus,
    double? paymentAmount,
    int? remainingPaymentSeconds,
    bool? paymentExpired,
    Object? actualPickupDate = _unset,
    Object? dueReturnDate = _unset,
    Object? transferBankName = _unset,
    Object? senderAccountName = _unset,
    Object? recipientName = _unset,
    Object? transferDate = _unset,
    Object? transactionNumber = _unset,
    Object? receiptImagePath = _unset,
    Object? paymentSubmittedAt = _unset,
  }) {
    return BorrowOrder(
      id: id,
      createdAt: createdAt,
      pickupAddress: pickupAddress,
      borrowingDate: borrowingDate,
      items: items ?? this.items,
      status: status ?? this.status,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      approvalStatus: approvalStatus ?? this.approvalStatus,
      paymentAmount: paymentAmount ?? this.paymentAmount,
      remainingPaymentSeconds:
          remainingPaymentSeconds ?? this.remainingPaymentSeconds,
      paymentExpired: paymentExpired ?? this.paymentExpired,
      actualPickupDate: identical(actualPickupDate, _unset)
          ? this.actualPickupDate
          : actualPickupDate as DateTime?,
      dueReturnDate: identical(dueReturnDate, _unset)
          ? this.dueReturnDate
          : dueReturnDate as DateTime?,
      libraryBankInfo: libraryBankInfo,
      transferBankName: identical(transferBankName, _unset)
          ? this.transferBankName
          : transferBankName as String?,
      senderAccountName: identical(senderAccountName, _unset)
          ? this.senderAccountName
          : senderAccountName as String?,
      recipientName: identical(recipientName, _unset)
          ? this.recipientName
          : recipientName as String?,
      transferDate: identical(transferDate, _unset)
          ? this.transferDate
          : transferDate as DateTime?,
      transactionNumber: identical(transactionNumber, _unset)
          ? this.transactionNumber
          : transactionNumber as String?,
      receiptImagePath: identical(receiptImagePath, _unset)
          ? this.receiptImagePath
          : receiptImagePath as String?,
      paymentSubmittedAt: identical(paymentSubmittedAt, _unset)
          ? this.paymentSubmittedAt
          : paymentSubmittedAt as DateTime?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'createdAt': createdAt.toIso8601String(),
      'pickupAddress': pickupAddress,
      'borrowingDate': borrowingDate.toIso8601String(),
      'items': items.map((item) => item.toJson()).toList(),
      'status': status.name,
      'paymentStatus': paymentStatus.name,
      'approvalStatus': approvalStatus.name,
      'paymentAmount': paymentAmount,
      'remainingPaymentSeconds': remainingPaymentSeconds,
      'paymentExpired': paymentExpired,
      'actualPickupDate': actualPickupDate?.toIso8601String(),
      'dueReturnDate': dueReturnDate?.toIso8601String(),
      'transferBankName': transferBankName,
      'senderAccountName': senderAccountName,
      'recipientName': recipientName,
      'receiptImagePath': receiptImagePath,
      'paymentSubmittedAt': paymentSubmittedAt?.toIso8601String(),
    };
  }

  factory BorrowOrder.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];

    if (rawItems is! List) {
      throw const FormatException('Invalid order items');
    }

    final payment = json['payment'] is Map
        ? Map<String, dynamic>.from(json['payment'])
        : <String, dynamic>{};

    final createdAt = _parseDate(json['created_at'] ?? json['createdAt']);

    final rawBankInfo = json['library_bank_info'];

    return BorrowOrder(
      id: (json['id'] ?? json['order_id'] ?? '').toString(),
      createdAt: createdAt,
      pickupAddress: (json['pickup_location'] ?? json['pickupAddress'] ?? '')
          .toString(),
      borrowingDate: _parseDate(
        json['borrowing_date'] ?? json['borrowingDate'],
        fallback: createdAt,
      ),
      items: rawItems.map((item) {
        if (item is! Map) {
          throw const FormatException('Invalid order item');
        }
        return BorrowOrderItem.fromJson(Map<String, dynamic>.from(item));
      }).toList(),
      status: _parseOrderStatus(json['status']),
      paymentStatus: _parsePaymentStatus(
        payment['status'] ?? json['payment_status'] ?? json['paymentStatus'],
      ),
      approvalStatus: _parseApprovalStatus(
        json['approval_status'] ?? json['approvalStatus'],
      ),
      paymentAmount: _parseDouble(payment['amount'] ?? json['payment_amount']),
      remainingPaymentSeconds: _parseInt(
        json['remaining_payment_seconds'] ??
            payment['remaining_payment_seconds'],
      ),
      paymentExpired:
          json['payment_expired'] == true || payment['payment_expired'] == true,
      actualPickupDate:
          (json['actual_pickup_date'] ?? json['actualPickupDate']) == null
          ? null
          : _parseDate(json['actual_pickup_date'] ?? json['actualPickupDate']),
      dueReturnDate: (json['due_return_date'] ?? json['dueReturnDate']) == null
          ? null
          : _parseDate(json['due_return_date'] ?? json['dueReturnDate']),
      libraryBankInfo: rawBankInfo is Map
          ? Map<String, dynamic>.from(rawBankInfo)
          : null,
      transferBankName: json['bank_name']?.toString(),
      senderAccountName: json['account_holder_name']?.toString(),
      recipientName: json['recipient_name']?.toString(),
      receiptImagePath: json['receipt']?.toString(),
    );
  }
}

class BorrowOrderStore {
  BorrowOrderStore._();

  static final List<BorrowOrder> orders = [];

  static void add(BorrowOrder order) {
    orders.insert(0, order);
  }

  static void update(BorrowOrder updatedOrder) {
    final index = orders.indexWhere((order) => order.id == updatedOrder.id);
    if (index != -1) {
      orders[index] = updatedOrder;
    }
  }

  static void remove(String orderId) {
    orders.removeWhere((order) => order.id == orderId);
  }
}
