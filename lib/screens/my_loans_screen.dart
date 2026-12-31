import 'package:flutter/material.dart';
import '../repositories/api_orders_repository.dart';
import '../services/api_client.dart';
import '../providers/locale_provider.dart';
import '../models/borrow_order.dart';
import '../repositories/orders_repository.dart';
import '../repositories/payment_repository.dart';
import '../theme/app_colors.dart';
import 'payment_screen.dart';

class MyLoansScreen extends StatefulWidget {
  final OrdersRepository ordersRepository;
  final PaymentRepository paymentRepository;
  final LocaleProvider localeProvider;

  const MyLoansScreen({
    super.key,
    required this.ordersRepository,
    required this.paymentRepository,
    required this.localeProvider,
  });

  @override
  State<MyLoansScreen> createState() => _MyLoansScreenState();
}

class _MyLoansScreenState extends State<MyLoansScreen> {
  List<BorrowOrder> _orders = [];
  bool _isLoading = true;
  String? _errorMessage;

  final Set<String> _cancellingOrderIds = {};

  bool get isArabic => widget.localeProvider.isArabic;

  String _t(String en, String ar) => isArabic ? ar : en;

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final orders = await widget.ordersRepository.fetchMyOrders();

      if (!mounted) return;

      setState(() {
        _orders = List<BorrowOrder>.of(orders);
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _errorMessage = _t(
          'Unable to load your borrowing orders.',
          'تعذر تحميل طلبات الاستعارة.',
        );
        _isLoading = false;
      });
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  String _statusText(BorrowOrderStatus status) {
    switch (status) {
      case BorrowOrderStatus.preparing:
        return _t('Preparing', 'قيد التجهيز');
      case BorrowOrderStatus.shipped:
        return _t('Shipped', 'تم الشحن');
      case BorrowOrderStatus.received:
        return _t('Received', 'تم الاستلام');
      case BorrowOrderStatus.returned:
        return _t('Returned', 'مرجع');
      case BorrowOrderStatus.cancelled:
        return _t('Cancelled', 'ملغي');
    }
  }

  String _paymentText(BorrowPaymentStatus status) {
    switch (status) {
      case BorrowPaymentStatus.pending:
        return _t('Unpaid', 'غير مدفوع');
      case BorrowPaymentStatus.receiptUploaded:
        return _t('Pending Verification', 'بانتظار التحقق');
      case BorrowPaymentStatus.paid:
        return _t('Paid', 'مدفوع');
      case BorrowPaymentStatus.expired:
        return _t('Expired', 'منتهي الصلاحية');
    }
  }

  String _approvalText(BorrowApprovalStatus status) {
    switch (status) {
      case BorrowApprovalStatus.pending:
        return _t('Pending Approval', 'بانتظار الموافقة');
      case BorrowApprovalStatus.approved:
        return _t('Approved', 'تمت الموافقة');
      case BorrowApprovalStatus.rejected:
        return _t('Rejected', 'مرفوض');
    }
  }

  Color _statusColor(BorrowOrderStatus status) {
    switch (status) {
      case BorrowOrderStatus.preparing:
        return AppColors.lightBrown;
      case BorrowOrderStatus.shipped:
        return AppColors.secondary;
      case BorrowOrderStatus.received:
        return AppColors.primary;
      case BorrowOrderStatus.returned:
      case BorrowOrderStatus.cancelled:
        return AppColors.greyText;
    }
  }

  Color _paymentColor(BorrowPaymentStatus status) {
    switch (status) {
      case BorrowPaymentStatus.pending:
        return AppColors.secondary;
      case BorrowPaymentStatus.receiptUploaded:
        return AppColors.lightBrown;
      case BorrowPaymentStatus.paid:
        return AppColors.primary;
      case BorrowPaymentStatus.expired:
        return AppColors.greyText;
    }
  }

  Color _approvalColor(BorrowApprovalStatus status) {
    switch (status) {
      case BorrowApprovalStatus.pending:
        return AppColors.lightBrown;
      case BorrowApprovalStatus.approved:
        return AppColors.primary;
      case BorrowApprovalStatus.rejected:
        return AppColors.secondary;
    }
  }

  Future<void> _openPayment(BorrowOrder order) async {
    final updatedOrder = await Navigator.push<BorrowOrder>(
      context,
      MaterialPageRoute(
        builder: (context) => PaymentScreen(
          order: order,
          paymentRepository: widget.paymentRepository,
          localeProvider: widget.localeProvider,
        ),
      ),
    );

    if (!mounted) return;

    if (updatedOrder != null) {
      setState(() {
        final index = _orders.indexWhere((item) => item.id == updatedOrder.id);

        if (index != -1) {
          _orders[index] = updatedOrder;
        }
      });
    } else {
      _loadOrders();
    }
  }

