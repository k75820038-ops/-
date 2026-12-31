import 'package:flutter/material.dart';
import 'package:library_app/admin/employees/employees_screen.dart';
import 'package:library_app/admin/finance/owner_payments_screen.dart';
import 'package:library_app/admin/reports/daily_reports_screen.dart';
import 'package:library_app/admin/reports/statistics_screen.dart';
import 'package:library_app/employee/books/employee_books.dart';
import 'package:library_app/employee/copies/employee_copies.dart';
import 'package:library_app/employee/deliveries/employee_deliveries.dart';
import 'package:library_app/employee/requests/employee_requests.dart';
import 'package:library_app/employee/returns/employee_returns.dart';
import 'package:library_app/repositories/api_staff_orders_repository.dart';
import 'package:library_app/services/api_client.dart';
import 'package:library_app/theme/app_colors.dart';

import 'overview/overview_screen.dart';
import 'overview/recent_orders_table.dart';
import 'reports/reports_screen.dart';

enum LibraryPage {
  overview,
  orders,
  books,
  payments,
  wallet,
  returns,
  reports,
  employees,
}

class LibraryHome extends StatefulWidget {
  const LibraryHome({super.key, this.onToggleLanguage, this.onLogout,this.bell});

  final VoidCallback? onToggleLanguage;
  final VoidCallback? onLogout;
  final Widget? bell;
  @override
  State<LibraryHome> createState() => _LibraryHomeState();
}

class _LibraryHomeState extends State<LibraryHome> {
  static const icons = {
    LibraryPage.overview: Icons.dashboard_outlined,
    LibraryPage.orders: Icons.receipt_long_outlined,
    LibraryPage.books: Icons.menu_book_outlined,
    LibraryPage.payments: Icons.payments_outlined,
    LibraryPage.wallet: Icons.account_balance_wallet_outlined,
    LibraryPage.returns: Icons.assignment_return_outlined,
    LibraryPage.reports: Icons.bar_chart_outlined,
    LibraryPage.employees: Icons.people_outline,
  };

  LibraryPage selectedPage = LibraryPage.overview;
  List<RecentOrder> orders = [];
  List<BorrowRequest> ownerRequests = [];
  List<DailyReport> ownerReports = [];
  List<dynamic> walletTransactions = [];
  String walletBalance = '0';
  final ownerBooks = <EmployeeBook>[];

  @override
  void initState() {
    super.initState();
    refresh();
  }

  void refresh() {
    loadOrders();
    loadSummary();
    loadWallet();
    loadRequests();
    loadReports();
  }

  void selectPage(LibraryPage page) {
    refresh();
    setState(() => selectedPage = page);
  }

  Future<LibraryReport> loadPeriodReport(String from, String to) async {
    final api = ApiClient.instance;
    final range = 'from=$from&to=$to';

    final orders = await api.get('/owner/reports/orders?$range');
    final borrowed = await api.get('/owner/reports/borrowed-books?$range');

    return LibraryReport(
      orderCount: orders.data['data']['total_orders'] as int,
      borrowedBookCount: borrowed.data['data']['total_borrowed'] as int,
    );
  }

  Future<void> loadRequests() async {
    try {
      final result = await ApiStaffOrdersRepository().fetch();
      if (mounted) setState(() => ownerRequests = result);
    } catch (e) {
      debugPrint('Owner requests error: $e');
    }
  }

  Future<void> loadReports() async {
    try {
      // بيولّد تقرير اليوم، وبعدين بيجيب القائمة
      await ApiClient.instance.post('/owner/daily-reports/generate');
      final response = await ApiClient.instance.get('/owner/daily-reports');

      final result = [
        for (final r in response.data['data'] as List)
          DailyReport(
            employee: '${r['employee']?['name']}',
            date: '${r['report_date']}'.split('T').first,
            startedAt: '${r['data']['started_at'] ?? '—'}',
            endedAt: '${r['data']['ended_at'] ?? '—'}',
            received: r['data']['library']['new_orders'] as int,
            returned: r['data']['counts']['returned_books'] as int,
            approved: r['data']['counts']['approved_books'] as int,
            rejected: [
              for (final x in r['data']['rejections'] as List)
                (book: '${x['book_title']}', reason: '${x['reason']}'),
            ],
          ),
      ];
      if (mounted) setState(() => ownerReports = result);
    } catch (e) {
      debugPrint('Reports error: $e');
    }
  }

