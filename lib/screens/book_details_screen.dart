import 'package:flutter/material.dart';

import '../models/book.dart';
import '../theme/app_colors.dart';
import '../models/order_cart.dart';
import '../widgets/app_snackbar.dart';
import '../repositories/favorites_repository.dart';
import '../providers/locale_provider.dart';

class BookDetailsScreen extends StatefulWidget {
  final Map<String, String> book;
  final Book? model;
  final LocaleProvider localeProvider;

  const BookDetailsScreen({
    super.key,
    required this.book,
    required this.localeProvider,
  }) : model = null;

  const BookDetailsScreen.fromBook({
    super.key,
    required Book book,
    required this.localeProvider,
  }) : model = book,
       book = const {};

  @override
  State<BookDetailsScreen> createState() => _BookDetailsScreenState();
}

class _BookDetailsScreenState extends State<BookDetailsScreen> {
  final FavoritesRepository _favoritesRepository = FavoritesRepository.instance;

  bool get isArabic => widget.localeProvider.isArabic;

  String _t(String en, String ar) => isArabic ? ar : en;

  String get bookId => widget.model?.id ?? widget.book['id'] ?? '';

  String get bookTitle =>
      widget.model?.title ??
      widget.book['title'] ??
      _t('Unknown Book', 'كتاب غير معروف');

  String get author =>
      widget.model?.author ??
      widget.book['author'] ??
      _t('Unknown Author', 'مؤلف غير معروف');

  String get category =>
      widget.model?.category ??
      widget.book['category'] ??
      _t('Uncategorized', 'غير مصنف');

  String get status {
    if (widget.model != null) {
      switch (widget.model!.availability) {
        case BookAvailability.available:
          return _t('Available', 'متوفر');
        case BookAvailability.borrowed:
          return _t('Borrowed', 'مُستعار');
        case BookAvailability.unavailable:
          return _t('Unavailable', 'غير متوفر');
      }
    }

    final rawStatus = widget.book['status'] ?? 'Unknown';

    switch (rawStatus.trim().toLowerCase()) {
      case 'available':
        return _t('Available', 'متوفر');
      case 'borrowed':
        return _t('Borrowed', 'مُستعار');
      case 'unavailable':
        return _t('Unavailable', 'غير متوفر');
      default:
        return rawStatus == 'Unknown' ? _t('Unknown', 'غير معروف') : rawStatus;
    }
  }

  String get cover => widget.model?.cover ?? widget.book['cover'] ?? '';

  String get price => widget.model != null
      ? widget.model!.rentalPrice.toStringAsFixed(2)
      : widget.book['price'] ?? '0';

  String get description =>
      widget.model?.description ??
      widget.book['description'] ??
      _t('No description available.', 'لا يوجد وصف متاح.');

  String get pages =>
      widget.model?.pages?.toString() ??
      widget.book['pages'] ??
      _t('Not specified', 'غير محدد');

  String get publisher =>
      widget.model?.publisher ??
      widget.book['publisher'] ??
      _t('Not specified', 'غير محدد');

  String get publicationYear =>
      widget.model?.publicationYear?.toString() ??
      widget.book['year'] ??
      _t('Not specified', 'غير محدد');

  bool get isFavorite => _favoritesRepository.isFavorite(bookId);

  bool get isAvailable => status == _t('Available', 'متوفر');

  Map<String, String> get _cartBookData {
    if (widget.model == null) {
      return widget.book;
    }

    final book = widget.model!;

    return {
      'id': book.id,
      'title': book.title,
      'author': book.author,
      'category': book.category,
      'status': 'Available',
      'cover': book.cover,
      'price': book.rentalPrice.toStringAsFixed(2),
      'description': book.description,
      'pages': book.pages?.toString() ?? '',
      'publisher': book.publisher ?? '',
      'year': book.publicationYear?.toString() ?? '',
    };
  }

  @override
  void initState() {
    super.initState();
    _favoritesRepository.addListener(_onFavoritesChanged);
    _initializeFavorites();
  }

  Future<void> _initializeFavorites() async {
    try {
      await _favoritesRepository.initialize();
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showInfo(
        context,
        _t('Could not load favorites.', 'تعذر تحميل المفضلة.'),
      );
    }
  }

  void _onFavoritesChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _toggleFavorite() async {
    if (bookId.trim().isEmpty) {
      AppSnackBar.showInfo(
        context,
        _t('Book ID is missing.', 'معرّف الكتاب غير موجود.'),
      );
      return;
    }

    try {
      final added = await _favoritesRepository.toggleFavorite(bookId);

      if (!mounted) return;

      AppSnackBar.showInfo(
        context,
        added
            ? '$bookTitle ${_t('added to favorites', 'أُضيف إلى المفضلة')}'
            : '$bookTitle ${_t('removed from favorites', 'أُزيل من المفضلة')}',
      );
    } catch (_) {
      if (!mounted) return;

      AppSnackBar.showInfo(
        context,
        _t(
          'Could not update favorites. Please try again.',
          'تعذر تحديث المفضلة. حاول مرة أخرى.',
        ),
      );
    }
  }

