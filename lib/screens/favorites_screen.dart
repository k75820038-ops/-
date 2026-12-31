import 'package:flutter/material.dart';

import '../models/book.dart';
import '../providers/locale_provider.dart';
import '../repositories/books_repository.dart';
import '../repositories/favorites_repository.dart';
import '../theme/app_colors.dart';
import '../widgets/app_snackbar.dart';
import 'book_details_screen.dart';

class FavoritesScreen extends StatefulWidget {
  final BooksRepository booksRepository;
  final LocaleProvider localeProvider;

  const FavoritesScreen({
    super.key,
    required this.booksRepository,
    required this.localeProvider,
  });

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final FavoritesRepository _favoritesRepository = FavoritesRepository.instance;

  List<Book> _books = [];
  Set<String> _failedBookIds = {};

  bool _isLoading = true;
  bool _hasError = false;
  bool _isRemoving = false;

  bool get isArabic => widget.localeProvider.isArabic;

  String _t(String en, String ar) => isArabic ? ar : en;

  @override
  void initState() {
    super.initState();
    _favoritesRepository.addListener(_onFavoritesChanged);
    _loadFavorites();
  }

  @override
  void didUpdateWidget(covariant FavoritesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.booksRepository != widget.booksRepository) {
      _loadFavorites();
    }
  }

  void _onFavoritesChanged() {
    if (mounted) {
      _loadFavorites();
    }
  }

  Future<void> _loadFavorites() async {
    if (_isRemoving) return;

    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      await _favoritesRepository.initialize();

      if (!mounted) return;

      final favoriteIds = _favoritesRepository.favoriteBookIds;

      if (favoriteIds.isEmpty) {
        setState(() {
          _books = [];
          _failedBookIds = {};
          _isLoading = false;
        });
        return;
      }

      final loadedBooks = <Book>[];
      final failedIds = <String>{};

      for (final id in favoriteIds) {
        try {
          final book = await widget.booksRepository.fetchBook(id);
          loadedBooks.add(book);
        } catch (_) {
          failedIds.add(id);
        }
      }

      if (!mounted) return;

      setState(() {
        _books = loadedBooks;
        _failedBookIds = failedIds;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _hasError = true;
        _isLoading = false;
      });
    }
  }

  void _openBookDetails(Book book) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BookDetailsScreen.fromBook(
          book: book,
          localeProvider: widget.localeProvider,
        ),
      ),
    );
  }

  Future<void> _removeFavorite(String bookId) async {
    try {
      await _favoritesRepository.removeFavorite(bookId);

      if (!mounted) return;

      AppSnackBar.showInfo(
        context,
        _t('Book removed from favorites.', 'تمت إزالة الكتاب من المفضلة.'),
      );
    } catch (_) {
      if (!mounted) return;

      AppSnackBar.showInfo(
        context,
        _t(
          'Could not remove this book. Please try again.',
          'تعذرت إزالة الكتاب. حاول مرة أخرى.',
        ),
      );
    }
  }

  Future<void> _removeUnavailableFavorites() async {
    if (_failedBookIds.isEmpty || _isRemoving) return;

    setState(() {
      _isRemoving = true;
    });

    try {
      for (final id in _failedBookIds) {
        await _favoritesRepository.removeFavorite(id);
      }

      if (!mounted) return;

      AppSnackBar.showInfo(
        context,
        _t(
          'Selected saved books removed from favorites.',
          'تمت إزالة الكتب المحفوظة المحددة من المفضلة.',
        ),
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
    } finally {
      if (mounted) {
        setState(() {
          _isRemoving = false;
        });
        _loadFavorites();
      }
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
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.primary,
        elevation: 0,
        centerTitle: true,
        title: Text(
          _t('My Favorites', 'مفضلتي'),
          style: const TextStyle(
            color: AppColors.primary,
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _isLoading ? null : _loadFavorites,
            tooltip: _t('Refresh favorites', 'تحديث المفضلة'),
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.secondary),
      );
    }

    if (_hasError) {
      return _buildMessage(
        icon: Icons.cloud_off_rounded,
        title: _t('Could not load favorites', 'تعذر تحميل المفضلة'),
        message: _t(
          'Please check your connection and try again.',
          'يرجى التحقق من الاتصال والمحاولة مرة أخرى.',
        ),
        buttonText: _t('Try Again', 'حاول مجدداً'),
        onPressed: _loadFavorites,
      );
    }

    if (_books.isEmpty && _failedBookIds.isEmpty) {
      return _buildMessage(
        icon: Icons.favorite_border_rounded,
        title: _t('No Favorites Yet', 'لا توجد كتب مفضلة بعد'),
        message: _t(
          'Books you add to your favorites will appear here.',
          'الكتب التي تضيفها إلى المفضلة ستظهر هنا.',
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.secondary,
      onRefresh: _loadFavorites,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          if (_books.isNotEmpty) ...[
            Text(
              isArabic
                  ? '${_books.length} كتاب في المفضلة'
                  : '${_books.length} Favorite Books',
              style: const TextStyle(
                color: AppColors.greyText,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 14),
            ..._books.map(_buildBookCard),
          ],
          if (_failedBookIds.isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildUnavailableSection(),
          ],
        ],
      ),
    );
  }

  Widget _buildBookCard(Book book) {
    final isAvailable = book.availability == BookAvailability.available;

    final statusText = switch (book.availability) {
      BookAvailability.available => _t('Available', 'متوفر'),
      BookAvailability.borrowed => _t('Borrowed', 'مُستعار'),
      BookAvailability.unavailable => _t('Unavailable', 'غير متوفر'),
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.beige),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _openBookDetails(book),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 82,
                  height: 112,
                  child: book.cover.isNotEmpty
                      ? Image.network(
                          book.cover,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => _buildCoverPlaceholder(),
                        )
                      : _buildCoverPlaceholder(),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      book.author,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.greyText,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Text(
                      book.category,
                      style: const TextStyle(
                        color: AppColors.lightBrown,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Text(
                      '${book.rentalPrice.toStringAsFixed(0)} ل.س',
                      style: const TextStyle(
                        color: AppColors.secondary,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          isAvailable
                              ? Icons.check_circle_outline
                              : Icons.access_time_rounded,
                          size: 14,
                          color: isAvailable
                              ? const Color(0xFF55704A)
                              : AppColors.secondary,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            statusText,
                            style: TextStyle(
                              color: isAvailable
                                  ? const Color(0xFF55704A)
                                  : AppColors.secondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: _t('Remove from favorites', 'إزالة من المفضلة'),
                onPressed: () => _removeFavorite(book.id),
                icon: const Icon(
                  Icons.favorite_rounded,
                  color: AppColors.secondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUnavailableSection() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.beige),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.info_outline_rounded,
                color: AppColors.secondary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _t('Some books could not be loaded', 'تعذر تحميل بعض الكتب'),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            _t(
              'This may be temporary. Check your connection or retry before removing these saved books.',
              'قد تكون المشكلة مؤقتة. تحقق من اتصالك أو أعد المحاولة قبل إزالة هذه الكتب المحفوظة.',
            ),
            style: const TextStyle(
              color: AppColors.greyText,
              fontSize: 12,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: _isRemoving ? null : _removeUnavailableFavorites,
            child: Text(
              _isRemoving
                  ? _t('Removing...', 'جارٍ الحذف...')
                  : _t('Remove these saved books', 'إزالة هذه الكتب المحفوظة'),
              style: const TextStyle(
                color: AppColors.secondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessage({
    required IconData icon,
    required String title,
    required String message,
    String? buttonText,
    VoidCallback? onPressed,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 65,
              color: AppColors.lightBrown.withValues(alpha: 0.65),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 9),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.greyText,
                fontSize: 13,
                height: 1.6,
              ),
            ),
            if (buttonText != null && onPressed != null) ...[
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: onPressed,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.secondary,
                  foregroundColor: AppColors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
                child: Text(buttonText),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCoverPlaceholder() {
    return Container(
      color: AppColors.beige,
      child: const Center(
        child: Icon(
          Icons.menu_book_rounded,
          size: 38,
          color: AppColors.primary,
        ),
      ),
    );
  }
}
