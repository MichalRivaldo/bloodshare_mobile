import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../providers/notification_provider.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<NotificationProvider>().fetchNotifications();
    });
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<NotificationProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Notifikasi')),
      body: RefreshIndicator(
        onRefresh: () => prov.fetchNotifications(),
        child: prov.isLoading && prov.notifications.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : prov.notifications.isEmpty
                ? const Center(
                    child: Text(
                      'Belum ada notifikasi untuk Anda.',
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: prov.notifications.length,
                    itemBuilder: (context, index) {
                      final n = prov.notifications[index];
                      final isRead = (n['is_read'] ?? 0) == 1;
                      final id = n['id'] as int;

                      return Card(
                        color: isRead ? Colors.white : Colors.red[50],
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: isRead
                                ? Colors.grey[200]
                                : AppTheme.primary.withValues(alpha: 0.15),
                            child: Icon(
                              Icons.notifications,
                              color: isRead ? Colors.grey : AppTheme.primary,
                            ),
                          ),
                          title: Text(
                            n['judul'] as String? ?? 'Notifikasi',
                            style: TextStyle(
                              fontWeight: isRead ? FontWeight.normal : FontWeight.bold,
                            ),
                          ),
                          subtitle: Text(n['pesan'] as String? ?? ''),
                          trailing: isRead
                              ? null
                              : const Icon(Icons.circle, size: 10, color: AppTheme.primary),
                          onTap: () {
                            if (!isRead) {
                              prov.markAsRead(id);
                            }
                          },
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}
