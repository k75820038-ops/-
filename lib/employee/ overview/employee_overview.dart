import 'package:flutter/material.dart';
import 'package:library_app/employee/books/employee_books.dart';
import 'package:library_app/employee/requests/employee_requests.dart';

class EmployeeOverview extends StatelessWidget {
  final bool isArabic;
  final ValueChanged<int> onOpen;
  final List<BorrowRequest> requests;
  final List<EmployeeBook> books;

  const EmployeeOverview({
    super.key,
    required this.isArabic,
    required this.onOpen,
    required this.requests,
    required this.books,
  });
  @override
  Widget build(BuildContext context) {
    final newCount = requests.where((r) => !r.finished && r.items.any((i) => !i.deleted))
        .length;

// الكتب المقبولة بالطلبات المنتهية
    final accepted = [
      for (final r in requests)
        if (r.finished)
          for (final i in r.items)
            if (i.status == ItemStatus.accepted && !i.deleted) i,
    ];
    final toDeliver = accepted.where((i) => !i.delivered).length;
    final toReturn = accepted.where((i) => i.delivered && i.returnedAt == null).length;
    final bookCount = books.where((b) => !b.deleted).length;
    final counts = ['$newCount', '$bookCount', '$toDeliver', '$toReturn'];
    final cards = [(Icons.receipt_long_outlined, isArabic ? 'طلبات جديدة' : 'New Requests', ),
      (Icons.menu_book_outlined, isArabic ? 'الكتب' : 'Books', ),
      (Icons.local_shipping_outlined, isArabic ? 'التسليم' : 'Deliveries', ),
      (Icons.assignment_return_outlined, isArabic ? 'الإرجاع' : 'Returns', ),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isArabic
                ? 'مرحباً بك في لوحة الموظف'
                : 'Welcome to Employee Dashboard',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            isArabic
                ? 'من هنا يمكنك إدارة العمليات اليومية للمكتبة.'
                : 'Manage the daily library operations from here.',
          ),

          const SizedBox(height: 25),

          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 900 ? 4
                  : constraints.maxWidth >= 500
                  ? 2
                  : 1;

              return GridView.count(
                crossAxisCount: columns,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: columns == 1 ? 3.2 : 1.7,
                children: [
                  for (final (i, card) in cards.indexed)
                   Card(
                    clipBehavior: Clip.antiAlias,
                     child: InkWell(
                         // أرقام الصفحات: طلبات، كتب، تسليم، إرجاع
                        onTap: () => onOpen(const [4, 1, 5, 6][i]),
                        child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(card.$1, size: 32),
                            const SizedBox(height: 10),
                            Text(card.$2, textAlign: TextAlign.center,),
                            const SizedBox(height: 6),
                            Text(counts[i], style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold,),),
                          ],
                        ),
                      ),
                    ),
              )
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}