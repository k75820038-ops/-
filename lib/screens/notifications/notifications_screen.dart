
import 'package:flutter/material.dart';
import 'package:library_app/widgets/library_background.dart';

import '../../../providers/locale_provider.dart';
import '../../../providers/notification_provider.dart';
import '../../../models/app_notification.dart';
import '../../../theme/app_colors.dart';

class NotificationsScreen extends StatelessWidget {
  final LocaleProvider localeProvider;
  final NotificationProvider notificationProvider;

  const NotificationsScreen({
    super.key,
    required this.localeProvider,
    required this.notificationProvider,
  });

  bool get isArabic => localeProvider.isArabic;

  String _t(String en, String ar) => isArabic ? ar : en;

  IconData _getIcon(String type) {
    switch (type) {
      case 'borrow':
        return Icons.menu_book_rounded;
      case 'payment':
        return Icons.payment_rounded;
      case 'account':
        return Icons.person_rounded;
      default:
        return Icons.notifications_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return LibraryBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          title: Text(
            _t('Notifications', 'الإشعارات'),
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: AppColors.primary,
            ),
            onPressed: () => Navigator.pop(context),
          ),
          actions: [
            IconButton(
              tooltip: _t('Clear all', 'مسح الكل'),
              icon: const Icon(
                Icons.delete_sweep_rounded,
                color: AppColors.primary,
              ),
              onPressed: () async {
                if (notificationProvider.notifications.isEmpty) return;

                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    backgroundColor: AppColors.card,
                    title: Text(_t('Clear all?', 'مسح جميع الإشعارات؟')),
                    content: Text(
                      _t(
                        'This action cannot be undone.',
                        'لا يمكن التراجع عن هذا الإجراء.',
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: Text(_t('Cancel', 'إلغاء')),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: Text(
                          _t('Delete', 'مسح'),
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
                    ],
                  ),
                );

                if (confirm == true) {
                  await notificationProvider.clearAll();
                }
              },
            ),
          ],
        ),
        body: ListenableBuilder(
          listenable: notificationProvider,
          builder: (context, child) {
            final notifications = notificationProvider.notifications;

            if (notifications.isEmpty) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.notifications_off_outlined,
                      size: 65,
                      color: AppColors.greyText.withOpacity(0.6),
                    ),
                    const SizedBox(height: 15),
                    Text(
                      _t('No notifications yet', 'لا توجد إشعارات حالياً'),
                      style: const TextStyle(
                        color: AppColors.greyText,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              );
            }

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 8,
                  ),
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      onPressed: notificationProvider.markAllAsRead,
                      child: Text(
                        _t('Mark all as read', 'تحديد الكل كمقروء'),
                        style: const TextStyle(
                          color: AppColors.secondary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    itemCount: notifications.length,
                    itemBuilder: (context, index) {
                      final item = notifications[index];

                      return _notificationCard(
                        context,
                        item,
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _notificationCard(
      BuildContext context,
      AppNotification item,
      ) {
    return Dismissible(
      key: ValueKey(item.id),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.only(right: 20),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(
          color: Colors.red.shade400,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) {
        notificationProvider.deleteNotification(item.id);
      },
      child: GestureDetector(
        onTap: () {
          notificationProvider.markAsRead(item.id);
        },
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: item.isRead
                ? AppColors.card.withOpacity(0.85)
                : AppColors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: item.isRead
                  ? AppColors.beige
                  : AppColors.secondary.withOpacity(0.45),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  color: AppColors.beige,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  _getIcon(item.type),
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      item.body,
                      style: const TextStyle(
                        color: AppColors.greyText,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      _formatDate(item.createdAt),
                      style: const TextStyle(
                        color: AppColors.greyText,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              if (!item.isRead)
                Container(
                  width: 9,
                  height: 9,
                  decoration: const BoxDecoration(
                    color: AppColors.secondary,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final difference = DateTime.now().difference(date);

    if (difference.inMinutes < 1) {
      return _t('Just now', 'الآن');
    }
    if (difference.inHours < 1) {
      return isArabic
          ? 'منذ ${difference.inMinutes} دقيقة'
          : '${difference.inMinutes} minutes ago';
    }
    if (difference.inDays < 1) {
      return isArabic
          ? 'منذ ${difference.inHours} ساعة'
          : '${difference.inHours} hours ago';
    }

    return '${date.day}/${date.month}/${date.year}';
  }
}
