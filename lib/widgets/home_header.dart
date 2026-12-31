import 'package:flutter/material.dart';
import '../providers/notification_provider.dart';
import '../screens/notifications/notifications_screen.dart';
import '../providers/locale_provider.dart';
import '../theme/app_colors.dart';

class HomeHeader extends StatelessWidget {
  final LocaleProvider localeProvider;
  final NotificationProvider notificationProvider;
  const HomeHeader({super.key, required this.localeProvider, required this.notificationProvider,});

  bool get isArabic => localeProvider.isArabic;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(15),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withOpacity(0.16),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Icon(
            Icons.menu_book_rounded,
            color: AppColors.white,
            size: 26,
          ),
        ),

        const SizedBox(width: 12),

        Expanded(
          child: Text(
            isArabic ? 'مكتبة الكتب' : 'Book Library',
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
              letterSpacing: -0.4,
            ),
          ),
        ),

        ListenableBuilder(
          listenable: notificationProvider,
          builder: (context, child) {
            final count = notificationProvider.unreadCount;

            return Stack(
              clipBehavior: Clip.none,
              children: [
                _HeaderAction(
                  icon: Icons.notifications_none_rounded,
                  onPressed: () {
                    notificationProvider.initialize();
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => NotificationsScreen(
                          localeProvider: localeProvider,
                          notificationProvider: notificationProvider,
                        ),
                      ),
                    );
                  },
                ),
                if (count > 0)
                  Positioned(
                    top: -3,
                    right: -3,
                    child: Container(
                      width: 11,
                      height: 11,
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(width: 9),

        _HeaderAction(icon: Icons.person_outline_rounded, onPressed: () {}),
      ],
    );
  }
}

class _HeaderAction extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;

  const _HeaderAction({required this.icon, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 41,
      height: 41,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.beige, width: 1),
      ),
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(icon, size: 21),
        color: AppColors.primary,
        padding: EdgeInsets.zero,
      ),
    );
  }
}