  Future<void> _addToOrder() async {
    try {
      final added = widget.model != null
          ? await OrderCart.addBookModel(widget.model!)
          : await OrderCart.addBook(_cartBookData);

      if (!mounted) return;

      if (added) {
        AppSnackBar.showSuccess(
          context,
          '$bookTitle ${_t('added to your order', 'أُضيف إلى طلبك')}',
        );
      } else {
        AppSnackBar.showInfo(
          context,
          '$bookTitle ${_t('is already in your order', 'موجود بالفعل في طلبك')}',
        );
      }
    } catch (_) {
      if (!mounted) return;

      AppSnackBar.showInfo(
        context,
        _t(
          'Could not add this book to your order. Please try again.',
          'تعذر إضافة الكتاب إلى طلبك. حاول مرة أخرى.',
        ),
      );
    }
  }

  @override
  void dispose() {
    _favoritesRepository.removeListener(_onFavoritesChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.primary,
        elevation: 0,
        centerTitle: true,
        title: Text(
          _t('Book Details', 'تفاصيل الكتاب'),
          style: const TextStyle(
            color: AppColors.primary,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _toggleFavorite,
            icon: Icon(
              isFavorite
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              color: AppColors.secondary,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 135,
                  height: 195,
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.13),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: cover.isNotEmpty
                        ? Image.network(
                            cover,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return _buildCoverPlaceholder();
                            },
                          )
                        : _buildCoverPlaceholder(),
                  ),
                ),
                const SizedBox(width: 17),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 5),
                      Text(
                        bookTitle,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 9),
                      Text(
                        author,
                        style: const TextStyle(
                          color: AppColors.greyText,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 15),
                      _buildTag(
                        category,
                        AppColors.lightBrown,
                        Icons.category_outlined,
                      ),
                      const SizedBox(height: 9),
                      _buildTag(
                        status,
                        isAvailable
                            ? AppColors.lightBrown
                            : AppColors.secondary,
                        isAvailable
                            ? Icons.check_circle_outline
                            : Icons.access_time_rounded,
                      ),
                      const SizedBox(height: 17),
                      Text(
                        '$price ل.س',
                        style: const TextStyle(
                          color: AppColors.secondary,
                          fontSize: 23,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        _t('Rental Price', 'سعر الاستعارة'),
                        style: const TextStyle(
                          color: AppColors.greyText,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),
            _buildSectionTitle(_t('About This Book', 'عن هذا الكتاب')),
            const SizedBox(height: 12),
            _buildInfoContainer(
              child: Text(
                description,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.8,
                  color: AppColors.greyText,
                ),
              ),
            ),
            const SizedBox(height: 28),
            _buildSectionTitle(_t('Book Information', 'معلومات الكتاب')),
            const SizedBox(height: 12),
            _buildInfoContainer(
              child: Column(
                children: [
                  _buildInfoRow(
                    Icons.person_outline_rounded,
                    _t('Author', 'المؤلف'),
                    author,
                  ),
                  _buildInfoDivider(),
                  _buildInfoRow(
                    Icons.category_outlined,
                    _t('Category', 'التصنيف'),
                    category,
                  ),
                  _buildInfoDivider(),
                  _buildInfoRow(
                    Icons.menu_book_rounded,
                    _t('Pages', 'عدد الصفحات'),
                    pages,
                  ),
                  _buildInfoDivider(),
                  _buildInfoRow(
                    Icons.business_outlined,
                    _t('Publisher', 'دار النشر'),
                    publisher,
                  ),
                  _buildInfoDivider(),
                  _buildInfoRow(
                    Icons.calendar_today_outlined,
                    _t('Publication Year', 'سنة النشر'),
                    publicationYear,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                onPressed: isAvailable ? _addToOrder : null,
                icon: Icon(
                  isAvailable
                      ? Icons.menu_book_rounded
                      : Icons.lock_outline_rounded,
                  size: 20,
                ),
                label: Text(
                  isAvailable
                      ? _t('Borrow Book', 'استعارة الكتاب')
                      : _t('Currently Unavailable', 'غير متاح حالياً'),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.secondary,
                  disabledBackgroundColor: AppColors.beige,
                  foregroundColor: AppColors.white,
                  disabledForegroundColor: AppColors.greyText,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoContainer({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.beige),
      ),
      child: child,
    );
  }

  Widget _buildCoverPlaceholder() {
    return Container(
      color: AppColors.beige,
      child: const Center(
        child: Icon(
          Icons.menu_book_rounded,
          size: 65,
          color: AppColors.primary,
        ),
      ),
    );
  }

  Widget _buildTag(String text, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: AppColors.primary,
      ),
    );
  }

  Widget _buildInfoDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Divider(
        height: 1,
        color: AppColors.divider.withValues(alpha: 0.7),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: AppColors.lightBrown, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: AppColors.greyText, fontSize: 13),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