  Map<String, dynamic> summary = {};

  Future<void> loadSummary() async {
    try {
      final response = await ApiClient.instance.get('/dashboard/summary');
      if (!mounted) return;
      setState(() {
        summary = Map<String, dynamic>.from(response.data['data']);
      });
    } catch (e) {
      debugPrint('Summary error: $e');
    }
  }

  Future<void> loadOrders() async {
    try {
      final response =
      await ApiClient.instance.get('/dashboard/orders?per_page=50');

      final result = <RecentOrder>[
        for (final o in response.data['data']['data'] as List)
          RecentOrder(
            id: '${o['order_id']}',
            createdAt: '${o['created_at']}'.split('T').first,
            status: (o['items'] as List)
                .any((i) => i['actual_pickup_date'] != null)
                ? 'received'
                : (o['items'] as List)
                .any((i) => i['fulfillment_status'] == 'sent')
                ? 'shipped'
                : 'preparing',
            paymentStatus:
            o['payment']?['status'] == 'paid' ? 'paid' : 'unpaid',
          ),
      ];

      if (mounted) setState(() => orders = result);
    } catch (e) {
      debugPrint('Owner orders error: $e');
    }
  }
  Map<String, double> walletHistory = {};

  Future<void> loadWallet() async {
    try {
      final response =
      await ApiClient.instance.get('/dashboard/wallet?per_page=30');

      // الحركات جاية من الأحدث للأقدم، فمنعكسها
      final transactions =
      (response.data['transactions'] as List).reversed.toList();

      if (!mounted) return;
      setState(() {
        walletHistory = {
          for (final (i, t) in transactions.indexed)
            '${i + 1}': double.parse('${t['balance_after']}'),
        };
        walletBalance = '${response.data['balance']}';
        walletTransactions = response.data['transactions'] as List;
      });
    } catch (e) {
      debugPrint('Wallet error: $e');
    }
  }

  Widget sidebar(BuildContext context, ValueChanged<LibraryPage> onSelect) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    String tr(String en, String ar) => isArabic ? ar : en;

    final labels = {
      LibraryPage.overview: tr('Overview', 'نظرة عامة'),
      LibraryPage.orders: tr('Orders', 'الطلبات'),
      LibraryPage.books: tr('Books & Stock', 'الكتب والمخزون'),
      LibraryPage.payments: tr('Payments', 'الدفعات'),
      LibraryPage.wallet: tr('Wallet', 'المحفظة'),
      LibraryPage.returns: tr('Returns', 'الإرجاعات'),
      LibraryPage.reports: tr('Reports', 'التقارير'),
      LibraryPage.employees: tr('Employees', 'الموظفون'),
    };

