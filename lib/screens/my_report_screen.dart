import 'package:flutter/material.dart';

import '../models/borrow_order.dart';
import '../repositories/api_orders_repository.dart';

class MyReportScreen extends StatelessWidget {
  const MyReportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    String tr(String en, String ar) => isArabic ? ar : en;

    return Scaffold(
      appBar: AppBar(title: Text(tr('My report', 'تقريري'))),
      body: FutureBuilder<List<BorrowOrder>>(
        future: ApiOrdersRepository().fetchMyOrders(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text(tr('Could not load', 'تعذّر التحميل')),
            );
          }
          final orders = snapshot.data;
          if (orders == null) {
            return const Center(child: CircularProgressIndicator());
          }

          // الكتب اللي استلمها ولسا ما رجّعها
          final current = [
            for (final order in orders)
              for (final item in order.items)
                if (item.actualPickupDate != null &&
                    item.actualReturnDate == null)
                  item,
          ];
          final late = current.where((i) => i.lateDays > 0).length;
          final paid = orders
              .where((o) => o.paymentStatus == BorrowPaymentStatus.paid)
              .fold(0.0, (sum, o) => sum + o.paymentAmount);

          String due(BorrowOrderItem item) {
            final date = item.dueReturnDate;
            if (date == null) return '—';
            final left = DateUtils.dateOnly(date)
                .difference(DateUtils.dateOnly(DateTime.now()))
                .inDays;
            return left < 0
                ? '${tr('Late days', 'أيام التأخير')}: ${-left}'
                : '${tr('Days left', 'الأيام الباقية')}: $left';
          }

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Card(
                child: Column(
                  children: [
                    ListTile(
                      title: Text(tr('Books with you', 'الكتب اللي معك')),
                      trailing: Text('${current.length}'),
                    ),
                    ListTile(
                      title: Text(tr('Overdue', 'المتأخرة')),
                      trailing: Text('$late'),
                    ),
                    ListTile(
                      title: Text(tr('Total paid', 'مجموع المدفوع')),
                      trailing: Text('${paid.toStringAsFixed(0)} ل.س'),
                    ),
                  ],
                ),
              ),
              for (final item in current)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.menu_book_outlined),
                    title: Text(item.title),
                    subtitle: Text(due(item)),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}