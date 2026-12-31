import 'package:flutter/material.dart';

import '../models/book.dart';
import '../providers/locale_provider.dart';
import '../repositories/books_repository.dart';
import '../theme/app_colors.dart';
import '../screens/book_details_screen.dart';

class BooksSection extends StatefulWidget {
  final BooksRepository booksRepository;
  final LocaleProvider localeProvider;
  final String searchQuery;
  final String? category;
  final BookAvailability? availability;

  const BooksSection({
    super.key,
    required this.booksRepository,
    required this.localeProvider,
    this.searchQuery = '',
    this.category,
    this.availability,
  });

  @override
  State<BooksSection> createState() => _BooksSectionState();
}

class _BooksSectionState extends State<BooksSection> {
  late Future<List<Book>> _booksFuture;

  bool get isArabic => widget.localeProvider.isArabic;

  String _t(String en, String ar) => isArabic ? ar : en;

  @override
  void initState() {
    super.initState();
    _loadBooks();
  }

  @override
  void didUpdateWidget(covariant BooksSection oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.searchQuery != widget.searchQuery ||
        oldWidget.category != widget.category ||
        oldWidget.availability != widget.availability ||
        oldWidget.booksRepository != widget.booksRepository) {
      _loadBooks();
    }
  }

  void _loadBooks() {
    _booksFuture = widget.booksRepository.fetchBooks(
      searchQuery: widget.searchQuery.trim().isEmpty
          ? null
          : widget.searchQuery.trim(),
      category: widget.category,
      availability: widget.availability,
    );
  }

  void _retryLoading() {
    setState(_loadBooks);
  }

  Future<void> _openBookDetails(Book book) async {
    try {
      final details = await widget.booksRepository.fetchBook(book.id);
      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => BookDetailsScreen.fromBook(
            book: details,
            localeProvider: widget.localeProvider,
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_t('Could not load the book', 'تعذّر تحميل الكتاب')),
        ),
      );
    }
  }

  String _getStatusText(BookAvailability availability) {
    switch (availability) {
      case BookAvailability.available:
        return _t('Available', 'متوفر');
      case BookAvailability.borrowed:
        return _t('Borrowed', 'مُستعار');
      case BookAvailability.unavailable:
        return _t('Unavailable', 'غير متوفر');
    }
  }

  Widget _buildPlaceholder() {
    return Container(
      color: AppColors.beige,
      child: const Center(
        child: Icon(
          Icons.menu_book_rounded,
          size: 45,
          color: AppColors.primary,
        ),
      ),
    );
  }

  Widget _buildBookCard(Book book) {
    final isAvailable = book.availability == BookAvailability.available;
    final statusText = _getStatusText(book.availability);

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        borderRadius: BorderRadius.circular(17),
        onTap: () => _openBookDetails(book),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: AppColors.beige),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withOpacity(0.06),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(11),
                  child: SizedBox(
                    width: double.infinity,
                    child: book.cover.trim().isEmpty
                        ? _buildPlaceholder()
                        : Image.network(
                            book.cover,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return _buildPlaceholder();
                            },
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isAvailable
                      ? const Color(0xFFE9EFE3)
                      : const Color(0xFFF2E5DC),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  statusText,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: isAvailable
                        ? const Color(0xFF55704A)
                        : AppColors.secondary,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                book.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                book.author,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 10, color: AppColors.greyText),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 35,
                child: ElevatedButton(
                  onPressed: () => _openBookDetails(book),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.secondary,
                    foregroundColor: AppColors.white,
                    padding: EdgeInsets.zero,
                    elevation: 0,
                    textStyle: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(_t('View Details', 'عرض التفاصيل')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMessage(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 30),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.greyText, fontSize: 14),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Book>>(
      future: _booksFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 35),
            child: Center(
              child: CircularProgressIndicator(color: AppColors.secondary),
            ),
          );
        }

        if (snapshot.hasError) {
          return Column(
            children: [
              _buildMessage(
                _t(
                  'Could not load books. Please try again.',
                  'تعذر تحميل الكتب. حاول مرة أخرى.',
                ),
              ),
              TextButton(
                onPressed: _retryLoading,
                child: Text(
                  _t('Retry', 'إعادة المحاولة'),
                  style: const TextStyle(color: AppColors.secondary),
                ),
              ),
            ],
          );
        }

        final books = snapshot.data ?? [];

        if (books.isEmpty) {
          return _buildMessage(
            _t(
              'No books match your search or filters.',
              'لا توجد كتب تطابق البحث أو عوامل التصفية.',
            ),
          );
        }

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: books.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 14,
            mainAxisSpacing: 16,
            childAspectRatio: 0.52,
          ),
          itemBuilder: (context, index) {
            return _buildBookCard(books[index]);
          },
        );
      },
    );
  }
}
