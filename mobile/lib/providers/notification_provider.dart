import 'dart:async';
import 'package:flutter/material.dart';
import '../core/api_client.dart';

class NotificationProvider extends ChangeNotifier {
  final ApiClient _client = ApiClient.instance;

  List<Map<String, dynamic>> _notifications = [];
  bool _isLoading = false;
  String? _errorMessage;
  Timer? _pollingTimer;

  List<Map<String, dynamic>> get notifications => _notifications;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int get unreadCount =>
      _notifications.where((n) => (n['is_read'] ?? 0) == 0).length;

  void startPolling() {
    stopPolling();
    fetchNotifications(silent: true);
    _pollingTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      fetchNotifications(silent: true);
    });
  }

  void stopPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
  }

  Future<void> fetchNotifications({bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      final res = await _client.getNotifications(page: 1);
      final body = res.data as Map<String, dynamic>;
      if (res.statusCode == 200 && body['success'] == true) {
        _notifications = List<Map<String, dynamic>>.from(
          body['data']['notifications'] as List,
        );
      } else if (!silent) {
        _errorMessage = body['message'] as String? ?? 'Gagal memuat notifikasi';
      }
    } catch (e) {
      if (!silent) {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      }
    } finally {
      if (!silent) {
        _isLoading = false;
      }
      notifyListeners();
    }
  }

  Future<void> markAsRead(int id) async {
    try {
      final res = await _client.markNotificationRead(id);
      if (res.statusCode == 200) {
        final idx = _notifications.indexWhere((n) => n['id'] == id);
        if (idx != -1) {
          _notifications[idx]['is_read'] = 1;
          notifyListeners();
        }
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    stopPolling();
    super.dispose();
  }
}
