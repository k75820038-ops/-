import 'package:flutter/material.dart';

import '../providers/locale_provider.dart';
import '../providers/notification_provider.dart';
import '../screens/notifications/notifications_screen.dart';

class NotificationBell extends StatefulWidget {
  const NotificationBell({
    super.key,
    required this.localeProvider,
    required this.notificationProvider,
  });

  final LocaleProvider localeProvider;
  final NotificationProvider notificationProvider;

  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell> {
  @override
  void initState() {
    super.initState();
    widget.notificationProvider.initialize();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.notificationProvider,
      builder: (context, _) {
        final count = widget.notificationProvider.unreadCount;

        return IconButton(
          icon: Badge(
            isLabelVisible: count > 0,
            label: Text('$count'),
            child: const Icon(Icons.notifications_none),
          ),
          onPressed: () {
            widget.notificationProvider.initialize();
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => NotificationsScreen(
                  localeProvider: widget.localeProvider,
                  notificationProvider: widget.notificationProvider,
                ),
              ),
            );
          },
        );
      },
    );
  }
}