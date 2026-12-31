import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/borrow_order.dart';
import '../providers/locale_provider.dart';
import '../repositories/payment_repository.dart';
import '../theme/app_colors.dart';

class PaymentScreen extends StatefulWidget {
  final BorrowOrder order;
  final PaymentRepository paymentRepository;
  final LocaleProvider localeProvider;

  const PaymentScreen({
    super.key,
    required this.order,
    required this.paymentRepository,
    required this.localeProvider,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final ImagePicker _picker = ImagePicker();

  final TextEditingController _bankController = TextEditingController();
  final TextEditingController _accountHolderController =
      TextEditingController();
  final TextEditingController _recipientController = TextEditingController();

  static const int maxReceiptSize = 5 * 1024 * 1024;
  static const Set<String> allowedExtensions = {'jpg', 'jpeg', 'png', 'webp'};

  BorrowOrder? _paymentOrder;
  File? _receiptImage;

  Timer? _countdownTimer;
  int? _remainingSeconds;

  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _isExpiring = false;

  String? _loadError;

  bool get isArabic => widget.localeProvider.isArabic;

  String _t(String en, String ar) => isArabic ? ar : en;

  @override
  void initState() {
    super.initState();
    _loadPaymentOrder();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _bankController.dispose();
    _accountHolderController.dispose();
    _recipientController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  String _formatCountdown(int seconds) {
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    final remaining = seconds % 60;

    return '${hours.toString().padLeft(2, '0')}:'
        '${minutes.toString().padLeft(2, '0')}:'
        '${remaining.toString().padLeft(2, '0')}';
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.lightBrown),
    );
  }

  Future<void> _loadPaymentOrder() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    _countdownTimer?.cancel();

    try {
      final order = await widget.paymentRepository.fetchPaymentOrder(
        widget.order.id,
      );

      if (!mounted) return;

      setState(() {
        _paymentOrder = order;
        _remainingSeconds = order.remainingPaymentSeconds;
        _isLoading = false;
      });

      _startCountdown();
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _loadError = _t(
          'Unable to load the latest payment information.',
          'تعذّر تحميل أحدث معلومات الدفع.',
        );
        _isLoading = false;
      });