  Future<void> _cancelOrder(BorrowOrder order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.card,
        title: Text(
          _t('Cancel Borrowing Order?', 'هل تريد إلغاء طلب الاستعارة؟'),
          style: const TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          _t(
            'Are you sure you want to cancel order #${order.id}?',
            'هل أنت متأكد من إلغاء الطلب رقم ${order.id}؟',
          ),
          style: const TextStyle(color: AppColors.greyText),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              _t('Keep Order', 'الاحتفاظ بالطلب'),
              style: const TextStyle(color: AppColors.greyText),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.secondary,
              foregroundColor: AppColors.white,
            ),
            child: Text(_t('Cancel Order', 'إلغاء الطلب')),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _cancellingOrderIds.add(order.id);
    });

    try {
      final cancelledOrder = await widget.ordersRepository.cancelOrder(
        order.id,
      );

      if (!mounted) return;

      setState(() {
        final index = _orders.indexWhere(
          (item) => item.id == cancelledOrder.id,
        );

        if (index != -1) {
          _orders[index] = cancelledOrder;
        }

        _cancellingOrderIds.remove(order.id);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _t('Order cancelled successfully.', 'تم إلغاء الطلب بنجاح.'),
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _cancellingOrderIds.remove(order.id);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _t(
              'Unable to cancel this order. Please try again.',
              'تعذر إلغاء هذا الطلب. يرجى المحاولة مرة أخرى.',
            ),
          ),
        ),
      );
    }
  }

  Widget _buildBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.lightBrown),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: const TextStyle(color: AppColors.greyText, fontSize: 12),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBookCover(String cover) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(9),
      child: SizedBox(
        width: 58,
        height: 78,
        child: cover.isNotEmpty
            ? Image.network(
                cover,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _coverPlaceholder(),
              )
            : _coverPlaceholder(),
      ),
    );
  }

  Widget _coverPlaceholder() {
    return Container(
      color: AppColors.beige,
      child: const Icon(
        Icons.menu_book_rounded,
        size: 30,
        color: AppColors.primary,
      ),
    );
  }

  Widget _buildOrderItem(BorrowOrder order, BorrowOrderItem item) {
    final key = '${order.id}:${item.bookId}';
    final dueDate = item.dueReturnDate ?? item.returnDate;

    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppColors.white.withOpacity(0.55),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.beige),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildBookCover(item.cover),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.author,
                  style: const TextStyle(
                    color: AppColors.greyText,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 6),
                _buildBadge(
                  _approvalText(item.approvalStatus),
                  _approvalColor(item.approvalStatus),
                ),
                if (dueDate != null) ...[
                  const SizedBox(height: 7),
                  Text(
                    '${_t('Due Return Date', 'تاريخ الإرجاع المحدد')}: ${_formatDate(dueDate)}',
                    style: const TextStyle(
                      color: AppColors.greyText,
                      fontSize: 11,
                    ),
                  ),
                ],
                if (item.actualPickupDate != null && item.actualReturnDate == null)
                  TextButton.icon(
                    icon: const Icon(Icons.assignment_return_outlined),
                    label: Text(ApiOrdersRepository.returnRequested.contains(key)
                        ? _t('Return requested', 'تم طلب الإرجاع')
                        : _t('Request return', 'طلب إرجاع')),
                    onPressed: ApiOrdersRepository.returnRequested.contains(key)
                        ? null
                        : () async {
                      final messenger = ScaffoldMessenger.of(context);
                      try {
                        await ApiClient.instance.post(
                          '/home/orders/${order.id}/items/${ApiOrdersRepository.itemIds[key]}/return-request',
                        );
                        if (mounted) {
                          setState(() => ApiOrdersRepository.returnRequested.add(key));
                        }
                      } catch (e) {
                        messenger.showSnackBar(SnackBar(
                          content: Text(
                              _t('Could not send the request', 'تعذّر إرسال الطلب')),
                        ));
                      }
                    },
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${item.price.toStringAsFixed(0)} ل.س',
            style: const TextStyle(
              color: AppColors.secondary,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderCard(BorrowOrder order) {
    final canCancel =
        order.approvalStatus == BorrowApprovalStatus.pending &&
        order.status != BorrowOrderStatus.cancelled;

    final isCancelling = _cancellingOrderIds.contains(order.id);

    final canPay =
        order.approvalStatus == BorrowApprovalStatus.approved &&
        order.paymentStatus == BorrowPaymentStatus.pending &&
        !order.paymentExpired;

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.beige),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.receipt_long_rounded,
                color: AppColors.secondary,
                size: 21,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _t('Borrowing Order', 'طلب استعارة'),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              _buildBadge(
                _statusText(order.status),
                _statusColor(order.status),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${_t('Order', 'الطلب')} #${order.id}',
            style: const TextStyle(color: AppColors.greyText, fontSize: 10),
          ),
          const SizedBox(height: 15),
          const Divider(color: AppColors.divider),
          const SizedBox(height: 12),
          _buildInfoRow(
            Icons.calendar_today_outlined,
            _t('Order Date', 'تاريخ الطلب'),
            _formatDate(order.createdAt),
          ),
          _buildInfoRow(
            Icons.location_on_outlined,
            _t('Pickup Address', 'عنوان الاستلام'),
            order.pickupAddress,
          ),
          if (order.actualPickupDate != null)
            _buildInfoRow(
              Icons.event_available_outlined,
              _t('Pickup Date', 'تاريخ الاستلام'),
              _formatDate(order.actualPickupDate!),
            ),
          const SizedBox(height: 8),
          Text(
            _t('Books in this Order', 'الكتب في هذا الطلب'),
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 13),
          ...order.items.map((item) => _buildOrderItem(order, item)),
          const Divider(color: AppColors.divider),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _t('Payment Status', 'حالة الدفع'),
                style: const TextStyle(color: AppColors.greyText, fontSize: 12),
              ),
              _buildBadge(
                _paymentText(order.paymentStatus),
                _paymentColor(order.paymentStatus),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _t('Approval Status', 'حالة الموافقة'),
                style: const TextStyle(color: AppColors.greyText, fontSize: 12),
              ),
              _buildBadge(
                _approvalText(order.approvalStatus),
                _approvalColor(order.approvalStatus),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                order.approvalStatus == BorrowApprovalStatus.pending
                    ? _t('Estimated Total', 'الإجمالي التقديري')
                    : _t('Total Price', 'السعر الإجمالي'),
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                order.approvalStatus == BorrowApprovalStatus.pending
                    ? '${order.estimatedTotalPrice.toStringAsFixed(0)} ل.س'
                    : order.approvalStatus == BorrowApprovalStatus.rejected
                    ? _t('Not Approved', 'غير موافق عليه')
                    : '${order.totalPrice.toStringAsFixed(0)} ل.س',
                style: const TextStyle(
                  color: AppColors.secondary,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          if (order.approvalStatus == BorrowApprovalStatus.pending) ...[
            const SizedBox(height: 5),
            Align(
              alignment: isArabic
                  ? Alignment.centerLeft
                  : Alignment.centerRight,
              child: Text(
                _t(
                  'Final price will be confirmed after approval.',
                  'سيتم تأكيد السعر النهائي بعد الموافقة.',
                ),
                style: const TextStyle(color: AppColors.greyText, fontSize: 11),
              ),
            ),
          ],
          if (canCancel) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 45,
              child: OutlinedButton.icon(
                onPressed: isCancelling ? null : () => _cancelOrder(order),
                icon: isCancelling
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.secondary,
                        ),
                      )
                    : const Icon(Icons.cancel_outlined),
                label: Text(
                  isCancelling
                      ? _t('Cancelling...', 'جارٍ الإلغاء...')
                      : _t('Cancel Order', 'إلغاء الطلب'),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.secondary,
                  side: const BorderSide(color: AppColors.secondary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
              ),
            ),
          ],
          if (canPay) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: () => _openPayment(order),
                icon: const Icon(Icons.payment_rounded),
                label: Text(
                  _t('Pay Now', 'ادفع الآن'),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.secondary,
                  foregroundColor: AppColors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(25),
              decoration: const BoxDecoration(
                color: AppColors.beige,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.menu_book_rounded,
                size: 55,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              _t('No Borrowing Orders Yet', 'لا توجد طلبات استعارة حتى الآن'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 9),
            Text(
              _t(
                'Your submitted borrowing orders will appear here.',
                'ستظهر طلبات الاستعارة التي ترسلها هنا.',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.greyText,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 48,
              color: AppColors.secondary,
            ),
            const SizedBox(height: 15),
            Text(
              _errorMessage ?? _t('Something went wrong.', 'حدث خطأ ما.'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.primary, fontSize: 14),
            ),
            const SizedBox(height: 15),
            ElevatedButton.icon(
              onPressed: _loadOrders,
              icon: const Icon(Icons.refresh),
              label: Text(_t('Try Again', 'حاول مرة أخرى')),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.secondary,
                foregroundColor: AppColors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        centerTitle: true,
        foregroundColor: AppColors.primary,
        title: Text(
          _t('My Loans', 'إعاراتي'),
          style: const TextStyle(
            color: AppColors.primary,
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _isLoading ? null : _loadOrders,
            icon: const Icon(Icons.refresh),
            tooltip: _t('Refresh orders', 'تحديث الطلبات'),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.secondary),
            )
          : _errorMessage != null
          ? _buildErrorState()
          : _orders.isEmpty
          ? _buildEmptyState()
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 15, 20, 25),
              children: [
                Text(
                  _t('My Borrowing Orders', 'طلبات الاستعارة الخاصة بي'),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _t(
                    'Track your orders, books and payment status.',
                    'تابع طلباتك وكتبك وحالة الدفع.',
                  ),
                  style: const TextStyle(
                    color: AppColors.greyText,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 20),
                ..._orders.map(_buildOrderCard),
              ],
            ),
    );
  }
}
