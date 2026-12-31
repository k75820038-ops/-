import 'package:flutter/material.dart';
import 'package:library_app/models/order_cart.dart';
import 'package:library_app/providers/notification_provider.dart';
import 'package:library_app/repositories/api_profile_repository.dart';

import '../providers/locale_provider.dart';
import 'profile_screen.dart';
import '../models/book.dart';
import '../repositories/api_books_repository.dart';
import '../repositories/api_orders_repository.dart';
import '../repositories/api_payment_repository.dart';
import '../services/api_client.dart';
import 'login/login_screen.dart';
import '../repositories/books_repository.dart';
import '../theme/app_colors.dart';
import '../widgets/home_header.dart';
import '../widgets/welcome_section.dart';
import '../widgets/search_bar.dart';
import '../widgets/categories_section.dart';
import '../widgets/books_section.dart';
import '../widgets/library_background.dart';
import '../widgets/bottom_nav_bar.dart';

import 'borrow_request_screen.dart';
import 'my_loans_screen.dart';
import 'favorites_screen.dart';

class HomeScreen extends StatefulWidget {
  final LocaleProvider localeProvider;
  final NotificationProvider notificationProvider;
  const HomeScreen({super.key, required this.localeProvider,required this.notificationProvider,});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedIndex = 0;
  bool get isArabic => widget.localeProvider.isArabic;

  String _t(String en, String ar) => isArabic ? ar : en;
  String _searchQuery = '';
  String? _selectedCategory;
  BookAvailability? _selectedAvailability;

  final _profileRepository = ApiProfileRepository();
  final _ordersRepository = ApiOrdersRepository();
  final _paymentRepository = ApiPaymentRepository();
  final BooksRepository _booksRepository = ApiBooksRepository();

  Future<void> _handleLogout() async {
    try {
      await ApiClient.instance.post('/auth/logout');
    } catch (_) {
      // حتى لو السيرفر ما رد، منطلع من الحساب بالجهاز
    }
    ApiClient.instance.clearAuthToken();
    await OrderCart.clear();
    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => LoginScreen(
          localeProvider: widget.localeProvider,
          notificationProvider: widget.notificationProvider,
        ),
      ),
          (_) => false,
    );
  }
  @override
  void initState() {
    super.initState();
    widget.notificationProvider.initialize();
  }
  void _onSearchChanged(String query) {
    setState(() {
      _searchQuery = query;
    });
  }

  void _onCategorySelected(String category) {
    setState(() {
      _selectedCategory = category == 'All' ? null : category;
    });
  }

  void _onAvailabilitySelected(BookAvailability? availability) {
    setState(() {
      _selectedAvailability = availability;
    });
  }

  Widget _buildHomeContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HomeHeader(localeProvider: widget.localeProvider,notificationProvider: widget.notificationProvider,),
          const SizedBox(height: 24),

          WelcomeSection(localeProvider: widget.localeProvider),

          const SizedBox(height: 20),

          SearchBarWidget(
            localeProvider: widget.localeProvider,
            onSearchChanged: _onSearchChanged,
            selectedAvailability: _selectedAvailability,
            onAvailabilityChanged: _onAvailabilitySelected,
          ),

          const SizedBox(height: 24),

          Text(
            _t('Explore Categories','استكشف التصنيفات',),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.brown,
            ),
          ),

          const SizedBox(height: 12),

          CategoriesSection(
            localeProvider: widget.localeProvider,
            selectedCategory: _selectedCategory ?? 'All',
            onCategorySelected: _onCategorySelected,
          ),

          const SizedBox(height: 24),

          Text(
            _t('Discover Books', 'اكتشف الكتب'),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.brown,
            ),
          ),

          const SizedBox(height: 16),

          BooksSection(
            booksRepository: _booksRepository,
            localeProvider: widget.localeProvider,
            searchQuery: _searchQuery,
            category: _selectedCategory,
            availability: _selectedAvailability,
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedPage() {
    switch (selectedIndex) {
      case 0:
        return _buildHomeContent();

      case 1:
        return FavoritesScreen(
          booksRepository: _booksRepository,
          localeProvider: widget.localeProvider,
        );
      case 2:
        return BorrowRequestScreen(
          localeProvider: widget.localeProvider,
          ordersRepository: _ordersRepository,
          onBackToLibrary: () {
            setState(() {
              selectedIndex = 0;
            });
          },
        );

      case 3:
        return MyLoansScreen(
          ordersRepository: _ordersRepository,
          paymentRepository: _paymentRepository,
          localeProvider: widget.localeProvider,
        );

      case 4:
        return ProfileScreen(
          profileRepository: _profileRepository,
          localeProvider: widget.localeProvider,
          onLogout: _handleLogout,
        );

      default:
        return _buildHomeContent();
    }
  }

  @override
  Widget build(BuildContext context) {
    return LibraryBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(child: _buildSelectedPage()),
        bottomNavigationBar: BottomNavBar(
          localeProvider: widget.localeProvider,
          selectedIndex: selectedIndex,
          onItemSelected: (index) {
            setState(() {
              selectedIndex = index;
            });
          },
        ),
      ),
    );
  }
}