      debugPrint('Loading payment order failed: $error');
    }
  }

  void _startCountdown() {
    _countdownTimer?.cancel();

    final order = _paymentOrder;

    if (order == null ||
        order.paymentStatus != BorrowPaymentStatus.pending ||
        order.paymentExpired ||
        _remainingSeconds == null) {
      return;
    }

    if (_remainingSeconds! <= 0) {
      _expirePayment();
      return;
    }

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (_remainingSeconds == null || _remainingSeconds! <= 1) {
        timer.cancel();
        _expirePayment();
        return;
      }

      setState(() {
        _remainingSeconds = _remainingSeconds! - 1;
      });
    });
  }

  Future<void> _expirePayment() async {
    final order = _paymentOrder;

    if (order == null ||
        _isExpiring ||
        order.paymentStatus != BorrowPaymentStatus.pending ||
        order.paymentExpired) {
      return;
    }

    _isExpiring = true;
    _countdownTimer?.cancel();

    if (mounted) {
      setState(() {
        _remainingSeconds = 0;
      });
    }

    try {
      final expiredOrder = await widget.paymentRepository.expirePayment(
        order.id,
      );

      if (!mounted) return;

      setState(() {
        _paymentOrder = expiredOrder;
        _remainingSeconds = 0;
      });
    } catch (error) {
      debugPrint('Payment expiration failed: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isExpiring = false;
        });
      }
    }
  }

  bool get _isExpired {
    final order = _paymentOrder;

    return order == null ||
        order.paymentExpired ||
        order.paymentStatus == BorrowPaymentStatus.expired ||
        (_remainingSeconds != null && _remainingSeconds! <= 0);
  }

  bool get _canSubmit {
    final order = _paymentOrder;

    return order != null &&
        !_isLoading &&
        !_isSubmitting &&
        !_isExpiring &&
        order.approvalStatus == BorrowApprovalStatus.approved &&
        order.paymentStatus == BorrowPaymentStatus.pending &&
        !_isExpired &&
        _remainingSeconds != null &&
        _remainingSeconds! > 0 &&
        order.approvedItems.isNotEmpty;
  }

  String _paymentStatusText(BorrowOrder order) {
    switch (order.paymentStatus) {
      case BorrowPaymentStatus.pending:
        return _t('Awaiting Payment', 'بانتظار الدفع');
      case BorrowPaymentStatus.receiptUploaded:
        return _t(
          'Receipt Uploaded - Awaiting Verification',
          'تم رفع الإيصال - بانتظار التحقق',
        );
      case BorrowPaymentStatus.paid:
        return _t('Paid', 'مدفوع');
      case BorrowPaymentStatus.expired:
        return _t('Payment Expired', 'انتهت مهلة الدفع');
    }
  }

  Future<void> _pickReceipt() async {
    if (!_canSubmit) return;

    try {
      final image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (!mounted || image == null) return;

      final extension = image.path.split('.').last.toLowerCase();

      if (!allowedExtensions.contains(extension)) {
        _showMessage(
          _t(
            'Only JPG, JPEG, PNG and WEBP images are allowed.',
            'يُسمح فقط بصور JPG وJPEG وPNG وWEBP.',
          ),
        );
        return;
      }

      final file = File(image.path);

      if (!await file.exists()) {
        _showMessage(
          _t(
            'The selected image could not be found.',
            'تعذّر العثور على الصورة المحددة.',
          ),
        );
        return;
      }

      final fileSize = await file.length();

      if (fileSize > maxReceiptSize) {
        _showMessage(
          _t(
            'Receipt image must not exceed 5 MB.',
            'يجب ألا يتجاوز حجم صورة الإيصال 5 ميغابايت.',
          ),
        );
        return;
      }

      if (!mounted) return;

      setState(() {
        _receiptImage = file;
      });
    } catch (error) {
      _showMessage(
        _t('Unable to select the receipt image.', 'تعذّر اختيار صورة الإيصال.'),
      );
      debugPrint('Receipt selection failed: $error');
    }
  }

  Future<void> _submitPayment() async {
    if (!_canSubmit || _isSubmitting) return;

    if (!_formKey.currentState!.validate()) return;

    if (_receiptImage == null) {
      _showMessage(
        _t('Please upload your transfer receipt.', 'يرجى رفع إيصال التحويل.'),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final updatedOrder = await widget.paymentRepository.submitPayment(
        orderId: _paymentOrder!.id,
        bankName: _bankController.text.trim(),
        accountHolderName: _accountHolderController.text.trim(),
        recipientName: _recipientController.text.trim(),
        receiptImagePath: _receiptImage!.path,
      );

      if (!mounted) return;

      _countdownTimer?.cancel();

      setState(() {
        _paymentOrder = updatedOrder;
      });

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: AppColors.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Row(
              children: [
                const Icon(
                  Icons.check_circle_outline,
                  color: AppColors.secondary,
                  size: 25,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    _t('Receipt Uploaded', 'تم رفع الإيصال'),
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
              ],
            ),
            content: Text(
              _t(
                'Your receipt was uploaded successfully. '
                    'The payment is now awaiting verification by the library.',
                'تم رفع الإيصال بنجاح. '
                    'الدفع الآن بانتظار التحقق من إدارة المكتبة.',
              ),
              style: const TextStyle(
                color: AppColors.greyText,
                height: 1.6,
                fontSize: 13,
              ),
            ),
            actions: [
              ElevatedButton(
                onPressed: () => Navigator.pop(dialogContext),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.secondary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
                child: Text(_t('OK', 'حسناً')),
              ),
            ],
          );
        },
      );

      if (!mounted) return;

      Navigator.pop(context, updatedOrder);
    } catch (error) {
      if (!mounted) return;

      debugPrint('Payment submission failed: $error');
      _showMessage(
        _t('Payment submission failed: $error', 'فشل إرسال الدفع: $error'),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  Widget _buildSectionTitle(String title, {IconData? icon}) {
    return Row(
      children: [
        if (icon != null) ...[
          Icon(icon, color: AppColors.secondary, size: 21),
          const SizedBox(width: 9),
        ],
        Text(
          title,
          style: const TextStyle(
            color: AppColors.primary,
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildTextField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required IconData icon,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextFormField(
        controller: controller,
        enabled: _canSubmit,
        textCapitalization: TextCapitalization.words,
        style: const TextStyle(color: AppColors.primary, fontSize: 13),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: Icon(icon, color: AppColors.lightBrown, size: 20),
          labelStyle: const TextStyle(
            color: AppColors.lightBrown,
            fontSize: 13,
          ),
          hintStyle: const TextStyle(color: AppColors.greyText, fontSize: 12),
          filled: true,
          fillColor: AppColors.card,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 16,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: AppColors.beige),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: AppColors.beige),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(
              color: AppColors.secondary,
              width: 1.5,
            ),
          ),
        ),
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return _t('This field is required', 'هذا الحقل مطلوب');
          }
          return null;
        },
      ),
    );
  }

  Widget _buildOrderSummary() {
    final order = _paymentOrder!;
    final approvedItems = order.approvedItems;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.beige),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _t('Order #${order.id}', 'الطلب رقم ${order.id}'),
            style: const TextStyle(
              color: AppColors.secondary,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (order.actualPickupDate != null) ...[
            const SizedBox(height: 9),
            Text(
              '${_t('Pickup Date', 'تاريخ الاستلام')}: '
              '${_formatDate(order.actualPickupDate!)}',
              style: const TextStyle(color: AppColors.greyText, fontSize: 12),
            ),
          ],
          if (order.dueReturnDate != null) ...[
            const SizedBox(height: 5),
            Text(
              '${_t('Due Return Date', 'موعد إرجاع الكتب')}: '
              '${_formatDate(order.dueReturnDate!)}',
              style: const TextStyle(color: AppColors.greyText, fontSize: 12),
            ),
          ],
          const SizedBox(height: 15),
          const Divider(color: AppColors.divider),
          const SizedBox(height: 7),
          if (approvedItems.isEmpty)
            Text(
              _t(
                'No approved books are available for payment.',
                'لا توجد كتب موافق عليها متاحة للدفع.',
              ),
              style: const TextStyle(color: AppColors.greyText, fontSize: 12),
            ),
          ...approvedItems.map(
            (item) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.beige.withOpacity(0.55),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(
                      Icons.menu_book_rounded,
                      color: AppColors.lightBrown,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          item.author,
                          style: const TextStyle(
                            color: AppColors.greyText,
                            fontSize: 11,
                          ),
                        ),
                        if (item.dueReturnDate != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            '${_t('Due Return Date', 'موعد الإرجاع')}: '
                            '${_formatDate(item.dueReturnDate!)}',
                            style: const TextStyle(
                              color: AppColors.lightBrown,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${item.price.toStringAsFixed(0)} ل.س',
                    style: const TextStyle(
                      color: AppColors.secondary,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(color: AppColors.divider),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _t('Total Amount', 'المبلغ الإجمالي'),
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '${order.paymentAmount.toStringAsFixed(0)} ل.س',
                style: const TextStyle(
                  color: AppColors.secondary,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCountdown() {
    final order = _paymentOrder!;

    if (order.paymentStatus == BorrowPaymentStatus.receiptUploaded) {
      return _buildNotice(
        _t(
          'Your receipt has been uploaded. Please wait for the library '
              'administration to verify your payment.',
          'تم رفع الإيصال. يرجى انتظار تحقق إدارة المكتبة من الدفع.',
        ),
        Icons.hourglass_top_rounded,
      );
    }

    if (order.paymentStatus == BorrowPaymentStatus.paid) {
      return _buildNotice(
        _t('Your payment has been confirmed.', 'تم تأكيد عملية الدفع.'),
        Icons.check_circle_outline,
      );
    }

    if (_isExpired) {
      return _buildNotice(
        _t(
          'The payment period has expired. Receipt upload is no longer available.',
          'انتهت مهلة الدفع. لم يعد رفع الإيصال متاحاً.',
        ),
        Icons.timer_off_outlined,
      );
    }

    if (_remainingSeconds == null) {
      return _buildNotice(
        _t(
          'The payment countdown is not available yet. '
              'Please refresh the payment information.',
          'العد التنازلي للدفع غير متاح حالياً. '
              'يرجى تحديث معلومات الدفع.',
        ),
        Icons.info_outline,
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.beige),
      ),
      child: Column(
        children: [
          Text(
            _t('Time Remaining for Payment', 'الوقت المتبقي للدفع'),
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _formatCountdown(_remainingSeconds!),
            style: const TextStyle(
              color: AppColors.secondary,
              fontSize: 27,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            _t(
              'Please upload your receipt before the deadline.',
              'يرجى رفع الإيصال قبل انتهاء المهلة.',
            ),
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.greyText, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _buildNotice(String message, IconData icon) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.beige.withOpacity(0.45),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppColors.beige),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.secondary, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 12,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLibraryBankInfo() {
    final bankInfo = _paymentOrder!.libraryBankInfo;

    if (bankInfo == null || bankInfo.isEmpty) {
      return _buildNotice(
        _t(
          'Library bank account details have not been provided yet. '
              'Please contact the library administration before transferring.',
          'لم يتم توفير معلومات الحساب البنكي للمكتبة بعد. '
              'يرجى التواصل مع إدارة المكتبة قبل إجراء التحويل.',
        ),
        Icons.account_balance_outlined,
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.beige),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: bankInfo.entries.map((entry) {
          final label = entry.key
              .replaceAll('_', ' ')
              .split(' ')
              .map(
                (word) => word.isEmpty
                    ? word
                    : '${word[0].toUpperCase()}${word.substring(1)}',
              )
              .join(' ');

          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 115,
                  child: Text(
                    _bankInfoLabel(label),
                    style: const TextStyle(
                      color: AppColors.greyText,
                      fontSize: 12,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    entry.value?.toString() ?? '',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  String _bankInfoLabel(String label) {
    if (!isArabic) return label;

    const translations = {
      'Bank Name': 'اسم البنك',
      'Account Name': 'اسم الحساب',
      'Account Number': 'رقم الحساب',
      'Account Holder': 'صاحب الحساب',
      'IBAN': 'رقم الآيبان',
      'Branch': 'الفرع',
      'Swift Code': 'رمز سويفت',
      'Bank Address': 'عنوان البنك',
      'Recipient Name': 'اسم المستلم',
    };

    return translations[label] ?? label;
  }

  Widget _buildReceiptArea() {
    return InkWell(
      onTap: _canSubmit ? _pickReceipt : null,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _receiptImage == null
                ? AppColors.beige
                : AppColors.secondary,
            width: 1.4,
          ),
        ),
        child: _receiptImage == null
            ? Column(
                children: [
                  const Icon(
                    Icons.cloud_upload_outlined,
                    size: 43,
                    color: AppColors.secondary,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _t('Upload Transfer Receipt', 'رفع إيصال التحويل'),
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    _t(
                      'JPG, JPEG, PNG or WEBP - Maximum 5 MB',
                      'JPG أو JPEG أو PNG أو WEBP - الحد الأقصى 5 ميغابايت',
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.greyText,
                      fontSize: 11,
                    ),
                  ),
                ],
              )
            : Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(
                      _receiptImage!,
                      height: 190,
                      width: double.infinity,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.check_circle,
                        color: AppColors.secondary,
                        size: 18,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        _t('Receipt Selected', 'تم اختيار الإيصال'),
                        style: const TextStyle(
                          color: AppColors.secondary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  TextButton.icon(
                    onPressed: _canSubmit ? _pickReceipt : null,
                    icon: const Icon(Icons.refresh),
                    label: Text(_t('Change Image', 'تغيير الصورة')),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.secondary,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildInfoBox() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.beige.withOpacity(0.45),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppColors.beige),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: AppColors.secondary, size: 21),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _t(
                'Enter the transfer details accurately and upload a clear '
                    'receipt. Payment confirmation is handled by the library '
                    'administration.',
                'أدخل معلومات التحويل بدقة وارفع إيصالاً واضحاً. '
                    'تأكيد الدفع يتم من خلال إدارة المكتبة.',
              ),
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 12,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentForm() {
    final order = _paymentOrder!;

    if (order.approvalStatus != BorrowApprovalStatus.approved) {
      return _buildNotice(
        _t(
          'This order has not been approved for payment yet.',
          'لم تتم الموافقة على هذا الطلب للدفع بعد.',
        ),
        Icons.hourglass_empty,
      );
    }

    if (order.approvedItems.isEmpty) {
      return _buildNotice(
        _t(
          'There are no approved books available for payment.',
          'لا توجد كتب موافق عليها متاحة للدفع.',
        ),
        Icons.info_outline,
      );
    }

    if (order.paymentStatus != BorrowPaymentStatus.pending) {
      return _buildNotice(_paymentStatusText(order), Icons.info_outline);
    }

    if (_isExpired) {
      return _buildCountdown();
    }

    if (_remainingSeconds == null) {
      return _buildCountdown();
    }

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle(
            _t('Your Transfer Information', 'معلومات التحويل الخاصة بك'),
            icon: Icons.edit_note_rounded,
          ),
          const SizedBox(height: 13),
          _buildTextField(
            label: _t('Your Bank Name', 'اسم البنك'),
            hint: _t(
              'Enter the bank you transferred from',
              'أدخل اسم البنك الذي أجريت التحويل منه',
            ),
            controller: _bankController,
            icon: Icons.account_balance_outlined,
          ),
          _buildTextField(
            label: _t('Account Holder Name', 'اسم صاحب الحساب'),
            hint: _t('Enter your full name', 'أدخل اسمك الكامل'),
            controller: _accountHolderController,
            icon: Icons.person_outline,
          ),
          _buildTextField(
            label: _t('Recipient Name', 'اسم المستلم'),
            hint: _t(
              'Enter the transfer recipient name',
              'أدخل اسم الشخص المستلم للتحويل',
            ),
            controller: _recipientController,
            icon: Icons.person_pin_outlined,
          ),
          const SizedBox(height: 8),
          _buildSectionTitle(
            _t('Transfer Receipt', 'إيصال التحويل'),
            icon: Icons.cloud_upload_outlined,
          ),
          const SizedBox(height: 13),
          _buildReceiptArea(),
          const SizedBox(height: 17),
          _buildInfoBox(),
          const SizedBox(height: 28),
          SizedBox(
            width: double.infinity,
            height: 55,
            child: ElevatedButton(
              onPressed: _canSubmit ? _submitPayment : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.secondary,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.greyText,
                elevation: 2,
                shadowColor: AppColors.secondary.withOpacity(0.2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      width: 23,
                      height: 23,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.send_rounded, size: 18),
                        const SizedBox(width: 9),
                        Text(
                          _t('Submit Payment', 'إرسال الدفع'),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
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
          _t('Payment', 'الدفع'),
          style: const TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.bold,
            fontSize: 19,
          ),
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.secondary),
            )
          : _loadError != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: AppColors.secondary,
                      size: 40,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _loadError!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.primary),
                    ),
                    const SizedBox(height: 15),
                    ElevatedButton(
                      onPressed: _loadPaymentOrder,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.secondary,
                        foregroundColor: Colors.white,
                      ),
                      child: Text(_t('Try Again', 'إعادة المحاولة')),
                    ),
                  ],
                ),
              ),
            )
          : _paymentOrder == null
          ? const SizedBox.shrink()
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionTitle(
                    _t('Payment Summary', 'ملخص الدفع'),
                    icon: Icons.receipt_long_outlined,
                  ),
                  const SizedBox(height: 13),
                  _buildOrderSummary(),
                  const SizedBox(height: 20),
                  _buildCountdown(),
                  const SizedBox(height: 25),
                  _buildSectionTitle(
                    _t('Library Bank Account', 'الحساب البنكي للمكتبة'),
                    icon: Icons.account_balance_outlined,
                  ),
                  const SizedBox(height: 13),
                  _buildLibraryBankInfo(),
                  const SizedBox(height: 25),
                  _buildPaymentForm(),
                ],
              ),
            ),
    );
  }
}