    return Material(
      color: AppColors.primary,
      child: ListView(
      padding: const EdgeInsets.all(14),
      children: [
        ListTile(
          leading: const Icon(Icons.menu_book_rounded, color: AppColors.white),
          title: Text(
            tr('Book Library', 'المكتبة'),
            style: const TextStyle(color: AppColors.white),
          ),
        ),
        const Divider(color: AppColors.lightBrown),
        TextButton.icon(
          onPressed: widget.onToggleLanguage,
          style: TextButton.styleFrom(foregroundColor: AppColors.white),
          icon: const Icon(Icons.language),
          label: Text(isArabic ? 'English' : 'العربية'),
        ),
        for (final page in LibraryPage.values)
          ListTile(
            selected: selectedPage == page,
            selectedColor: AppColors.white,
            selectedTileColor: AppColors.lightBrown,
            iconColor: AppColors.beige,
            textColor: AppColors.beige,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(13),
            ),
            leading: Icon(icons[page]),
            title: Text(labels[page]!),
            onTap: () => onSelect(page),
          ),
        const Divider(color: AppColors.lightBrown),
        ListTile(
          iconColor: AppColors.beige,
          textColor: AppColors.beige,
          leading: const Icon(Icons.logout),
          title: Text(tr('Logout', 'تسجيل الخروج')),
          onTap: widget.onLogout,
        ),
      ],
      ),
    );
  }

  Widget buildPage(LibraryPage page) {
    switch (page) {
      case LibraryPage.overview:
        return OverviewScreen(
          preparingOrders: summary['to_deliver'] as int?,
          dispatchedOrders: summary['on_loan'] as int?,
          paymentDueOrders: summary['awaiting_payment'] as int?,
          lowStockBooks: summary['low_stock'] as int?,
          onPreparing: () => selectPage(LibraryPage.orders),
          onDispatched: () => selectPage(LibraryPage.returns),
          onPaymentDue: () => selectPage(LibraryPage.orders),
          onLowStock: () => selectPage(LibraryPage.books),
          orders: orders,
          revenue: walletHistory,
        );

      case LibraryPage.orders:
        final isArabic = Localizations.localeOf(context).languageCode == 'ar';
        return DefaultTabController(
          length: 2,
          child: Column(
            children: [
              TabBar(
                tabs: [
                  Tab(text: isArabic ? 'الطلبات' : 'Requests'),
                  Tab(text: isArabic ? 'التسليم' : 'Deliveries'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    EmployeeRequests(isArabic: isArabic, requests: ownerRequests),
                    EmployeeDeliveries(isArabic: isArabic, requests: ownerRequests),
                  ],
                ),
              ),
            ],
          ),
        );

      case LibraryPage.books:
        final isArabic = Localizations.localeOf(context).languageCode == 'ar';
        return DefaultTabController(
          length: 2,
          child: Column(
            children: [
              TabBar(
                tabs: [
                  Tab(text: isArabic ? 'الكتب' : 'Books'),
                  Tab(text: isArabic ? 'النسخ' : 'Copies'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    EmployeeBooks(isArabic: isArabic, books: ownerBooks),
                    EmployeeCopies(isArabic: isArabic),
                  ],
                ),
              ),
            ],
          ),
        );
      case LibraryPage.payments:
        return const OwnerPaymentsScreen();

      case LibraryPage.wallet:
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Card(
              child: ListTile(
                leading: const Icon(Icons.account_balance_wallet_outlined),
                title: Text('$walletBalance ل.س'),
              ),
            ),
            for (final t in walletTransactions)
              ListTile(
                title: Text('${t['amount']} ل.س'),
                subtitle: Text(
                  '${t['description'] ?? ''}\n'
                      '${'${t['created_at']}'.split('T').first}',
                ),
              ),
          ],
        );

      case LibraryPage.returns:
        return EmployeeReturns(
          isArabic: Localizations.localeOf(context).languageCode == 'ar',
          requests: ownerRequests,
        );

      case LibraryPage.reports:
        final isArabic = Localizations.localeOf(context).languageCode == 'ar';
        return DefaultTabController(
          length: 3,
          child: Column(
            children: [
              TabBar(
                tabs: [
                  Tab(text: isArabic ? 'تقرير الفترة' : 'By period'),
                  Tab(text: isArabic ? 'تقارير الموظفين' : 'Employee reports'),
                  Tab(text: isArabic ? 'الإحصائيات' : 'Statistics'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    ReportsScreen(onLoadReport: loadPeriodReport),
                    DailyReportsScreen(reports: ownerReports),
                    const StatisticsScreen(),
                  ],
                ),
              ),
            ],
          ),
        );

      case LibraryPage.employees:
        return const EmployeesScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return Scaffold(
      appBar: AppBar(
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu_book_rounded),
            tooltip: isArabic ? 'القائمة' : 'Menu',
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        title: Text(isArabic ? 'المكتبة' : 'Book Library'),
        actions: [if (widget.bell != null) widget.bell!],
      ),
      drawer: Drawer(
        backgroundColor: AppColors.primary,
        child: SafeArea(
          child: sidebar(context, (page) {
            Navigator.of(context).pop();
            selectPage(page);
          }),
        ),
      ),
      body: IndexedStack(
        index: selectedPage.index,
        children: [
          for (final page in LibraryPage.values)
            KeyedSubtree(key: ValueKey(page), child: buildPage(page)),
        ],
      ),
    );
  }
}