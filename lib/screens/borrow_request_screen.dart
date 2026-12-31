import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:library_app/repositories/api_auth_repository.dart';

import '../models/order_cart.dart';
import '../providers/locale_provider.dart';
import '../repositories/orders_repository.dart';
import '../theme/app_colors.dart';

class BorrowRequestScreen extends StatefulWidget {
  final int? maximumBorrowingDays;
  final VoidCallback? onBackToLibrary;
  final OrdersRepository ordersRepository;
  final LocaleProvider localeProvider;

  const BorrowRequestScreen({
    super.key,
    required this.ordersRepository,
    required this.localeProvider,
    this.maximumBorrowingDays,
    this.onBackToLibrary,
  });

  @override
  State<BorrowRequestScreen> createState() => _BorrowRequestScreenState();
}

class _BorrowRequestScreenState extends State<BorrowRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _locationController =
  TextEditingController(text: ApiAuthRepository.address);

  final Map<String, int> _rentalDays = {};
  bool _isSubmitting = false;

  bool get isArabic => widget.localeProvider.isArabic;

  String _t(String en, String ar) => isArabic ? ar : en;

  List<Map<String, String>> get books => OrderCart.books;

  int? get maximumBorrowingDays {
    final days = widget.maximumBorrowingDays;
    return days != null && days > 0 ? days : null;
  }

  String _bookKey(Map<String, String> book) {
    final id = book['id']?.trim();
    if (id != null && id.isNotEmpty) return 'id:$id';

    final title = book['title']?.trim().toLowerCase() ?? '';
    final author = book['author']?.trim().toLowerCase() ?? '';
    return 'book:$title|$author';
  }

  @override
  void dispose() {
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _removeBook(int index) async {
    if (index < 0 || index >= books.length) return;

    final removedBook = books[index];
    await OrderCart.removeBook(index);

    if (!mounted) return;

    setState(() {
      _rentalDays.remove(_bookKey(removedBook));
    });
  }

  Future<void> _submitRequest() async {
    if (_isSubmitting) return;

    if (books.isEmpty) {
      _showMessage(
        _t(
          'Please add at least one book to your order.',
          'يرجى إضافة كتاب واحد على الأقل إلى طلبك.',
        ),
      );
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    final requestItems = <BorrowRequestItem>[];

    for (final book in books) {
      final bookId = book['id']?.trim();

      if (bookId == null || bookId.isEmpty) {
        _showMessage(
          _t(
            'A selected book is missing its server ID: ${book['title']}.',
            'الكتاب المحدد لا يحتوي على معرّف الخادم: ${book['title']}.',
          ),
        );
        return;
      }

      final days = _rentalDays[_bookKey(book)];

      if (days == null || days <= 0) {
        _showMessage(
          _t(
            'Please enter the borrowing duration for ${book['title']}.',
            'يرجى إدخال مدة استعارة الكتاب ${book['title']}.',
          ),
        );
        return;
      }

      if (maximumBorrowingDays != null && days > maximumBorrowingDays!) {
        _showMessage(
          _t(
            'Borrowing duration for ${book['title']} cannot exceed $maximumBorrowingDays days.',
            'مدة استعارة الكتاب ${book['title']} لا يمكن أن تتجاوز $maximumBorrowingDays يوماً.',
          ),
        );
        return;
      }

      requestItems.add(
        BorrowRequestItem(
          bookId: bookId,
          rentalDays: days,
          title: book['title'] ?? 'Unknown Book',
          author: book['author'] ?? 'Unknown Author',
          cover: book['cover'] ?? '',
          price: double.tryParse(book['price'] ?? '') ?? 0,
        ),
      );
    }

    setState(() => _isSubmitting = true);

    try {
      final order = await widget.ordersRepository.createOrder(
        pickupLocation: _locationController.text.trim(),
        items: requestItems,
      );

      if (!mounted) return;

      await OrderCart.clear();

      if (!mounted) return;

      setState(() {
        _rentalDays.clear();
        _locationController.clear();
        _isSubmitting = false;
      });

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: AppColors.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: Text(
              _t('Request Submitted', 'تم إرسال الطلب'),
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            content: Text(
              _t(
                'Your borrow request was successfully submitted.\n\n'
                    'Order number: ${order.id}\n\n'
                    'You can follow its status from My Loans.',
                'تم إرسال طلب الاستعارة بنجاح.\n\n'
                    'رقم الطلب: ${order.id}\n\n'
                    'يمكنك متابعة حالة الطلب من قسم إعاراتي.',
              ),
              style: const TextStyle(color: AppColors.greyText, height: 1.6),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                  widget.onBackToLibrary?.call();
                },
                child: Text(
                  _t('OK', 'حسناً'),
                  style: const TextStyle(
                    color: AppColors.secondary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          );
        },
      );
    } catch (error, stackTrace) {
      debugPrint('Borrow request submission failed: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      setState(() => _isSubmitting = false);

      final errorMessage = error is DioException
          ? (error.response?.data is Map
          ? error.response!.data['message'].toString()
          : _t('Cannot reach the server', 'ما قدرنا نوصل للسيرفر'))
          : error is FormatException
          ? error.message
          : error is StateError
          ? error.message
          : error is ArgumentError
          ? error.message?.toString() ??
                _t('Invalid request information.', 'معلومات الطلب غير صالحة.')
          : error.toString();

      _showMessage(
        '${_t('Could not submit:', 'تعذر إرسال الطلب:')} $errorMessage',
      );
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 5)),
    );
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
          _t('Borrow Request', 'طلب استعارة'),
          style: const TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: books.isEmpty
          ? _buildEmptyState()
          : Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionTitle(_t('Selected Books', 'الكتب المختارة')),
                    const SizedBox(height: 12),
                    ...List.generate(
                      books.length,
                      (index) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _buildBookCard(books[index], index),
                      ),
                    ),
                    const SizedBox(height: 20),
                    _buildSectionTitle(
                      _t('Pickup Information', 'معلومات الاستلام'),
                    ),
                    const SizedBox(height: 12),
                    _buildLabel(_t('Pickup Address', 'عنوان الاستلام')),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _locationController,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 14,
                      ),
                      decoration: _inputDecoration(
                        _t('Enter your pickup address', 'أدخل عنوان الاستلام'),
                        Icons.location_on_outlined,
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return _t(
                            'This field is required',
                            'هذا الحقل مطلوب',
                          );
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    Text(
                      maximumBorrowingDays != null
                          ? _t(
                              'Maximum borrowing duration: $maximumBorrowingDays days per book.',
                              'الحد الأقصى لمدة الاستعارة: $maximumBorrowingDays يوماً لكل كتاب.',
                            )
                          : _t(
                              'Enter the borrowing duration in days for each book.',
                              'أدخل مدة الاستعارة بالأيام لكل كتاب.',
                            ),
                      style: const TextStyle(
                        color: AppColors.greyText,
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 15),
                    _buildInfoNote(),
                    const SizedBox(height: 28),
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        onPressed: _isSubmitting ? null : _submitRequest,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.secondary,
                          foregroundColor: AppColors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.white,
                                ),
                              )
                            : Text(
                                _t(
                                  'Submit Borrow Request',
                                  'إرسال طلب الاستعارة',
                                ),
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.shopping_bag_outlined,
              size: 75,
              color: AppColors.lightBrown,
            ),
            const SizedBox(height: 18),
            Text(
              _t('Your order is empty', 'طلبك فارغ'),
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _t(
                'Add some books before creating a borrow request.',
                'أضف بعض الكتب قبل إنشاء طلب استعارة.',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.greyText, height: 1.5),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => widget.onBackToLibrary?.call(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.secondary,
                foregroundColor: Colors.white,
              ),
              child: Text(_t('Back to Library', 'العودة إلى المكتبة')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBookCard(Map<String, String> book, int index) {
    final title = book['title'] ?? 'Unknown Book';
    final author = book['author'] ?? 'Unknown Author';
    final cover = book['cover'] ?? '';
    final key = _bookKey(book);

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.beige),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 75,
                  height: 100,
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
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      author,
                      style: const TextStyle(
                        color: AppColors.greyText,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => _removeBook(index),
                tooltip: _t('Remove book', 'حذف الكتاب'),
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.secondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Align(
            alignment: isArabic ? Alignment.centerRight : Alignment.centerLeft,
            child: _buildLabel(
              _t('Borrowing Duration (days)', 'مدة الاستعارة (بالأيام)'),
            ),
          ),
          const SizedBox(height: 8),
          TextFormField(
            key: ValueKey('rental-days-$key'),
            initialValue: _rentalDays[key]?.toString() ?? '',
            keyboardType: TextInputType.number,
            style: const TextStyle(color: AppColors.primary, fontSize: 14),
            decoration: _inputDecoration(
              _t('Enter number of days', 'أدخل عدد الأيام'),
              Icons.calendar_month_outlined,
            ),
            onChanged: (value) {
              final days = int.tryParse(value.trim());
              if (days == null) {
                _rentalDays.remove(key);
              } else {
                _rentalDays[key] = days;
              }
            },
            validator: (value) {
              final days = int.tryParse(value?.trim() ?? '');

              if (days == null || days <= 0) {
                return _t(
                  'Enter a valid number of days',
                  'أدخل عدد أيام صالحاً',
                );
              }

              if (maximumBorrowingDays != null &&
                  days > maximumBorrowingDays!) {
                return _t(
                  'Maximum is $maximumBorrowingDays days',
                  'الحد الأقصى هو $maximumBorrowingDays يوماً',
                );
              }

              return null;
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCoverPlaceholder() {
    return Container(
      color: AppColors.beige,
      child: const Icon(
        Icons.menu_book_rounded,
        color: AppColors.primary,
        size: 35,
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: AppColors.primary,
        fontSize: 18,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.primary,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  InputDecoration _inputDecoration(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AppColors.greyText, fontSize: 13),
      prefixIcon: Icon(icon, color: AppColors.lightBrown, size: 21),
      filled: true,
      fillColor: AppColors.card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: AppColors.divider),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: AppColors.divider),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.secondary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.secondary),
      ),
    );
  }

  Widget _buildInfoNote() {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.secondary.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: AppColors.secondary, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _t(
                'Your request will be reviewed by the administration within 24 hours. After payment is enabled, you will have 12 hours to complete the payment.',
                'ستتم مراجعة طلبك من قبل الإدارة خلال 24 ساعة. بعد إتاحة الدفع، سيكون لديك 12 ساعة لإتمام عملية الدفع.',
              ),
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
