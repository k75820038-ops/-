// نموذج مختصر للطلب، بتستخدمه لوحة المالك ومخطط الحالات
class RecentOrder {
  const RecentOrder({
    required this.id,
    required this.createdAt,
    required this.status,
    required this.paymentStatus,
  });

  final String id;
  final String createdAt;
  final String status;
  final String paymentStatus;

  bool get isPaymentDue {
    return status == 'received' && paymentStatus == 'unpaid';
  }
}
