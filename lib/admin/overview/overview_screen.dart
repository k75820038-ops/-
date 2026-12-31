import 'package:flutter/material.dart';
import 'package:library_app/admin/overview/money_chart.dart';
import 'package:library_app/admin/overview/orders_status_chart.dart';
import 'package:library_app/theme/app_colors.dart';



import 'recent_orders_table.dart';
import 'summary_card.dart';

class OverviewScreen extends StatelessWidget {
  const OverviewScreen({
    super.key,
    this.revenue = const {},
    this.preparingOrders,
    this.dispatchedOrders,
    this.paymentDueOrders,
    this.lowStockBooks,
    this.onPreparing,
    this.onDispatched,
    this.onPaymentDue,
    this.onLowStock,
    this.orders = const [],
    this.recentOrders = const [],
  });
  final Map<String, double> revenue;
  final int? preparingOrders;
  final int? dispatchedOrders;
  final int? paymentDueOrders;
  final int? lowStockBooks;
  final VoidCallback? onPreparing;
  final VoidCallback? onDispatched;
  final VoidCallback? onPaymentDue;
  final VoidCallback? onLowStock;
  final List<RecentOrder> orders;
  final List<RecentOrder> recentOrders;

  Widget buildCard(
      String title,
      int? value,
      IconData icon,
      VoidCallback? onTap,
      ) {
    return SizedBox(
      width: 220,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SummaryCard(title: title, value: value, icon: icon),

        ),
      ),
    );

  }


  @override
  Widget build(BuildContext context) {

    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return Scaffold(
      appBar: AppBar(title: Text(isArabic ? 'إدارة المكتبة' : 'Library Management')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          LibraryBanner(onViewOrders: onPreparing),
          const SizedBox(height: 24),
          Text(
            isArabic ? 'نظرة عامة' : 'Overview',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              buildCard(
                isArabic ? 'طلبات قيد التحضير' : 'Orders in Preparation',
                preparingOrders,
                Icons.inventory_2_outlined,
                onPreparing,
              ),
              buildCard(
                isArabic ? 'الطلبات المرسلة' : 'Dispatched Orders',
                dispatchedOrders,
                Icons.local_shipping_outlined,
                onDispatched,
              ),
              buildCard(
                isArabic ? 'الدفع المستحق' : 'Payment Due',
                paymentDueOrders,
                Icons.receipt_long_outlined,
                onPaymentDue,
              ),
              buildCard(
                isArabic ? 'المخزون المنخفض' : 'Low Stock',
                lowStockBooks,
                Icons.menu_book_outlined,
                onLowStock,
              ),
            ],
          ),
          const SizedBox(height: 24),
          OrdersStatusChart(orders: orders),
          const SizedBox(height: 24),
          MoneyChart(revenue: revenue),
        ],
      ),
    );
  }
}

class LibraryBanner extends StatelessWidget {
  const LibraryBanner({super.key, this.onViewOrders});

  final VoidCallback? onViewOrders;

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Stack(
        children: [
          Positioned.fill(
            child: ColoredBox(
              color: AppColors.primary,
              child: Image.asset(
                'assets/images/library.png',
                fit: BoxFit.cover,
                alignment: Alignment.centerRight,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ),
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: AlignmentDirectional.centerStart,
                  end: AlignmentDirectional.centerEnd,
                  colors: [
                    Color(0xE6412417),
                    Color(0xA6412417),
                    Color(0x10412417),
                  ],
                  stops: [0, 0.62, 1],
                ),
              ),
            ),
          ),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 480),
            curve: Curves.easeOut,
            builder: (context, progress, child) {
              return Opacity(
                opacity: progress,
                child: Transform.translate(
                  offset: Offset(0, (1 - progress) * 8),
                  child: child,
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.menu_book_rounded, color: AppColors.card),
                  const SizedBox(height: 12),
                  Text(
                    isArabic ? 'إدارة المكتبة' : 'Library Management',
                    style: const TextStyle(
                      color: AppColors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (onViewOrders != null) ...[
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: onViewOrders,
                      icon: const Icon(Icons.arrow_forward, size: 18),
                      label: Text(
                        isArabic
                            ? 'عرض الطلبات قيد التحضير'
                            : 'View Orders in Preparation',
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}