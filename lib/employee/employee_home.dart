import 'package:library_app/employee/%20overview/employee_overview.dart';
import 'package:library_app/employee/books/employee_books.dart';
import 'package:library_app/employee/categories/employee_categories.dart';
import 'package:library_app/employee/copies/employee_copies.dart';
import 'package:library_app/employee/deliveries/employee_deliveries.dart';
import 'package:library_app/employee/employee_section.dart';
import 'package:library_app/employee/requests/employee_requests.dart';
import 'package:library_app/employee/returns/employee_returns.dart';
import 'package:flutter/material.dart';
import 'package:library_app/repositories/api_staff_orders_repository.dart';



class EmployeeHome extends StatefulWidget {
  const EmployeeHome({super.key,this.onToggleLanguage,this.requests = const [],this.books = const [],this.categories = const {}, this.onLogout,this.bell});
  final VoidCallback? onToggleLanguage;
  final List<BorrowRequest> requests;
  final List<EmployeeBook> books;
  final Map<int, String> categories;
  final VoidCallback? onLogout;
  final Widget? bell;
  @override
  State<EmployeeHome> createState() => _EmployeeHomeState();
}

class _EmployeeHomeState extends State<EmployeeHome> {
  int selectedIndex = 0;
  late List<BorrowRequest> requests = widget.requests;

  @override
  void initState() {
    super.initState();
    loadRequests();
  }

  Future<void> loadRequests() async {
    try {
      final result = await ApiStaffOrdersRepository().fetch();
      if (mounted) setState(() => requests = result);
    } catch (e) {
      debugPrint('Orders error: $e');
    }
  }
  late final books = [...widget.books];
  void selectPage(int index, {bool closeDrawer = false}) {
    loadRequests();
    if (closeDrawer) {
      Navigator.of(context).pop();
    }

    setState(() {
      selectedIndex = index;
    });
  }

  Widget buildSidebar(bool isArabic, {bool isDrawer = false}) {
    final theme = Theme.of(context);

    return Container(
      color: theme.colorScheme.primary,
      child: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          const SizedBox(height: 15),

          ListTile(
            leading: const Icon(
              Icons.menu_book_rounded,
              color: Colors.white,
            ),
            title: Text(
              isArabic ? 'المكتبة' : 'Book Library',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          const Divider(color: Colors.white38),
          ListTile(
            leading: const Icon(Icons.language, color: Colors.white),
            title: Text(
              isArabic ? 'English' : 'العربية',
              style: const TextStyle(color: Colors.white),
            ),
            onTap: widget.onToggleLanguage,
          ),

          ListTile(
            leading: const Icon(Icons.logout, color: Colors.white),
            title: Text(
              isArabic ? 'تسجيل الخروج' : 'Logout',
              style: const TextStyle(color: Colors.white),
            ),
            onTap: widget.onLogout,
          ),

          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              isArabic ? 'لوحة الموظف' : 'Employee Dashboard',
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 13,
              ),
            ),
          ),

          for (int i = 0; i < sections.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: ListTile(
                selected: selectedIndex == i,
                selectedTileColor: theme.colorScheme.secondary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                leading: Icon(
                  sections[i].icon,
                  color: Colors.white,
                ),
                title: Text(
                  isArabic
                      ? sections[i].titleAr
                      : sections[i].titleEn,
                  style: const TextStyle(color: Colors.white),
                ),
                onTap: () => selectPage(
                  i,
                  closeDrawer: isDrawer,
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    final pages = <Widget>[
      EmployeeOverview(isArabic: isArabic, onOpen: selectPage, requests: requests, books: books,),
      EmployeeBooks(isArabic: isArabic, books: books, categories: widget.categories),
      EmployeeCopies(isArabic: isArabic),
      EmployeeCategories(isArabic: isArabic),
      EmployeeRequests(isArabic: isArabic, requests: requests),
      EmployeeDeliveries(isArabic: isArabic, requests: requests),
      EmployeeReturns(isArabic: isArabic, requests: requests),
    ];

    return Scaffold(
      appBar: AppBar(
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu_book_rounded),
            tooltip: isArabic ? 'القائمة' : 'Menu',
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        title: Text(
          isArabic
              ? sections[selectedIndex].titleAr
              : sections[selectedIndex].titleEn,
        ),
        actions: [if (widget.bell != null) widget.bell!],
      ),
      drawer: Drawer(
        child: SafeArea(
          child: buildSidebar(isArabic, isDrawer: true),
        ),
      ),
      body: IndexedStack(
        index: selectedIndex,
        children: pages,
      ),
    );
  }
}




