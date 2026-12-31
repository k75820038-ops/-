import 'package:flutter/material.dart';

import '../models/app_notification.dart';
import '../services/api_client.dart';

class NotificationProvider extends ChangeNotifier {
  final _api = ApiClient.instance;
  List<AppNotification> _notifications = [];

  List<AppNotification> get notifications => List.unmodifiable(_notifications);

  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  Future<void> initialize() async {
    try {
      final response = await _api.get('/home/notifications?per_page=50');

      _notifications = [
        for (final n in response.data['data']['data'] as List)
          AppNotification(
            id: '${n['id']}',
            title: 'إشعار من المكتبة',
            body: '${n['data']['message'] ?? ''}',
            type: '${n['data']['kind'] ?? ''}',
            createdAt: DateTime.tryParse('${n['created_at']}')?.toLocal() ??
                DateTime.now(),
            isRead: n['read_at'] != null,
          ),
      ];
      debugPrint('Notifications count: ${_notifications.length}');
    }  catch (e) {
  debugPrint('Notifications error: $e');
  _notifications = [];
  }
    notifyListeners();
  }

  Future<void> markAsRead(String id) async {
    final index = _notifications.indexWhere((n) => n.id == id);
    if (index == -1 || _notifications[index].isRead) return;

    try {
      await _api.patch('/home/notifications/$id/read');
      _notifications[index] = _notifications[index].copyWith(isRead: true);
      notifyListeners();
    } catch (e) {
      debugPrint('Mark read failed: $e');
    }
  }

  Future<void> markAllAsRead() async {
    for (final n in List.of(_notifications)) {
      await markAsRead(n.id);
    }
  }

  // الباك ما فيه حذف، فهدول بيخفوا الإشعار لحد التحديث الجاي
  Future<void> deleteNotification(String id) async {
    _notifications.removeWhere((n) => n.id == id);
    notifyListeners();
  }

  Future<void> clearAll() async {
    _notifications = [];
    notifyListeners();
  }
}